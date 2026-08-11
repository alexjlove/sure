require "test_helper"

class DebtPayoffProjectionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in @user = users(:family_admin)
    @account = accounts(:credit_card)
  end

  test "renders the projection for a given monthly payment" do
    get account_payoff_projection_path(@account), params: { payoff: { monthly_payment: 200 } }

    assert_response :success
    assert_match "Months to Payoff", response.body
  end

  test "renders the empty state when no payment is given" do
    get account_payoff_projection_path(@account)

    assert_response :success
    assert_no_match "Months to Payoff", response.body
  end
end
