require "test_helper"

class DebtPayoffProjectionTest < ActiveSupport::TestCase
  test "simulates fixed-rate payoff matching the closed-form estimate" do
    account = Account.create! \
      family: families(:dylan_family),
      name: "Auto Loan",
      balance: 20000,
      currency: "USD",
      accountable: Loan.create!(interest_rate: 6.0, rate_type: "fixed", term_months: 60, initial_balance: 20000)

    result = DebtPayoffProjection.new(account, monthly_payment: 386.66).call

    assert_in_delta 60, result.months_to_payoff, 1
    assert result.payoff_date.present?
    assert_not result.hit_iteration_cap
  end

  test "a mid-schedule promotional rate keeps interest low during the promo window" do
    account = Account.create! \
      family: families(:dylan_family),
      name: "Citi Card",
      balance: 6000,
      currency: "USD",
      accountable: CreditCard.create!(apr: 26.24, promotional_apr: 0, promotional_apr_expires_on: 10.months.from_now.to_date)

    result = DebtPayoffProjection.new(account, monthly_payment: 200).call

    # 6000 / 200 = 30 months, all but the last 20 months of which are outside
    # the 10-month promo window and accrue interest at 26.24%. Since the promo
    # covers a third of the payoff, total interest should stay well under what
    # a flat 26.24% simulation over the same horizon would produce.
    assert result.total_interest < 1500
  end

  test "flags a payment too low to ever pay off the balance" do
    account = Account.create! \
      family: families(:dylan_family),
      name: "Maxed Card",
      balance: 10000,
      currency: "USD",
      accountable: CreditCard.create!(apr: 29.99)

    result = DebtPayoffProjection.new(account, monthly_payment: 1).call

    assert result.hit_iteration_cap
    assert_nil result.months_to_payoff
    assert_nil result.payoff_date
  end
end
