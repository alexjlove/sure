class AddPromotionalAprToCreditCards < ActiveRecord::Migration[8.1]
  def change
    add_column :credit_cards, :promotional_apr, :decimal, precision: 10, scale: 2
    add_column :credit_cards, :promotional_apr_expires_on, :date
  end
end
