# Personal Finance Dashboard — Project Plan

## Goal
A locally-hosted dashboard tracking income, spending, credit card debt payoff,
and brokerage net worth across **US and UK accounts**, with an eventual
budgeting/planning/advisor layer on top.

---

## Key Decisions

| Layer | Decision |
|---|---|
| **Data sync** | Lunch Flow (single provider, covers both US and UK institutions) |
| **App** | Fork of [`we-promise/sure`](https://github.com/we-promise/sure), customized locally |
| **Hosting** | Docker + PostgreSQL, self-hosted on personal MacBook |
| **Currency** | Multi-currency — US and UK accounts surfaced separately and combined |

---

## Layer 1: Data Sync — Lunch Flow

Chosen over SimpleFIN (US/Canada-only) and Plaid-alone (UK requires separate
custom contract) because Lunch Flow covers both regions through one
integration, using MX, GoCardless, Finicity, and SnapTrade under the hood.
Sure has a built-in Lunch Flow integration.

### Confirmed account coverage

| Account | Provider (via Lunch Flow) | Status |
|---|---|---|
| Fidelity (US brokerage) | SnapTrade | ✅ Likely — may require requesting access to enable (SnapTrade manually enables Fidelity per-app) |
| BECU checking + savings (US) | MX | ✅ Very likely — mainstream institution |
| Chase credit card (US) | MX / Finicity | ✅ Confirmed — universally supported |
| Revolut current account (UK) | GoCardless | ✅ Confirmed — listed directly in GoCardless's institution data |
| Amex UK (UK) | GoCardless | ✅ Likely — Amex publishes Open Banking APIs; confirm exact match in Lunch Flow search |
| Aviva pension (UK) | — | ❌ Not possible — pensions are out of scope of PSD2/UK Open Banking (regulatory, not a Lunch Flow gap). Track manually. |
| Legal & General pension (UK) | — | ❌ Same as above — manual entry |

**Action before building:** confirm all six in Lunch Flow's live coverage
search (lunchflow.app/coverage) to get definitive IDs.

---

## Layer 2: App — Sure (forked)

- Repo: fork of `we-promise/sure`, AGPLv3 (free to modify for personal,
  non-distributed use)
- Stack: Ruby on Rails, Hotwire/Stimulus, PostgreSQL, Redis
- Branch strategy:
  - `main` — mirrors upstream, never edit directly
  - `custom` — long-lived integration branch for all personal changes
  - `feature/*` — individual changes, merged into `custom`
- Merge upstream updates periodically: fetch upstream → merge into `main` →
  merge `main` into `custom`
- Prefer *adding* new files (new views/components/services) over editing
  existing ones, to keep upstream merges low-conflict

---

## Layer 3: Hosting — Docker/Postgres on MacBook

- Docker Desktop (or OrbStack) running Postgres + Redis containers
- Two parallel setups:
  - **"Production" instance** — Docker Compose, built from `custom` branch,
    used daily with real data
  - **Dev environment** — native Ruby (via `mise`/`rbenv`) + `bin/setup` /
    `bin/dev`, used against demo data for building features
- Plaid-style OAuth flows (if ever added) require public HTTPS — not
  currently needed since Lunch Flow handles both regions
- Known caveat: laptop sleep interrupts scheduled syncs. Options: keep
  awake (`caffeinate`), accept sync-on-wake, or eventually move to a
  Mac mini / NUC that stays on

---

## Multi-Currency Requirements

- Primary display currency: GBP (day-to-day), with USD accounts converted
  and also viewable natively
- Sure has built-in multi-currency + FX conversion; work is mostly in
  **surfacing** it well:
  - Net worth split by currency/region widget
  - GBP/USD toggle on main dashboard
  - FX-rate-aware trend analysis (distinguish "spent more" from "the pound
    moved")
- FX/market data: Twelve Data (free tier) or Yahoo Finance (both supported
  by Sure)

---

## Build Phases

### Phase 0 — Kick off slow-moving items
- N/A currently — Lunch Flow has no long approval lead time like Plaid did

### Phase 1 — Workspace setup ✅ done
- Fork repo, clone locally, add `upstream` remote, create `custom` branch
- `CLAUDE.md` (root) and this plan (`docs/personal-fork-plan.md`) in the repo
- Confirmed `.env` / `.env.local` / `compose.yml` are gitignored

### Phase 2 — Run locally ✅ done
- ✅ Installed Homebrew, `mise`, Ruby 3.4.9 (with libyaml/openssl/readline/gmp
  build deps), and Node 24 — none of these existed on the machine beforehand.
  `mise` needed `idiomatic_version_file_enable_tools = ruby` set explicitly to
  honor this repo's `.ruby-version` (not on by default). Also had to fix
  `~/.config` being root-owned, which silently blocked `mise` from writing
  its own config.
- ✅ Installed & started Postgres 16 and Redis via `brew services` for the
  native dev environment (separate from the Docker "production" Postgres)
- ✅ `.env.local` (native dev environment) created from the example template
  in the repo root, with `POSTGRES_USER`/`POSTGRES_PASSWORD` explicitly set
  to match the Homebrew Postgres role (named after the macOS user, no
  password) — see gotcha below
- ✅ `compose.yml` + `.env` (Docker "production" instance) created from the
  example templates and moved to `~/docker-apps/sure/` — **not** the repo
  root. `compose.example.yml` only pulls the published
  `ghcr.io/we-promise/sure:stable` image, so it doesn't need repo context,
  and keeping it out of the repo avoids a real gotcha: `bin/dev` runs
  `foreman`, which auto-loads a root-level `.env` (not `.env.local`) *before*
  Rails boots, so a repo-root `.env` silently overrides `.env.local` for
  native dev. `docs/hosting/docker.md` sets prod up the same way (separate
  directory), so this just follows that convention.
- ✅ FX data provider set to `yahoo_finance` (no API key required) in both
  env files — primary currency (GBP) is set per-family via the onboarding
  UI, not an env var
- ⚠️ **Gotcha**: `~/docker-apps/sure/compose.yml`'s `x-rails-env` block is a
  fixed allowlist — it does NOT pass through the whole `.env` file to the
  containers, only the specific keys listed there (`SECRET_KEY_BASE`,
  `DB_HOST`, `REDIS_URL`, `OPENAI_*`, etc). Adding a new var to `.env` alone
  does nothing for the Docker instance; it must also be added to the
  `x-rails-env` anchor in `compose.yml` as `KEY: ${KEY:-default}`. Caught
  this because `EXCHANGE_RATE_PROVIDER`/`SECURITIES_PROVIDER` and the
  `ACTIVE_RECORD_ENCRYPTION_*` keys were silently ignored until added there.
- ✅ `ACTIVE_RECORD_ENCRYPTION_*` keys generated (`bin/rails
  db:encryption:init`) and wired through `compose.yml` before connecting any
  real accounts — self-hosted mode actually auto-derives working encryption
  keys from `SECRET_KEY_BASE` if unset, so data wasn't literally plaintext
  before this, but explicit keys avoid coupling encryption to
  `SECRET_KEY_BASE` rotation
- ✅ `bin/setup` + `bin/dev` running natively; `bin/rails demo_data:default`
  loaded a full demo dataset (login `user@example.com` / `Password1!`)
- ✅ `docker compose up -d` running in `~/docker-apps/sure/` for the
  "production" instance; first account created there

### Phase 3 — Connect real data
- Subscribe to Lunch Flow
- Connect all 5 syncable accounts (Fidelity, BECU x2, Chase CC, Revolut, Amex UK)
- Manual entry setup for Aviva + L&G pensions
- Backfill history via CSV where sync history is shallow

### Phase 4 — Customizations
- Net worth by currency/region widget
- GBP/USD toggle
- FX-aware trend analysis
- Debt payoff projections (Chase credit card)
- Budgeting logic
- AI advisor layer (Ollama local model or Claude API), extended with
  cross-currency context

### Phase 5 — Operational hygiene
- Nightly `pg_dump` backups, encrypted, ideally off-machine copy
- Merge upstream monthly to keep drift manageable

---

## Cost Summary

| Item | Cost |
|---|---|
| Lunch Flow subscription | Check current pricing at signup |
| Twelve Data (FX/market data) | $0 (free tier) |
| Docker Desktop / OrbStack | $0 |
| Hosting (existing MacBook) | $0 |
| **Total ongoing** | **Lunch Flow subscription cost only** |

---

## Open Questions
- [ ] Confirm exact Lunch Flow pricing tier for 5 connected accounts
- [ ] Test Fidelity connection first (may need SnapTrade access request)
- [ ] Decide manual pension update cadence (monthly? quarterly?)
