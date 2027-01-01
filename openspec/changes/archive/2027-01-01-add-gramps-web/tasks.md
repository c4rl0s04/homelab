# Tasks

## 1. Add the stack

- [x] 1.1 Add `stacks/genealogy/compose.yaml` and `README.md`. Verified by running the Compose file as a throwaway project: healthy, login required, registration refused, GEDCOM with accents imported and exported.

## 2. Register the service

- [x] 2.1 Add it to the Dockhand, name and monitor tables, `AGENTS.md`, the portal card and its `INFO` entry, the root `README.md` and `docs/INSTALL.md`. Verified by `bash scripts/check.sh` and review.
- [x] 2.2 Add it to `docs/architecture.html` (re-render both PNGs) and `docs/map/index.html`. Verified by viewing them.

## 3. Owner steps (outside Git)

- [x] 3.1 Owner: add the Git stack `genealogy` in Dockhand with `DATA_ROOT` and `TZ`, and deploy. Verified when `gramps` is healthy.
- [x] 3.2 Owner: create the owner account on the host at `http://127.0.0.1:3013`, then add the npm proxy host `gramps.casa.home` → `gramps:5000`. Verified when the login page opens from a phone and port 3013 does not.
- [x] 3.3 Owner: add the Uptime Kuma monitor `http://gramps:5000/ready` to the `homelab` status page; Desmontar and Desplegar `portal`. Verified when the monitor is up and the card shows.

## 4. Final check

- [x] 4.1 Run `bash scripts/check.sh`; it passes.

## Workflow follow-up

- After merge and the owner steps: archive the change with `openspec-archive-change`.
