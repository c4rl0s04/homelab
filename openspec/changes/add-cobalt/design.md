# Design

## Context

The change belongs to the `tools` stack, next to PairDrop, Stirling-PDF and Neko. Every web UI there sits behind Tinyauth through Nginx Proxy Manager (npm) with its port on `127.0.0.1`. Cobalt has two parts: an API (official image, port 9000, no data except an optional key file) and a static SvelteKit web page whose API address (`WEB_DEFAULT_API`) is fixed at build time and which has no official image.

## Goals / Non-Goals

**Goals:**
- Both parts pinned, portable to the Linux host, and deployed by Dockhand like the rest of `tools`.
- No unauthenticated access: the page behind Tinyauth, the API behind a key.

**Non-Goals:**
- Public exposure or Turnstile.

## Decisions

### Two names: the page behind Tinyauth, the API behind a key
`cobalt.casa.home` serves the page and `cobalt-api.casa.home` serves the API at its root. `API_URL` is `http://cobalt-api.casa.home/` and the page is built with `WEB_DEFAULT_API` set to the same address.

The API must be at the root of its own name: the page keeps only the origin of `WEB_DEFAULT_API` and calls `<origin>/`, and the API builds its download (tunnel) links as `<origin>/tunnel`. Both were checked on 2026-12-10 with 11.7.1; the first design (one name, API under `/api/`) failed in the browser for this reason.

Because the page calls the API from another origin, the browser does not send the Tinyauth cookie with those calls, so the API cannot sit behind Tinyauth. It requires an API key instead (`API_AUTH_REQUIRED=1`, keys in `${DATA_ROOT}/cobalt/keys.json`, read-only, never in Git). Each browser stores the key once in cobalt's settings (instances → instance access key). CORS is limited to the page (`CORS_WILDCARD=0`, `CORS_URL=http://cobalt.casa.home`).

Alternatives: one name with the API under a path (does not work, see above); API open on the home network without a key (simpler, but any device at home could use it to fetch arbitrary URLs: rejected by the owner).

### Build the web image in this repository
`stacks/tools/cobalt-web/Dockerfile` clones cobalt at the API image's commit (a real clone: the build reads version info from `.git`), builds the page, and copies the static output into a pinned nginx image. Its `nginx.conf` sets the cross-origin isolation headers upstream ships in `_headers` (needed by in-browser remuxing) and serves `.mjs` as JavaScript, which nginx's default types lack. Dockhand builds it on deploy (`build:` in Compose). This is packaging, not custom application code, so it stays within the "no custom code" rule.

Alternative: a community-built web image (unknown maintainer, would still need our API address baked in: rejected).

### API settings
Default rate limits; `read_only: true` and `init: true` as in the upstream example; the log cap and a CPU limit like the other spiky services (video remuxing can spike).

### No Watchtower
Images are pinned (`11.7.1`) and updated on purpose, like the rest of the homelab. A version bump also moves the web image's commit to the one the API reports at `GET /`.

## Risks / Trade-offs

- [The key is a shared secret in each browser's local storage] → Home-network only; rotate it by editing the key file and redeploying.
- [In-browser remuxing stalled in the test browser (an embedded pane) although its files load correctly] → Check it in a normal browser during the owner steps; if it stalls there too, set cobalt's local processing to disabled, which downloads through the API (verified).
- [The web build needs Node and pnpm at build time and may break on a new upstream commit] → Pinned commit; the build runs only when the pin changes.
- [YouTube often blocks unauthenticated server downloads] → Accepted; session tokens are out of scope until they are needed.
- [Web code license is CC-BY-NC-SA-4.0 and the branding is copyrighted] → Personal, non-commercial, unmodified use; keep the license notice.

## Migration Plan

New services only. Rollback: remove the two services, the two proxy hosts and the key file; nothing else depends on them.
