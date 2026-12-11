# Tasks

## 1. Check Firefly behind the proxy before writing the stack

- [x] 1.1 Run the pinned images (`fireflyiii/core:version-6.7.17`, `fireflyiii/data-importer:version-2.3.12`) as a throwaway Compose project with SQLite in a scratch folder and `AUTHENTICATION_GUARD=remote_user_guard`, `AUTHENTICATION_GUARD_HEADER=HTTP_REMOTE_EMAIL`. Verified: a request with a `Remote-Email` header opens Firefly logged in; an API call with that header but no token is refused; an API call with a personal access token returns `/api/v1/about`; the importer reaches Firefly with the token and imports a sample CSV. Remove the project and its folder afterwards.
- [x] 1.2 Record the measured memory of Firefly and the importer at idle in design.md. Verified by `docker stats` during 1.1.

## 2. Add the stack

- [x] 2.1 Add `stacks/finance/compose.yaml` with `firefly` and `firefly-importer` (profile `importer`) as in design.md: pinned images, log cap, `restart: unless-stopped`, loopback ports 3011 and 3012, `proxy` network, data under `${DATA_ROOT}/firefly` (`database`, `upload`, `importer`), healthcheck, required variables with `:?`. Verified by `docker compose -f stacks/finance/compose.yaml --env-file hosts/example.env config --quiet`, with and without `--profile importer`.
- [x] 2.2 Add `stacks/finance/README.md`: what each service does, the variable table (how to generate the 32-character `FIREFLY_APP_KEY` and never change it), the login model and its trust limit, the two npm proxy hosts with the `Remote-Email` lines, how to create the importer token, how to turn the importer on and off, how to import a CSV and where its configuration is kept, why there is no cron and how to add it, API access for other services, backups, upgrade notes, and an empty dated checklist. Verified by reading it against the compose file.
- [x] 2.3 Add `finance` to the Git stack table in `stacks/dockhand/README.md` and to the stack list in `AGENTS.md`; add the Firefly rows to the "State that lives outside Git" table. Verified by review.

## 3. Register the service

- [x] 3.1 Add `firefly.casa.home` and `firefly-importer.casa.home` to the name table in `stacks/infra/README.md` (Tinyauth; Firefly trusts `Remote-Email`). Verified by review.
- [x] 3.2 Add the Firefly monitor to the monitor table in `stacks/monitoring/README.md`. Verified by review.
- [x] 3.3 Add a portal card and its `INFO` entry in `stacks/portal/compose.yaml`. Verified by `bash scripts/check.sh`.
- [x] 3.4 Add the `finance` stack to `docs/architecture.html` and re-render both PNGs (1640x1250, scale 2, light and dark). Verified by viewing the PNGs.
- [x] 3.5 Add Firefly to `docs/map/index.html` (node in a `finance` zone; the "open an app" journey still works) and keep the README Mermaid flows in step. Verified in the browser at desktop and phone widths.
- [x] 3.6 Add the `finance` section to the root `README.md` (stacks, services, stack count) and its first-start steps to `docs/INSTALL.md` (first login, token, redeploy, first CSV import). Verified by review.

## 4. Owner steps (outside Git)

- [ ] 4.1 Owner: in Dockhand, add the Git stack `finance` from `stacks/finance/compose.yaml` with `DATA_ROOT`, `TZ`, `FIREFLY_APP_KEY` and a placeholder `FIREFLY_IMPORTER_TOKEN`, and deploy. Verified when `firefly` is healthy in Dockhand.
- [ ] 4.2 Owner: create the npm proxy hosts `firefly.casa.home` → `firefly:8080` (Tinyauth block plus the two `Remote-Email` lines) and `firefly-importer.casa.home` → `firefly-importer:8080` (Tinyauth block). Verified when `firefly.casa.home` opens logged in after the Tinyauth login.
- [ ] 4.3 Owner: in Firefly, set up the first asset account and currency (EUR), run `docker exec firefly php artisan passport:client --personal --provider=users -n` once, then create a personal access token (Profile → OAuth → Personal access tokens). Verified when the token is shown once.
- [ ] 4.4 Owner: set `FIREFLY_IMPORTER_TOKEN` to that token and `COMPOSE_PROFILES=importer` in Dockhand, and deploy. Verified when the importer's start page shows it is connected to Firefly.
- [ ] 4.5 Owner: import one month of the bank's CSV export with the importer and save its configuration file to `${DATA_ROOT}/firefly/importer`. Then remove `COMPOSE_PROFILES` and stop the importer. Verified when the transactions appear, a second import of the same file adds none, and only `firefly` keeps running.
- [ ] 4.6 Owner: add an Uptime Kuma monitor for `firefly` and put it on the `homelab` status page. Verified when the monitor is up.
- [ ] 4.7 Owner: from another device, check that ports 3011 and 3012 are refused (3012 while the importer is on) and that both names without a session redirect to the Tinyauth login. Verified by the refusals and the redirect.

## 5. Final check

- [x] 5.1 Run `bash scripts/check.sh`; it passes.

## Workflow follow-up

- After merge and the owner steps: archive the change with `openspec-archive-change`.
