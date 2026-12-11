# finance

[Firefly III](https://www.firefly-iii.org/): self-hosted personal finance manager (AGPL-3.0). Accounts, transactions, categories, budgets and reports, with a REST API that other homelab services (the planned personal dashboard) can read.

| Service | Container | What it does | Runs |
| --- | --- | --- | --- |
| Firefly III | `firefly` | The finance manager and its API | Always |
| Data Importer | `firefly-importer` | Imports bank CSV exports into Firefly through its API. Firefly III has no CSV import of its own | Only while importing (Compose profile `importer`) |

Data is entered by hand or from the bank's CSV export. Nothing connects to the bank and nothing runs on a schedule (see "Not included").

## Deploy with Dockhand

1. **Stacks → Git stack**, repository `homelab`, branch `main`, compose file `stacks/finance/compose.yaml`.
2. Add the stack variables below. Leave `COMPOSE_PROFILES` out: the importer starts off.
3. Press **Desplegar**. The first start creates the database (about a minute), then `firefly` turns healthy.
4. Create the two proxy hosts (see "Access") and follow "First start".

| Variable | Value |
| --- | --- |
| `DATA_ROOT` | Same as `hosts/<host>.env` |
| `TZ` | `Europe/Madrid` |
| `FIREFLY_APP_KEY` | Secret, exactly 32 characters, generated once (`openssl rand -hex 16`). It encrypts stored data: **never change it**; losing it makes the data unreadable |
| `FIREFLY_IMPORTER_TOKEN` | Secret, Firefly's personal access token for the importer. Any value until it is created (see "First start") |
| `COMPOSE_PROFILES` | `importer` only while importing; absent otherwise |
| `FIREFLY_PORT`, `FIREFLY_IMPORTER_PORT` | Optional loopback ports, default 3011 and 3012 |

## Access and login

| Name | Proxy host target | Login |
| --- | --- | --- |
| `firefly.casa.home` | `http://firefly:8080` | Tinyauth; Firefly trusts its `Remote-Email` header |
| `firefly-importer.casa.home` | `http://firefly-importer:8080` | Tinyauth (the importer has no login of its own) |

Both proxy hosts use the Tinyauth block from `stacks/infra/README.md`. `firefly.casa.home` also gets the same two lines as Beszel, inside `location /` after `auth_request_set $redirection_url …`. They always overwrite the header, so a client cannot send its own:

```nginx
auth_request_set $tinyauth_email $upstream_http_remote_email;
proxy_set_header Remote-Email $tinyauth_email;
```

Firefly runs in remote user mode (`AUTHENTICATION_GUARD=remote_user_guard`): it asks for no password and logs in whoever the header names, creating the user on the first visit. Its email is `<user>@casa.home`, where `<user>` is the Tinyauth username. Keep Firefly's own two-factor authentication off: it would still be asked for in this mode.

**Trust limit:** Firefly does not check where the header comes from. The host (through `127.0.0.1:3011`) and any container on the `proxy` network could send one and open the web UI. That is the same trust as Radarr, Prowlarr and Bazarr, whose login is off behind Tinyauth. The API is not affected: it needs a token (below).

## First start

1. Open `firefly.casa.home` and sign in to Tinyauth: Firefly opens logged in. Follow its first-run screens: currency **EUR**, language **Español**, and your main bank account as the first asset account.
2. Create Firefly's personal access client once, or token creation fails with "Personal access client not found":

   ```sh
   docker exec firefly php artisan passport:client --personal --provider=users -n
   ```

3. Create the importer's token: **Opciones → Perfil → OAuth → Tokens de acceso personal → Crear nuevo token**, name `importer`. Copy it now: Firefly shows it once.
4. In Dockhand, set `FIREFLY_IMPORTER_TOKEN` to it (secret) and keep it there for every later import.

## Importing a CSV

1. In Dockhand, add `COMPOSE_PROFILES=importer` to the stack and press **Desplegar**.
2. Download the account's movements from the bank as CSV.
3. Open `firefly-importer.casa.home`, choose **Importar archivo** (file), upload the CSV and, if you have one, its configuration file. The first time, map the columns (date, description, amount, …), choose the Firefly account and download the configuration it offers at the end.
4. Keep that configuration file in `${DATA_ROOT}/firefly/importer/` (create the folder the first time): Backrest copies it, and the next import only needs the CSV and that file. The importer skips transactions it already imported, so overlapping date ranges are safe.
5. When done, remove `COMPOSE_PROFILES` and stop the importer: `docker rm -f firefly-importer` (removing the variable alone does not stop a running container).

## API for other services

Other containers on the `proxy` network read the API at `http://firefly:8080/api/v1/` with a personal access token in `Authorization: Bearer <token>` (create one per service, as in "First start"). It never goes through npm, so Tinyauth does not get in the way. Check: `GET /api/v1/about` returns the version.

## Not included

- **Bank sync** (Enable Banking through the importer): it needs an HTTPS callback address, and the homelab serves plain HTTP. Possible once the names are served over HTTPS.
- **Daily cron:** Firefly only needs it for recurring transactions and automatic budgets, which are not used. To add it, a pinned `alpine` container that calls `http://firefly:8080/api/v1/cron/<token>` once a day, with the same 32-character token in Firefly's `STATIC_CRON_TOKEN`.
- **Email:** off (`MAIL_MAILER=log`); login is delegated to Tinyauth.

## Data and backup

| Path | Content |
| --- | --- |
| `${DATA_ROOT}/firefly/database` | `database.sqlite`: every account and transaction |
| `${DATA_ROOT}/firefly/upload` | Attachments |
| `${DATA_ROOT}/firefly/importer` | Import configuration files, saved by hand |

All under `DATA_ROOT`, so the nightly Backrest snapshot includes them. Restoring needs the same `FIREFLY_APP_KEY` (stored in Dockhand). Firefly can also export everything as CSV (**Opciones → Exportar datos**) for a manual copy.

On Linux, the container runs as `www-data` (uid 33): `chown -R 33:33 ${DATA_ROOT}/firefly` after copying the data to a new host.

## Upgrading

Images are pinned. Before changing a tag, take a Backrest snapshot: Firefly migrates its database on start and cannot go back. Firefly and the importer have separate versions; check the importer's minimum Firefly version in its release notes.

## Checklist

- [x] Stack deploys from `main`; `firefly` healthy, database under `${DATA_ROOT}/firefly/database` (2026-12-12). The personal access client was created once after the first start.
- [x] `firefly.casa.home` opens logged in after Tinyauth (the owner set up Firefly and created the importer token); without a session it redirects to the login, also with a forged `Remote-Email` header (2026-12-12).
- [x] The importer starts with `COMPOSE_PROFILES=importer` and its token reaches the API (`/api/v1/about/user` 200 from the container); removing the variable does not stop it, so it was removed with `docker rm -f firefly-importer` (2026-12-12).
- [ ] The importer imports a real bank CSV, and re-importing it adds nothing; its configuration is saved under `${DATA_ROOT}/firefly/importer`.
- [x] The API answers with a token and refuses calls without one (throwaway test, 2026-12-11).
- [x] Uptime Kuma monitor `http://firefly:8080/health` is up and on the `homelab` status page (18 monitors); the portal card shows after Desmontar + Desplegar of `portal` (2026-12-12).
- [ ] Ports 3011 and 3012 are refused from another device. Both are published on `127.0.0.1` only (`docker ps`).
