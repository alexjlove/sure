# Replaces a manually-maintained cross-currency cash-flow spreadsheet. For each
# currency the family holds, it totals available checking cash (minus a
# per-account buffer) against this month's obligations — recurring bills plus
# configured credit-card / loan payments — and suggests how much to transfer
# from the family's primary currency to cover any foreign-currency shortfall,
# falling back to a suggested investment liquidation if checking can't cover it.
#
# Purely advisory: never executes or records anything, just a read-only
# projection over live balances.
class TreasuryPlan
  HORIZON_DAYS = 30

  BillItem = Data.define(:name, :amount)
  LiabilityItem = Data.define(:account, :amount, :mode, :overridden)
  CurrencyGroup = Data.define(
    :currency, :balance, :buffer, :available,
    :bill_items, :liability_items, :total_obligations, :after_obligations
  )
  Result = Data.define(:primary, :foreign, :transfers, :investment_shortfall, :investment_liquidation_available)

  def initialize(family, horizon_days: HORIZON_DAYS)
    @family = family
    @horizon_days = horizon_days
    @month_token = Date.current.strftime("%Y-%m")
  end

  def call
    groups = currency_groups
    primary = groups.delete(@family.currency)
    foreign = groups.values
    primary_surplus = [ primary&.after_obligations || 0, 0 ].max

    transfers = foreign.sort_by(&:after_obligations).filter_map do |group|
      next if group.after_obligations >= 0

      shortfall_foreign = group.after_obligations.abs
      shortfall_primary = Money.new(shortfall_foreign, group.currency).exchange_to(@family.currency, date: Date.current).amount
      from_primary = [ primary_surplus, shortfall_primary ].min
      primary_surplus -= from_primary

      {
        currency: group.currency,
        shortfall: shortfall_foreign,
        # In the primary currency: the amount leaving the primary-currency
        # account, which is how the user actually acts on it.
        suggested_transfer: from_primary.positive? ? Money.new(from_primary, @family.currency) : nil,
        remaining_gap_primary: shortfall_primary - from_primary
      }
    end

    investment_shortfall = transfers.sum { |t| t[:remaining_gap_primary] }

    Result.new(
      primary: primary,
      foreign: foreign,
      transfers: transfers,
      investment_shortfall: investment_shortfall,
      investment_liquidation_available: investment_shortfall.positive? ? investable_total : nil
    )
  end

  private
    def currency_groups
      depositories_by_currency = @family.accounts.visible.where(accountable_type: "Depository").group_by(&:currency)
      liabilities_by_currency = included_liabilities.group_by(&:currency)

      currencies = (depositories_by_currency.keys + liabilities_by_currency.keys).uniq

      currencies.index_with { |currency|
        depositories = depositories_by_currency[currency] || []
        liabilities = liabilities_by_currency[currency] || []

        balance = depositories.sum(&:balance)
        buffer = depositories.sum { |a| a.minimum_buffer_amount.to_d }
        available = balance - buffer

        bill_items = bill_items_for(depositories)
        liability_items = liabilities.map do |account|
          LiabilityItem.new(
            account: account,
            amount: account.treasury_obligation_amount(@month_token),
            mode: account.treasury_payment_mode,
            overridden: account.treasury_payment_override.present? && account.treasury_payment_override_month == @month_token
          )
        end

        total_obligations = bill_items.sum(&:amount) + liability_items.sum(&:amount)

        CurrencyGroup.new(
          currency: currency,
          balance: balance,
          buffer: buffer,
          available: available,
          bill_items: bill_items,
          liability_items: liability_items,
          total_obligations: total_obligations,
          after_obligations: available - total_obligations
        )
      }
    end

    def included_liabilities
      @family.accounts.visible
        .where(accountable_type: %w[CreditCard Loan])
        .reject { |a| a.treasury_obligation_amount(@month_token).zero? }
    end

    def bill_items_for(depositories)
      account_ids = depositories.map(&:id)
      return [] if account_ids.empty?

      RecurringTransaction.for_family(@family).expected_soon
        .where(account_id: account_ids, destination_account_id: nil)
        .filter_map(&:projected_entry)
        .select { |e| e.date <= Date.current + @horizon_days }
        .filter_map { |e| BillItem.new(name: e.name, amount: e.amount.to_d) if e.amount.to_d.positive? }
    end

    def investable_total
      @family.accounts.visible.where(accountable_type: "Investment").sum do |a|
        holdings = a.current_holdings
        next 0 if holdings.empty?

        holdings.sum(&:amount_money).exchange_to(@family.currency, date: Date.current).amount
      rescue Money::ConversionError
        0
      end
    end
end
