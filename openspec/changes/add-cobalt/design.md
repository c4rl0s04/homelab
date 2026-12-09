# Design

## Context

The change belongs to the `tools` stack, next to PairDrop, Stirling-PDF and Neko. Every web UI there sits behind Tinyauth through Nginx Proxy Manager (npm) with its port on `127.0.0.1`. Cobalt has two parts: an API (official image, no persistent data, port 9000) and a static SvelteKit web page whose API address (`WEB_DEFAULT_API`) is fixed at build time and which has no official image.

## Goals / Non-Goals

**Goals:**
- Both parts pinned, portable to the Linux host, and deployed by Dockhand like the rest of `tools`.
- One login for the page and the API.

**Non-Goals:**
- Public exposure, API keys or Turnstile (the Tinyauth check is the access control).

## Decisions

### One name, API under `/api/`
The page calls the API from the browser. With two names (`cobalt` and `cobalt-api`), the API calls are cross-origin: the browser does not follow the Tinyauth redirect for them, so the API would have to go without the login or with API keys. With one name, the calls are same-origin, the Tinyauth cookie goes with them, and one npm proxy host covers both: `/` to `cobalt-web`, a custom location `/api/` to `cobalt-api:9000` with the prefix stripped. `API_URL` and `WEB_DEFAULT_API` are both `http://cobalt.casa.home/api/`.

Alternatives: two names with the API open on the home network (no login on an endpoint that fetches arbitrary URLs: rejected); API only, used from the public cobalt.tools page (an `https` page cannot call an `http` home address: rejected).

### Build the web image in this repository
A Dockerfile in `stacks/tools/cobalt-web/` clones cobalt at a pinned commit, builds the page with `WEB_DEFAULT_API` set, and copies the static output into a pinned nginx image. Dockhand builds it on deploy (`build:` in Compose). This is packaging, not custom application code, so it stays within the "no custom code" rule.

Alternative: a community-built web image (unknown maintainer, would still need our API address baked in: rejected).

### Settings for the API
`API_URL` as above; `CORS_WILDCARD=0` with `CORS_URL=http://cobalt.casa.home`; default rate limits; `read_only: true` and `init: true` as in the upstream example; the log cap and a CPU limit like the other spiky services (video remuxing can spike). No volumes.

### No Watchtower
Images are pinned (`11.7.1`) and updated on purpose, like the rest of the homelab.

## Risks / Trade-offs

- [The API may not work under a path prefix: its tunnel links are built from `API_URL`] → Task 1 checks a real download through `/api/` before the rest of the work; if it fails, fall back to a second name with the API behind Tinyauth and the page built with that address, and update this design.
- [The web build needs Node and pnpm at build time and may break on a new upstream commit] → Pin the commit; the build runs only when the pin changes.
- [YouTube often blocks unauthenticated server downloads] → Accepted; session tokens are out of scope until they are needed.
- [Web code license is CC-BY-NC-SA-4.0 and the branding is copyrighted] → Personal, non-commercial, unmodified use; keep the license notice.

## Migration Plan

New services only. Rollback: remove the two services and the proxy host; nothing else depends on them.
