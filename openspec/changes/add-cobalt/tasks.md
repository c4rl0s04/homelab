# Tasks

## 1. Check the API behind a proxy

- [x] 1.1 Run the pinned API (`ghcr.io/imputnet/cobalt:11.7.1`) behind a throwaway nginx and download a public test link end to end. Verified: info and a YouTube download work; tunnel links are built from the origin of `API_URL`, not its path.

## 2. Package the web page

- [x] 2.1 Add `stacks/tools/cobalt-web/Dockerfile` and `nginx.conf`: clone cobalt at the API's commit, build the page with `WEB_DEFAULT_API`, serve the static output from a pinned nginx image with the isolation headers and the `.mjs` type. Verified: local build; in a browser, the page called the keyed API on another origin and offered the download.

## 3. Add the services

- [ ] 3.1 Add `cobalt-api` and `cobalt-web` to `stacks/tools/compose.yaml`: pinned image and build, log cap, `127.0.0.1` ports (3010 for the API, 3009 for the web page), `proxy` network, CPU limit on the API, key file read-only from `${DATA_ROOT}/cobalt/keys.json`, environment from design.md. Verified by `bash scripts/check.sh`.
- [ ] 3.2 Document both in `stacks/tools/README.md` (variables, the key file and how to create and rotate it, what is backed up, license note, dated checklist). Verified by reading the README against the compose file.

## 4. Register the service

- [ ] 4.1 Add `cobalt.casa.home` (Tinyauth) and `cobalt-api.casa.home` (no Tinyauth, key required) to the name table in `stacks/infra/README.md`. Verified by review.
- [ ] 4.2 Add a portal card and its `INFO` entry in `stacks/portal/compose.yaml`. Verified by `bash scripts/check.sh`.
- [ ] 4.3 Add Cobalt to `docs/architecture.html` and re-render both PNGs; move it from the roadmap to the `tools` section of the root README. Verified by viewing the PNGs.

## 5. Owner steps (outside Git)

- [ ] 5.1 Owner: create `${DATA_ROOT}/cobalt/keys.json` with one key as documented in `stacks/tools/README.md`. Verified when the file exists and is valid JSON.
- [ ] 5.2 Owner: sync the `tools` stack in Dockhand. Verified when both containers run and the API log says the keys loaded.
- [ ] 5.3 Owner: create the npm proxy hosts `cobalt.casa.home` → `cobalt-web:80` with the Tinyauth block, and `cobalt-api.casa.home` → `cobalt-api:9000` without it. Verified when the page loads after login.
- [ ] 5.4 Owner: in each browser, enter the key in cobalt's settings (instances → instance access key) and download a public link; if in-browser remuxing stalls, set local processing to disabled. Verified when the file downloads.
- [ ] 5.5 Owner: add an Uptime Kuma monitor for `cobalt-api` and put it on the `homelab` status page. Verified when the monitor is up.
- [ ] 5.6 Owner: from another device, check that ports 3009 and 3010 are refused, that the page without a session redirects to the login, and that the API without a key answers `error.api.auth.key.missing`.

## 6. Final check

- [ ] 6.1 Run `bash scripts/check.sh`; it passes.

## Workflow follow-up

- After merge and the owner steps: archive the change with `openspec-archive-change`.
