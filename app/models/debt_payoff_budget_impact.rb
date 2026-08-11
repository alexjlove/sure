class DebtPayoffBudgetImpact
  Result = Data.define(:extra_amount, :available_after)

  def initialize(account, monthly_payment:)
    @account = account
    @monthly_payment = monthly_payment.to_d
  end

  def call
    baseline = current_minimum_payment
    return no_impact if baseline.nil?

    family = @account.family
    budget = Budget.find_or_bootstrap(family, start_date: Date.current)

    payment_money = Money.new(@monthly_payment, @account.currency).exchange_to(family.currency, date: Date.current)
    baseline_money = baseline.exchange_to(family.currency, date: Date.current)
    extra_amount = payment_money - baseline_money

    Result.new(extra_amount: extra_amount, available_after: budget.available_to_spend_money - extra_amount)
  rescue Money::ConversionError
    no_impact
  end

  private
    def no_impact
      Result.new(extra_amount: nil, available_after: nil)
    end

    def current_minimum_payment
      case @account.accountable
      when CreditCard
        @account.accountable.minimum_payment_money
      when Loan
        @account.accountable.monthly_payment
      end
    end
end
