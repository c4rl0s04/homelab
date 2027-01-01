# Proposal

## Why

The owner wants a private place for the family tree: people, relationships, events, photos, documents, sources and maps. Gramps Web does this out of the box.

## What Changes

- Add one more stack, `genealogy`, with the three services of the official deployment: Gramps Web (`26.12.2`), its Celery worker and Valkey.
- Serve it at `gramps.casa.home` with Gramps Web's own accounts, like TREK.
- Register it like every other web service: name table, monitor, portal card, maps, README and install guide.

Out of scope, at the owner's request to keep it simple:

- Remote access through Tailscale, which stays on the roadmap for the whole homelab.
- Any backup beyond the existing one: the data sits under `DATA_ROOT`, which Backrest already copies.
- Native `.gpkg` packages, which Gramps Web does not support, and connections to FamilySearch, PARES or other archives, which are only consulted.

No GitHub issue exists for this change.

## Capabilities

### New Capabilities

- `family-archive`: keeping a private family tree with its media and sources on the home network.

### Modified Capabilities

None.

## Impact

- New `stacks/genealogy/compose.yaml` and `README.md`; the usual documentation and portal entries.
- State outside Git: the Dockhand stack (`DATA_ROOT`, `TZ`, no secrets), one npm proxy host, one monitor, and the Gramps Web accounts and tree.
- About 560 MB of memory at rest (measured) and a 2.85 GB image.
