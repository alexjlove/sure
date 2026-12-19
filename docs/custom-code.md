# Fork-only code

Everything this fork adds on top of upstream Sure. New features go in `custom/` folders and
reach Sure's code through one-line hooks marked `# CUSTOM` / `<%# CUSTOM %>`. When an upstream
merge conflicts on a hook line, keep upstream's version of the surrounding code and re-add the
one line.

Find every hook: `git grep -n "CUSTOM"`

## Updating from upstream

`git fetch upstream` → fast-forward `main` to `upstream/main` → merge `main` into a branch off
`custom` → resolve → test against a restored copy of the production database → merge into
`custom` → back up and deploy. Aim for monthly.

## Hooks into Sure's files

| File | Line added | Why |
|---|---|---|
| `app/controllers/reports_controller.rb` | `all_sections.concat(Custom::ReportsSections.for(...))` | Fork-only Reports sections |
| `app/views/transactions/_transaction.html.erb` | `render "custom/transactions/row_extras"` | Tags and notes in the transaction list |
| `app/views/layouts/application.html.erb` | Treasury nav item | Treasury planner |
| `app/controllers/concerns/accountable_resource.rb` | Treasury params in the permit list | Treasury planner fields on the account form |

## Custom files

| Path | What |
|---|---|
| `app/models/custom/reports_sections.rb` | Registry of fork-only Reports sections. Add new sections here. |
| `app/models/custom/iou_ledger.rb` | IOU ledger built from `<Name> IOU - full / half / repayment` tags |
| `app/views/custom/reports/_ious.html.erb` | The IOUs section |
| `app/views/custom/transactions/_row_extras.html.erb` | Tags and note under each transaction name |
| `config/locales/views/custom/en.yml` | Text for the above |
| `test/models/custom/iou_ledger_test.rb` | Tests |
| `db/migrate/20261219120000_move_promotional_apr_to_intro_apr.rb` | One-off: moved the old promo APR onto upstream's intro APR |

## Older fork changes (before this convention)

Edit Sure's files directly; the likeliest to conflict on an upstream merge.

- **Treasury planner** (`dac17a01`): `TreasuryPlan`, `treasury_plans` / `treasury_overrides`
  controllers and views, account fields `minimum_buffer_amount` and `treasury_payment_*`, account
  form fields. Its dashboard widget was dropped in the Dec 2026 upstream update (upstream rebuilt
  the dashboard); the page is still in the nav. Under review: improve or remove.
- **Transfer matching** (`54b91554`, tightened Dec 2026): on the automatic path and the "Transfer?"
  hint only (`restrict_account_types: true`), one side must be a Depository account and a credit
  card is never the outflow side. The manual "match as transfer" dialog is unrestricted. Marked
  `CUSTOM` in `Family::AutoTransferMatchable`. Cross-currency tolerance is set by
  `TRANSFER_MATCH_EXCHANGE_RATE_TOLERANCE` in `.env` (upstream setting). Also the Lunch Flow
  cost-basis fix.
- **Environment banner** (`112c6bd5`): `layouts/shared/_environment_banner`, rendered in `_htmldoc`.

## Removed in the Dec 2026 upstream update

- Credit-card promotional APR and the debt payoff simulator (`e44908b2`): superseded by upstream's
  intro APR, card statement forecast and loan payoff projection. Data moved by the migration above.
