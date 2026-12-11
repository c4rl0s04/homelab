# Proposal

## Why

The owner wants to track personal spending in the homelab, and the planned personal dashboard needs a source for money data the way TREK is its source for trips. Firefly III is a self-hosted finance manager with a full REST API; the owner chose it over Actual Budget for its reports, rules and API.

## What Changes

- Add a new stack, `finance`, deployed by Dockhand as a Git stack like the others, with two services:
  - `firefly`: Firefly III (`fireflyiii/core`, pinned to `version-6.7.17`), data in SQLite under `${DATA_ROOT}/firefly`, at `firefly.casa.home`.
  - `firefly-importer`: the Firefly III Data Importer (`fireflyiii/data-importer`, pinned to `version-2.3.12`), used to import CSV exports from the bank, at `firefly-importer.casa.home`. Firefly III has no CSV import of its own. It is a Compose profile, off by default like Neko: the owner turns it on in Dockhand to import and off afterwards.
- Both web UIs sit behind Tinyauth. Firefly III logs the user in from Tinyauth's `Remote-Email` header (its remote user mode), the same way Beszel does, so there is one login and no second password.
- Register it the way every web service is registered: name table, Uptime Kuma monitor, portal card, architecture map and its PNGs, interactive map, root README and the from-scratch install guide.

Out of scope:

- Automatic bank sync (Enable Banking through the Data Importer). Enable Banking requires an HTTPS callback address and the homelab serves plain HTTP on the LAN; it waits until the names are served over HTTPS (for example with Tailscale certificates). CSV import covers the need until then.
- Scheduled jobs (Firefly's daily cron): the owner enters data by hand and does not use recurring transactions or automatic budgets. Adding a cron container later is a few lines.
- The personal dashboard itself. This change only provides its data source: the dashboard can read Firefly's API with a personal access token on the internal network.
- Access from outside the home network (waits for Tailscale, as for every other service).
- Email (password resets, notifications): mail stays off, as login is delegated to Tinyauth.
- Multiple users: one Firefly user, the owner.

No GitHub issue exists for this change.

## Capabilities

### New Capabilities

- `personal-finance`: recording and importing personal transactions in a self-hosted finance manager on the home network, with an API other homelab services can read.

### Modified Capabilities

None.

## Impact

- New `stacks/finance/compose.yaml` and `stacks/finance/README.md`.
- State outside Git: stack variables in Dockhand (a generated app key, the importer's access token and `COMPOSE_PROFILES` while importing), two npm proxy hosts with the Tinyauth block plus the `Remote-Email` lines, an Uptime Kuma monitor, the Firefly user created on first login, and its accounts, categories and rules (in Firefly's database).
- Docs: `stacks/infra/README.md` name table, `stacks/monitoring/README.md` monitor table, `stacks/portal/compose.yaml` card and `INFO` entry, `docs/architecture.html` and its PNGs, `docs/map/index.html`, root `README.md`, `docs/INSTALL.md`, `AGENTS.md` (stack list and state outside Git), `stacks/dockhand/README.md` if it lists the stacks.
- Backups: nothing to add; the SQLite file and uploads live under `DATA_ROOT`.
- Memory: about 85 MB for Firefly at idle; the importer adds about 75 MB only while it is on (measured).
