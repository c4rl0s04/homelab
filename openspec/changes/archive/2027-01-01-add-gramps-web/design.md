# Design

## Context

A new stack, `genealogy`, owns Gramps Web. It follows the official Compose example, adapted to this repository: pinned images, loopback port, `proxy` network, data under `DATA_ROOT`, log cap. Facts marked *tested* come from throwaway runs on this host on 2027-01-01, since removed.

## Goals / Non-Goals

**Goals:** the official deployment as one more stack, with as little to configure as possible.

**Non-Goals:** Tailscale, extra backups, PostgreSQL, OIDC, email.

## Decisions

- **Own accounts, no Tinyauth.** Relatives need their own users and roles, and a second login in front would add nothing. Self-registration is off.
- **Owner created on the host first.** With no users yet, Gramps Web lets any visitor create the owner (*tested*), so the proxy host is added afterwards.
- **No secrets to set.** The image generates its session key on first start and keeps it under `DATA_ROOT`.
- **SQLite with one web process.** With two processes, two people saving at once lost 7 of 30 edits to "database is locked"; with one, all 30 were saved (*tested*). PostgreSQL would avoid it at the cost of another container.
- **Caches in named volumes.** Web and worker share them, and they need no backup.
- **Health check in Compose.** The image ships none (*tested*). It calls `/ready`, which Uptime Kuma also uses.

State outside Git: see proposal.md.

## Risks / Trade-offs

- [Editing during an import can make it fail halfway] → README warning.
- [An upgrade may change the tree's schema for good] → Pinned version; Backrest snapshot first.
- [The map loads tiles from public map services in the visitor's browser] → Accepted; the tree is not sent.

## Migration Plan

New service only. Rollback: stop the stack and remove its proxy host and monitor.

## Open Questions

None.
