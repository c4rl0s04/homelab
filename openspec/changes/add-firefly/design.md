# Design

## Context

No stack covers money today, so this change adds a new stack, `finance`, that owns Firefly III and its Data Importer. The owner enters data by hand and imports bank CSV files; nothing runs on a schedule. Like every web service, both UIs are reached through Nginx Proxy Manager (npm) on the `proxy` network, behind Tinyauth, with their ports on `127.0.0.1`. The host has 8 GB for Docker and is not always on; the owner stopped the non-essential stacks while this was planned because memory is tight.

Upstream (checked 2026-12-11): Firefly III `v6.7.17` and Data Importer `v2.3.12`. The official Compose example uses MariaDB, a cron container, `latest` tags and ports on all interfaces; this design keeps Firefly and the importer and changes the rest.

## Goals / Non-Goals

**Goals:**
- One login (Tinyauth) for both UIs, consistent with the rest of the homelab.
- Small footprint: one container day to day, and a single data folder that Backrest already copies.
- An API the future personal dashboard can read without going through Tinyauth.

**Non-Goals:**
- Bank sync, scheduled jobs, email and multi-user (see proposal.md, out of scope).
- Hardening beyond the homelab's usual level (`read_only` is not set: Firefly writes caches inside its image).

## Decisions

### A new stack, `finance`
Finance data is unrelated to the existing stacks and may later gain related services (bank sync, the dashboard's other money sources). A separate stack keeps it independently deployable and stoppable, like `trek`.

Alternative: add it to `tools` (rejected: `tools` holds stateless utilities; Firefly holds important personal data).

### SQLite instead of MariaDB
One user and a few thousand transactions a year fit SQLite well. It saves a database container (about 100–150 MB), and the whole state is one file under `${DATA_ROOT}/firefly/database`, plus `${DATA_ROOT}/firefly/upload` for attachments. Firefly III supports SQLite officially (`DB_CONNECTION=sqlite`); the image creates the file on first start.

Alternative: MariaDB as upstream recommends (rejected for memory, and because Backrest copying a live MariaDB data folder is less safe than a SQLite file). If the database ever grows enough to need it, Firefly can export and import between engines.

### Login: Tinyauth plus Firefly's remote user mode
Both proxy hosts use the Tinyauth block from `stacks/infra/README.md`. For `firefly.casa.home`, the two extra lines already used for Beszel (`stacks/monitoring/README.md`) pass Tinyauth's `Remote-Email` header and always overwrite it, so a client cannot send its own. Firefly III runs with `AUTHENTICATION_GUARD=remote_user_guard`, `AUTHENTICATION_GUARD_HEADER=HTTP_REMOTE_EMAIL`: the first request creates the Firefly user with that email, later ones log it in.

Firefly does not check where the header comes from. Anything that can reach `firefly:8080` directly could send one: the host itself (through the loopback port) and the containers on the `proxy` network. That is the same trust level as the other apps whose own login is off behind Tinyauth (Radarr, Prowlarr, Bazarr answer anyone on the `proxy` network), so it is accepted and documented. Firefly's 2FA must stay off, as its docs require for this mode.

The importer has no login of its own; Tinyauth alone protects it.

Alternatives: Firefly's own login without Tinyauth (a second password and MFA to manage, unlike the rest of the homelab); both logins (two prompts for every visit). Rejected for consistency; switching later is one variable and a password reset.

### The API is reached on the internal network, with tokens
The API routes use Firefly's token guard (`auth:api`, OAuth/personal access tokens), not the remote user header (checked in `config/auth.php` and `bootstrap/app.php` at `v6.7.17`), so the header cannot open the API. Services read it at `http://firefly:8080/api/v1/` over the `proxy` network, never through npm, so Tinyauth does not get in the way of scripts.

### Importer authenticates with a personal access token
`FIREFLY_III_URL=http://firefly:8080` (internal), `VANITY_URL=http://firefly.casa.home` (links shown to the user) and `FIREFLY_III_ACCESS_TOKEN` from a Dockhand secret. A token avoids the OAuth client flow, whose browser callback would itself cross Tinyauth. The token exists only after Firefly's first login, so the first deploy uses a placeholder value and the owner redeploys after creating it (the same pattern as `QBIT_API_KEY` in `media`).

### Importer as an optional profile
The importer runs only while importing: it sits in the Compose profile `importer`, turned on with the stack variable `COMPOSE_PROFILES=importer` and a deploy, the same mechanism as Neko in `tools` (`stacks/dockhand/README.md`). Removing the variable and deploying does not stop a running container, so turning it off is `docker rm -f firefly-importer` (or stopping it in Dockhand). Its Uptime Kuma monitor is not added, as it is down most of the time.

### No cron container
Firefly's daily cron only creates recurring transactions and renews automatic budgets, which the owner does not use. Without it nothing else breaks. If those features are wanted later, a pinned `alpine` container calling `http://firefly:8080/api/v1/cron/$STATIC_CRON_TOKEN` once a day adds them.

### Names, ports and variables
- `firefly.casa.home` → `firefly:8080`, loopback port `127.0.0.1:${FIREFLY_PORT:-3011}`.
- `firefly-importer.casa.home` → `firefly-importer:8080`, loopback port `127.0.0.1:${FIREFLY_IMPORTER_PORT:-3012}`.
- Stack variables: `FIREFLY_APP_KEY` (a random 32-character string, secret), `FIREFLY_IMPORTER_TOKEN` (secret), `COMPOSE_PROFILES` only while importing, plus the shared `DATA_ROOT` and `TZ`.
- Firefly: `APP_URL=http://firefly.casa.home`, `TRUSTED_PROXIES=172.21.0.0/16` (the fixed `proxy` range, not `*`), `DEFAULT_LANGUAGE=es_ES`, `DEFAULT_LOCALE=equal`, `MAIL_MAILER=log`, `APP_ENV=production`.
- Pinned images, the homelab's log cap, `restart: unless-stopped`, a healthcheck on Firefly's `/health` endpoint.

## Risks / Trade-offs

- [`APP_KEY` lost or changed → encrypted fields unreadable] → It is a Dockhand secret, documented as "never change"; Backrest copies Dockhand's database.
- [Live SQLite file copied mid-write by Backrest] → Same accepted risk as Uptime Kuma and the *arr apps; Firefly can also export its data (CSV/JSON) for a manual safety copy.
- [Remote user header trusted from the whole `proxy` network] → Same trust model as the other login-less apps; documented; revisit if untrusted containers join `proxy`.
- [A Firefly upgrade changes the database schema] → Pinned version; the image migrates on start; upgrade only after a Backrest snapshot.
- [Bank CSV formats change] → The importer's per-bank configuration file is kept under `${DATA_ROOT}/firefly/importer` and reused.
- [Memory on the current host] → Measured at idle in the throwaway test: Firefly about 85 MB, the importer about 75 MB while it is on.
- [Token creation fails on a fresh install] → The image creates the OAuth keys but not the personal access client. The README's first-start steps run `php artisan passport:client --personal --provider=users -n` once; found in the throwaway test.

## Migration Plan

New services only. Deploy order: add the stack in Dockhand with its variables, create the two proxy hosts, log in once through `firefly.casa.home` to create the user, create the importer token, set it with `COMPOSE_PROFILES=importer`, deploy, import, then turn the importer off. Rollback: stop and remove the stack, the two proxy hosts and the monitor; `${DATA_ROOT}/firefly` can be kept or deleted.

## Open Questions

- The owner's bank and its CSV export columns, needed for the importer's configuration file. Done in the owner steps; it does not change the stack.
