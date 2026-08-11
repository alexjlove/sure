require "test_helper"

class TreasuryPlanTest < ActiveSupport::TestCase
  setup do
    @family = families(:empty)
    @family.update!(currency: "GBP")
  end

  test "suggests a GBP-to-USD transfer when USD checking can't cover projected bills" do
    gbp_checking = Account.create! \
      family: @family, name: "Revolut", currency: "GBP", balance: 5000, status: "active",
      minimum_buffer_amount: 1000, accountable: Depository.create!

    usd_checking = Account.create! \
      family: @family, name: "BECU", currency: "USD", balance: 200, status: "active",
      minimum_buffer_amount: 0, accountable: Depository.create!

    RecurringTransaction.create! \
      family: @family, account: usd_checking, name: "Chase CC Payment",
      amount: 500, currency: "USD", status: "active",
      expected_day_of_month: 5.days.from_now.day,
      last_occurrence_date: 1.month.ago.to_date,
      next_expected_date: 5.days.from_now.to_date

    ExchangeRate.create!(from_currency: "USD", to_currency: "GBP", date: Date.current, rate: 0.8)

    plan = TreasuryPlan.new(@family).call

    usd_transfer = plan.transfers.find { |t| t[:currency] == "USD" }
    assert usd_transfer.present?
    assert usd_transfer[:suggested_transfer].present?
    assert_equal "GBP", usd_transfer[:suggested_transfer].currency.iso_code
  end

  test "suggests no transfer when every currency covers its own projected bills" do
    Account.create! \
      family: @family, name: "Revolut", currency: "GBP", balance: 5000, status: "active",
      minimum_buffer_amount: 500, accountable: Depository.create!

    Account.create! \
      family: @family, name: "BECU", currency: "USD", balance: 2000, status: "active",
      minimum_buffer_amount: 0, accountable: Depository.create!

    plan = TreasuryPlan.new(@family).call

    assert_empty plan.transfers
  end

  test "counts a credit card's full balance as a USD obligation and suggests a transfer" do
    Account.create! \
      family: @family, name: "Revolut", currency: "GBP", balance: 5000, status: "active",
      minimum_buffer_amount: 1000, accountable: Depository.create!

    Account.create! \
      family: @family, name: "BECU", currency: "USD", balance: 200, status: "active",
      accountable: Depository.create!

    Account.create! \
      family: @family, name: "Chase", currency: "USD", balance: 800, status: "active",
      treasury_payment_mode: "full_balance", accountable: CreditCard.create!

    ExchangeRate.create!(from_currency: "USD", to_currency: "GBP", date: Date.current, rate: 0.8)

    plan = TreasuryPlan.new(@family).call

    usd = plan.foreign.find { |g| g.currency == "USD" }
    assert_equal 800, usd.total_obligations
    # 200 available − 800 owed = −600 shortfall
    assert_equal(-600, usd.after_obligations)

    transfer = plan.transfers.find { |t| t[:currency] == "USD" }
    assert transfer.present?
    assert transfer[:suggested_transfer].present?
  end

  test "uses a fixed payment amount rather than full balance when configured" do
    Account.create! \
      family: @family, name: "BECU", currency: "USD", balance: 5000, status: "active",
      accountable: Depository.create!

    Account.create! \
      family: @family, name: "Citi", currency: "USD", balance: 9000, status: "active",
      treasury_payment_mode: "fixed", treasury_fixed_payment_amount: 110, accountable: CreditCard.create!

    plan = TreasuryPlan.new(@family).call

    usd = plan.foreign.find { |g| g.currency == "USD" }
    assert_equal 110, usd.total_obligations
  end

  test "a this-month override wins over the configured payment mode" do
    Account.create! \
      family: @family, name: "BECU", currency: "USD", balance: 5000, status: "active",
      accountable: Depository.create!

    Account.create! \
      family: @family, name: "Chase", currency: "USD", balance: 800, status: "active",
      treasury_payment_mode: "full_balance",
      treasury_payment_override: 2100.58,
      treasury_payment_override_month: Date.current.strftime("%Y-%m"),
      accountable: CreditCard.create!

    plan = TreasuryPlan.new(@family).call

    usd = plan.foreign.find { |g| g.currency == "USD" }
    assert_equal 2100.58, usd.total_obligations
    assert usd.liability_items.first.overridden
  end

  test "excludes cards set to exclude and zero-balance duplicates" do
    Account.create! \
      family: @family, name: "BECU", currency: "USD", balance: 5000, status: "active",
      accountable: Depository.create!

    Account.create! \
      family: @family, name: "Stale Chase", currency: "USD", balance: 0, status: "active",
      treasury_payment_mode: "full_balance", accountable: CreditCard.create!

    Account.create! \
      family: @family, name: "Excluded Card", currency: "USD", balance: 500, status: "active",
      treasury_payment_mode: "exclude", accountable: CreditCard.create!

    plan = TreasuryPlan.new(@family).call

    usd = plan.foreign.find { |g| g.currency == "USD" }
    assert_equal 0, usd.total_obligations
    assert_empty usd.liability_items
  end
end
