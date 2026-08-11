require "test_helper"

class CreditCardTest < ActiveSupport::TestCase
  test "effective_apr returns promotional rate before expiry" do
    account = Account.create! \
      family: families(:dylan_family),
      name: "Citi Card",
      balance: 5000,
      currency: "USD",
      accountable: CreditCard.create!(apr: 26.24, promotional_apr: 0, promotional_apr_expires_on: Date.new(2027, 5, 3))

    assert_equal 0, account.credit_card.effective_apr(Date.new(2027, 5, 2))
  end

  test "effective_apr reverts to standard apr on expiry date" do
    account = Account.create! \
      family: families(:dylan_family),
      name: "Citi Card",
      balance: 5000,
      currency: "USD",
      accountable: CreditCard.create!(apr: 26.24, promotional_apr: 0, promotional_apr_expires_on: Date.new(2027, 5, 3))

    assert_equal 26.24, account.credit_card.effective_apr(Date.new(2027, 5, 3))
  end

  test "effective_apr returns apr when no promo is set" do
    account = Account.create! \
      family: families(:dylan_family),
      name: "Regular Card",
      balance: 100,
      currency: "USD",
      accountable: CreditCard.create!(apr: 19.99)

    assert_equal 19.99, account.credit_card.effective_apr
  end
end
