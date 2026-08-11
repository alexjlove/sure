class DebtPayoffProjection
  MAX_MONTHS = 600

  Result = Data.define(:months_to_payoff, :payoff_date, :total_interest, :total_paid, :hit_iteration_cap)

  def initialize(account, monthly_payment:)
    @account = account
    @accountable = account.accountable
    @monthly_payment = monthly_payment.to_d
  end

  def call
    balance = @account.balance.to_d
    total_interest = 0.to_d
    total_paid = 0.to_d
    date = Date.current
    month = 0

    while balance > 0 && month < MAX_MONTHS
      month += 1
      date = date.next_month

      monthly_rate = (@accountable.effective_apr(date).to_d / 100) / 12
      interest = balance * monthly_rate
      total_interest += interest
      balance += interest

      payment = [ @monthly_payment, balance ].min
      balance -= payment
      total_paid += payment
    end

    paid_off = balance <= 0

    Result.new(
      months_to_payoff: paid_off ? month : nil,
      payoff_date: paid_off ? date : nil,
      total_interest: total_interest,
      total_paid: total_paid,
      hit_iteration_cap: !paid_off
    )
  end
end
