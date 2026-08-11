class AddTreasuryPaymentFieldsToAccounts < ActiveRecord::Migration[8.1]
  def change
    # How the treasury planner treats this liability's monthly payment:
    #   "exclude"      => not counted (default)
    #   "full_balance" => use the synced/current balance owed
    #   "fixed"        => use treasury_fixed_payment_amount every month
    add_column :accounts, :treasury_payment_mode, :string, default: "exclude", null: false
    add_column :accounts, :treasury_fixed_payment_amount, :decimal, precision: 19, scale: 4

    # A per-month manual override (e.g. the real statement balance looked up
    # for the current cycle). Applies only for treasury_payment_override_month
    # ("YYYY-MM"); it is ignored once the month rolls over.
    add_column :accounts, :treasury_payment_override, :decimal, precision: 19, scale: 4
    add_column :accounts, :treasury_payment_override_month, :string
  end
end
