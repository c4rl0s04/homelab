# Proposal

## Why

Saving a video or audio clip from a social network today means using a public website full of ads and trackers, or a command-line tool. Cobalt does this from a paste-a-link page; the README roadmap already lists it for `tools`, waiting on "packaging and access checks". This change does those checks and adds it.

## What Changes

- Add the cobalt API (`ghcr.io/imputnet/cobalt`, pinned to 11.7.1) to the `tools` stack.
- Add the cobalt web page, which has no official image: a small image built in this repository from the cobalt source at a pinned commit, serving the static build.
- Serve both on one name, `cobalt.casa.home`: the page at `/` and the API at `/api/`, behind Tinyauth like the other tools.
- Register it the way every web service is registered: name table, Uptime Kuma monitor, portal card, architecture map and README.
- Move Cobalt from the roadmap to the deployed services in the README.

Out of scope:

- Access from outside the home network (waits for Tailscale, as for every other service).
- YouTube session tokens (`yt-session-generator`) and cookies for logged-in content. Added later only if public content fails often.
- Automatic updates: the upstream example uses Watchtower; this homelab pins images and updates them on purpose.

No GitHub issue exists for this change.

## Capabilities

### New Capabilities

- `media-downloader`: downloading media from a pasted link through a self-hosted page on the home network.

### Modified Capabilities

None.

## Impact

- `stacks/tools/compose.yaml`: two new services, `cobalt-api` and `cobalt-web`.
- New build context for the web image (Dockerfile only; no application code).
- State outside Git: an npm proxy host with a custom `/api/` location and the Tinyauth block, an Uptime Kuma monitor.
- Docs: `stacks/tools/README.md`, `stacks/infra/README.md` name table, `stacks/portal/compose.yaml` card, `docs/architecture.html` and its PNGs, root `README.md`.
- Resources: the API holds tunnels in memory only; no data under `DATA_ROOT` and nothing new to back up.
