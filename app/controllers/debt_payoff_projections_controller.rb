class DebtPayoffProjectionsController < ApplicationController
  before_action :set_account

  def show
    monthly_payment = params.dig(:payoff, :monthly_payment).presence&.to_d

    @projection = monthly_payment && DebtPayoffProjection.new(@account, monthly_payment: monthly_payment).call
    @budget_impact = monthly_payment && DebtPayoffBudgetImpact.new(@account, monthly_payment: monthly_payment).call

    render partial: "debt_payoff_projections/result",
           locals: { account: @account, monthly_payment: monthly_payment, projection: @projection, budget_impact: @budget_impact }
  end

  private
    def set_account
      @account = Current.user.accessible_accounts.find(params[:account_id])
    end
end
