require "test_helper"

class TreasuryOverridesControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in @user = users(:family_admin)
    @family = @user.family
    @card = Account.create! \
      family: @family, name: "Citi", currency: "USD", balance: 9000, status: "active",
      treasury_payment_mode: "fixed", treasury_fixed_payment_amount: 110,
      accountable: CreditCard.create!
  end

  test "sets this month's override" do
    patch account_treasury_override_path(@card), params: { treasury_override: { amount: "2100.58" } }

    @card.reload
    assert_equal 2100.58, @card.treasury_payment_override
    assert_equal Date.current.strftime("%Y-%m"), @card.treasury_payment_override_month
    assert_redirected_to treasury_plan_path
  end

  test "clears the override when amount is blank" do
    @card.update!(treasury_payment_override: 500, treasury_payment_override_month: Date.current.strftime("%Y-%m"))

    patch account_treasury_override_path(@card), params: { treasury_override: { amount: "" } }

    @card.reload
    assert_nil @card.treasury_payment_override
    assert_nil @card.treasury_payment_override_month
  end
end
