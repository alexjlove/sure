class AddMinimumBufferAmountToAccounts < ActiveRecord::Migration[8.1]
  def change
    add_column :accounts, :minimum_buffer_amount, :decimal, precision: 19, scale: 4
  end
end
