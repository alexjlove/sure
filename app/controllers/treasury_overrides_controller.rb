class TreasuryOverridesController < ApplicationController
  def update
    account = Current.user.accessible_accounts.find(params[:account_id])
    amount = params.dig(:treasury_override, :amount).presence

    if amount.present?
      account.update!(
        treasury_payment_override: amount.to_d,
        treasury_payment_override_month: Date.current.strftime("%Y-%m")
      )
      notice = t(".saved")
    else
      account.update!(treasury_payment_override: nil, treasury_payment_override_month: nil)
      notice = t(".cleared")
    end

    redirect_to treasury_plan_path, notice: notice
  end
end
