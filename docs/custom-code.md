# Fork-only code

Everything this fork adds on top of upstream Sure that is **kept apart from Sure's own files**.
New features go in `custom/` folders and reach Sure's code through one-line hooks marked
`# CUSTOM` / `<%# CUSTOM %>`. When an upstream merge conflicts on a hook line, keep upstream's
version of the surrounding code and re-add the one line.

Find every hook: `git grep -n "CUSTOM"`

## Hooks into Sure's files

| File | Line added | Why |
|---|---|---|
| `app/controllers/reports_controller.rb` | `all_sections.concat(Custom::ReportsSections.for(...))` in `build_reports_sections` | Adds fork-only sections to the Reports page |
| `app/views/transactions/_transaction.html.erb` | `render "custom/transactions/row_extras"` under the name/account line | Shows tags and notes in the transaction list |

## Custom files

| Path | What |
|---|---|
| `app/models/custom/reports_sections.rb` | Registry of fork-only Reports sections. Add new sections here. |
| `app/models/custom/iou_ledger.rb` | IOU ledger built from `<Name> IOU - full / half / repayment` tags |
| `app/views/custom/reports/_ious.html.erb` | The IOUs section: metric boxes and the ledger table |
| `app/views/custom/transactions/_row_extras.html.erb` | Tags and note under each transaction name |
| `config/locales/views/custom/en.yml` | All text for the above |
| `test/models/custom/iou_ledger_test.rb` | Tests |

## Older fork changes (before this convention)

These edit Sure's files directly and are the likeliest to conflict on an upstream merge:
the debt payoff simulator and credit-card promo APR (`e44908b2`), the treasury planner
(`dac17a01`), and the transfer-matching and Lunch Flow cost-basis fixes (`54b91554`).
