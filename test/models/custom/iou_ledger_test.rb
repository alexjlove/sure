# CUSTOM (fork-only): see docs/custom-code.md
require "test_helper"

class Custom::IouLedgerTest < ActiveSupport::TestCase
  include EntriesTestHelper

  setup do
    @family = families(:dylan_family)
    @family.update!(currency: "GBP")
    @account = accounts(:depository)
    @full = @family.tags.create!(name: "Kristy IOU - full")
    @half = @family.tags.create!(name: "Kristy IOU \u2013 half")
    @repayment = @family.tags.create!(name: "Kristy IOU - repayment")
    @family.tags.create!(name: "Holiday")
  end

  test "builds one ledger per person from IOU tags only" do
    ledgers = Custom::IouLedger.for_family(@family)

    assert_equal [ "Kristy" ], ledgers.map(&:person)
  end

  test "full, half and repayment give a running balance in the family currency" do
    create_transaction(account: @account, currency: "GBP", amount: 100, date: 3.days.ago.to_date, tags: [ @full ])
    create_transaction(account: @account, currency: "GBP", amount: 60, date: 2.days.ago.to_date, tags: [ @half ])
    create_transaction(account: @account, currency: "GBP", amount: -50, date: 1.day.ago.to_date, tags: [ @repayment ])
    create_transaction(account: @account, currency: "GBP", amount: 999, date: 1.day.ago.to_date) # untagged

    ledger = Custom::IouLedger.for_family(@family).first

    assert_equal [ 100, 130, 80 ], ledger.rows.map { |r| r.balance.to_i }
    assert_equal Money.new(130, "GBP"), ledger.total_owed
    assert_equal Money.new(50, "GBP"), ledger.total_repaid
    assert_equal Money.new(80, "GBP"), ledger.balance
  end

  test "converts foreign-currency amounts at the rate on the transaction date" do
    date = 5.days.ago.to_date
    ExchangeRate.create!(from_currency: "USD", to_currency: "GBP", date: date, rate: 0.8)
    create_transaction(account: @account, currency: "USD", amount: 200, date: date, tags: [ @half ])

    ledger = Custom::IouLedger.for_family(@family).first

    assert_equal Money.new(80, "GBP"), ledger.balance
  end

  test "excluded transactions are left out" do
    create_transaction(account: @account, currency: "GBP", amount: 100, tags: [ @full ], excluded: true)

    assert_empty Custom::IouLedger.for_family(@family).first.rows
  end
end
