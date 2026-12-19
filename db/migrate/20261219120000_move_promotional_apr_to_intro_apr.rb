# CUSTOM (fork-only): see docs/custom-code.md
#
# The fork's promotional APR (promotional_apr until promotional_apr_expires_on,
# then apr) is replaced by upstream's intro APR (apr until intro_apr_expires_on,
# then after_intro_apr). Copy any unexpired promo across, then drop the fork's
# columns.
class MovePromotionalAprToIntroApr < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL
      UPDATE credit_cards
      SET after_intro_apr = apr,
          apr = promotional_apr,
          intro_apr_expires_on = promotional_apr_expires_on
      WHERE promotional_apr IS NOT NULL
        AND promotional_apr_expires_on IS NOT NULL
        AND promotional_apr_expires_on > CURRENT_DATE
        AND intro_apr_expires_on IS NULL
    SQL

    remove_column :credit_cards, :promotional_apr
    remove_column :credit_cards, :promotional_apr_expires_on
  end

  def down
    add_column :credit_cards, :promotional_apr, :decimal, precision: 10, scale: 2
    add_column :credit_cards, :promotional_apr_expires_on, :date
  end
end
