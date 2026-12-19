# CUSTOM (fork-only): see docs/custom-code.md
#
# Extra sections for the Reports page. ReportsController appends these to its
# own list with a single line, so they get the same collapse / drag-to-reorder
# behaviour as Sure's built-in sections. Add new fork-only sections here rather
# than in ReportsController.
module Custom
  class ReportsSections
    def self.for(family:, accounts:)
      new(family: family, accounts: accounts).sections
    end

    def initialize(family:, accounts:)
      @family = family
      @accounts = accounts
    end

    def sections
      [ iou_section ]
    end

    private
      attr_reader :family, :accounts

      def iou_section
        ledgers = Custom::IouLedger.for_family(family, accounts: accounts)

        {
          key: "custom_ious",
          title: "custom.reports.ious.title",
          partial: "custom/reports/ious",
          locals: { ledgers: ledgers },
          visible: ledgers.any?,
          collapsible: true
        }
      end
  end
end
