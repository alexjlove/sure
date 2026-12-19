# CUSTOM (fork-only): see docs/custom-code.md
#
# Running balance of money someone owes the family, driven purely by tags, so
# no schema changes are needed. Name tags "<Person> IOU - full", "<Person> IOU -
# half" or "<Person> IOU - repayment" (any dash style works):
#
#   full       you paid; they owe the whole amount
#   half       you paid; they owe 50%
#   repayment  money they sent you; reduces the balance
#
# Amounts are converted to the family currency at the rate on the transaction
# date, so a figure never moves after the event.
module Custom
  class IouLedger
    TAG_PATTERN = /\A\s*(?<person>.+?)\s+IOU\s*[-\u2013\u2014]\s*(?<kind>full|half|repayment)\s*\z/i
    KINDS = %w[full half repayment].freeze
    SHARES = { "full" => 1.to_d, "half" => "0.5".to_d, "repayment" => 1.to_d }.freeze

    Row = Struct.new(:entry, :kind, :share, :owed, :balance, keyword_init: true)

    attr_reader :person, :currency

    # One ledger per person who has IOU tags, sorted by name.
    def self.for_family(family, accounts: nil)
      tags_by_person = family.tags.each_with_object({}) do |tag, memo|
        match = TAG_PATTERN.match(tag.name)
        next unless match

        (memo[match[:person].strip] ||= {})[match[:kind].downcase] = tag
      end

      tags_by_person.sort_by { |person, _| person.downcase }.map do |person, tags_by_kind|
        new(family: family, person: person, tags_by_kind: tags_by_kind, accounts: accounts)
      end
    end

    def initialize(family:, person:, tags_by_kind:, accounts: nil)
      @family = family
      @person = person
      @tags_by_kind = tags_by_kind
      @accounts = accounts
      @currency = family.currency
    end

    def rows
      @rows ||= build_rows
    end

    def total_owed
      money(rows.reject { |r| r.kind == "repayment" }.sum { |r| r.owed || 0 })
    end

    def total_repaid
      money(-rows.select { |r| r.kind == "repayment" }.sum { |r| r.owed || 0 })
    end

    def balance
      money(rows.sum { |r| r.owed || 0 })
    end

    def tag_for(kind)
      tags_by_kind[kind]
    end

    # Rows whose currency couldn't be converted (no rate stored for that date).
    def unconverted_rows
      rows.select { |r| r.owed.nil? }
    end

    private
      attr_reader :family, :tags_by_kind, :accounts

      def build_rows
        kind_by_tag_id = tags_by_kind.to_h { |kind, tag| [ tag.id, kind ] }
        return [] if kind_by_tag_id.empty?

        transaction_ids = Tagging.where(taggable_type: "Transaction", tag_id: kind_by_tag_id.keys).pluck(:taggable_id)

        scope = family.entries.visible
                      .where(entryable_type: "Transaction", entryable_id: transaction_ids, excluded: false)
                      .preload(:account, entryable: :tags)
                      .chronological
        scope = scope.where(account_id: accounts) if accounts

        running = 0.to_d
        scope.map do |entry|
          kind = kind_for(entry, kind_by_tag_id)
          share = SHARES.fetch(kind)
          owed = converted_amount(entry)&.*(share)
          running += owed if owed

          Row.new(entry: entry, kind: kind, share: share, owed: owed, balance: running)
        end
      end

      # A transaction should carry one IOU tag; if it has several, the first in
      # KINDS order wins.
      def kind_for(entry, kind_by_tag_id)
        kinds = entry.entryable.tags.filter_map { |tag| kind_by_tag_id[tag.id] }
        KINDS.find { |kind| kinds.include?(kind) }
      end

      # Sure stores outflows as positive amounts, so a purchase adds to what is
      # owed and an incoming repayment (negative) reduces it.
      def converted_amount(entry)
        Money.new(entry.amount, entry.currency).exchange_to(currency, date: entry.date).amount
      rescue Money::ConversionError
        nil
      end

      def money(amount)
        Money.new(amount, currency)
      end
  end
end
