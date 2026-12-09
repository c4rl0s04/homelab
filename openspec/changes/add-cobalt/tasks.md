# Tasks

## 1. Check the API under a path prefix

- [ ] 1.1 Run the pinned API (`ghcr.io/imputnet/cobalt:11.7.1`) locally behind a throwaway nginx that serves it under `/api/`, and download a public test link end to end. Verified when the file downloads through the `/api/` address; if it does not, stop and update design.md with the two-name fallback before continuing.

## 2. Package the web page

- [ ] 2.1 Add `stacks/tools/cobalt-web/Dockerfile`: clone cobalt at a pinned commit, build the web page with `WEB_DEFAULT_API=http://cobalt.casa.home/api/`, serve the static output from a pinned nginx image. Verified by a local `docker build` and opening the page.

## 3. Add the services

- [ ] 3.1 Add `cobalt-api` and `cobalt-web` to `stacks/tools/compose.yaml`: pinned image and build, log cap, `127.0.0.1` ports (3010 for the API, 3009 for the web page), `proxy` network, CPU limit on the API, environment from design.md. Verified by `bash scripts/check.sh`.
- [ ] 3.2 Document both in `stacks/tools/README.md` (variables, no data to back up, license note, dated checklist). Verified by reading the README against the compose file.

## 4. Register the service

- [ ] 4.1 Add `cobalt.casa.home` to the name table in `stacks/infra/README.md`, including the `/api/` custom location. Verified by review.
- [ ] 4.2 Add a portal card and its `INFO` entry in `stacks/portal/compose.yaml`. Verified by `bash scripts/check.sh`.
- [ ] 4.3 Add Cobalt to `docs/architecture.html` and re-render both PNGs; move it from the roadmap to the `tools` section of the root README. Verified by viewing the PNGs.

## 5. Owner steps (outside Git)

- [ ] 5.1 Owner: sync the `tools` stack in Dockhand. Verified when both containers run.
- [ ] 5.2 Owner: create the npm proxy host `cobalt.casa.home` → `cobalt-web:80` with the Tinyauth block, and a custom location `/api/` → `cobalt-api:9000/`. Verified when the page loads after login and a public link downloads.
- [ ] 5.3 Owner: add an Uptime Kuma monitor for `cobalt-api` and put it on the `homelab` status page. Verified when the monitor is up.
- [ ] 5.4 Owner: from another device, check that ports 3009 and 3010 are refused and that a browser without a session is redirected to the login.

## 6. Final check

- [ ] 6.1 Run `bash scripts/check.sh`; it passes.

## Workflow follow-up

- After merge and the owner steps: archive the change with `openspec-archive-change`.
