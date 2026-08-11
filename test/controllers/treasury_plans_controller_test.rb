require "test_helper"

class TreasuryPlansControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in @user = users(:family_admin)
  end

  test "renders the treasury plan" do
    get treasury_plan_path

    assert_response :success
  end

  test "renders the full multi-currency view with obligations and an override" do
    family = @user.family
    family.update!(currency: "GBP")

    Account.create! \
      family: family, name: "Revolut", currency: "GBP", balance: 5000, status: "active",
      minimum_buffer_amount: 500, accountable: Depository.create!
    Account.create! \
      family: family, name: "BECU", currency: "USD", balance: 200, status: "active",
      accountable: Depository.create!
    Account.create! \
      family: family, name: "Chase", currency: "USD", balance: 800, status: "active",
      treasury_payment_mode: "full_balance",
      treasury_payment_override: 2100.58, treasury_payment_override_month: Date.current.strftime("%Y-%m"),
      accountable: CreditCard.create!

    ExchangeRate.create!(from_currency: "USD", to_currency: "GBP", date: Date.current, rate: 0.8)

    get treasury_plan_path

    assert_response :success
    assert_match "Chase", response.body
    assert_match "Override", response.body
  end
end
