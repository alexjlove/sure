require "test_helper"

class DebtPayoffBudgetImpactTest < ActiveSupport::TestCase
  setup do
    @family = families(:dylan_family)
  end

  test "computes extra amount and remaining budget vs the credit card minimum payment" do
    account = Account.create! \
      family: @family,
      name: "Citi Card",
      balance: 6000,
      currency: "USD",
      accountable: CreditCard.create!(apr: 26.24, minimum_payment: 100)

    budget = Budget.find_or_bootstrap(@family, start_date: Date.current)
    budget.update!(budgeted_spending: 500)

    result = DebtPayoffBudgetImpact.new(account, monthly_payment: 250).call

    assert_equal 150, result.extra_amount.amount
    assert_equal budget.available_to_spend_money.amount - 150, result.available_after.amount
  end

  test "returns no impact when there is no baseline minimum payment" do
    account = Account.create! \
      family: @family,
      name: "Variable Loan",
      balance: 10000,
      currency: "USD",
      accountable: Loan.create!(interest_rate: 6.0, rate_type: "variable", term_months: 60)

    result = DebtPayoffBudgetImpact.new(account, monthly_payment: 300).call

    assert_nil result.extra_amount
    assert_nil result.available_after
  end
end
