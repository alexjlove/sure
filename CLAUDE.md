@AGENTS.md

## Personal Fork Context

This is a personal fork of [`we-promise/sure`](https://github.com/we-promise/sure), customized for
a US expat living in London who needs to track accounts in **both USD and GBP**. Self-hosted, run
via Docker on the owner's MacBook. Full rationale and phased roadmap: `docs/personal-fork-plan.md`.

### Branch strategy
- `main` — mirrors `upstream` exactly, never commit here directly
- `custom` — long-lived branch with all personal changes, based on `main` (this overrides the
  general "feature branches merged to `main`" note further down — on this fork they merge into
  `custom` instead)
- `feature/*` — branch per change, merge into `custom`
- Merging upstream updates: fetch `upstream` → merge into `main` → merge `main` into `custom` →
  resolve conflicts

### Editing conventions
- **New features go in `custom/` folders** reached through one-line hooks marked `CUSTOM`; every hook is listed in `docs/custom-code.md`
- **Prefer adding new files over editing existing ones** (new ViewComponents, services, queries)
  to keep upstream merges low-conflict
- Keep all config/secrets in `.env` / `.env.local`, never hardcoded — verify both stay gitignored
  before every push if editing `.gitignore`

### Data sync & currency
- **Lunch Flow** is the sync provider for both US and UK accounts (covers MX, GoCardless,
  Finicity, SnapTrade under the hood), replacing the need for separate Plaid + SimpleFIN setups
- Connected accounts: Fidelity (US brokerage, via SnapTrade), BECU checking + savings (US), Chase
  credit card (US), Revolut (UK), Amex UK
- UK pensions (Aviva, Legal & General) are **not syncable** — out of scope for PSD2/Open Banking
  regulation, tracked via manual entry
- Primary display currency is GBP; USD accounts convert via FX data (Twelve Data free tier or
  Yahoo Finance, both natively supported). Custom features should treat currency as a first-class
  dimension — no silently collapsing everything to one currency without a way to see native
  currency too

### Local environments
- Dev: `cp .env.local.example .env.local`, fill in values, then `bin/setup` and `bin/dev` — runs
  against demo data (`rake demo_data:default`), not real accounts
- "Production": Docker Compose, built from the `custom` branch, used with real financial data —
  keep dev and prod data completely separate
