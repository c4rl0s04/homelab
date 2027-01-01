# genealogy

[Gramps Web](https://www.grampsweb.org/): the family tree, with people, relationships, events, photos, documents, sources and maps of places.

Three containers, as in the official deployment: `gramps` (the web), `gramps-worker` (imports, exports and indexing) and `gramps-valkey` (the queue between them).

## Deploy with Dockhand

1. **Stacks → Git stack**, repository `homelab`, branch `main`, compose file `stacks/genealogy/compose.yaml`, with the variables `DATA_ROOT` and `TZ` (same as `hosts/<host>.env`). There are no secrets. Optional: `GRAMPS_PORT` (3013).
2. Press **Desplegar** and wait for `gramps` to turn healthy.
3. **On the host**, open `http://127.0.0.1:3013` and create the owner account. Do this before the next step: until an owner exists, whoever opens the page first can become it. Submit the form within 15 minutes of loading the page; after that it fails with a cross ("Token has expired"), so reload and fill it in again.
4. In npm, add the proxy host `gramps.casa.home` → `http://gramps:5000`, without the Tinyauth block.

## Access

`http://gramps.casa.home`, with Gramps Web's own accounts (not behind Tinyauth), so each relative can have their own. Self-registration is off: the owner adds users in the settings.

## Import and export

Both are in the menu: GEDCOM (`.ged`) and Gramps XML (`.gramps`). Two things to know before importing:

- Importing never merges: the same file twice duplicates everybody.
- Do not edit while an import runs. The database (SQLite) takes one writer at a time, and a failed import can leave part of the file in the tree.

Gramps Web does not read `.gpkg` files. Export `.gramps` from Gramps Desktop instead, and upload the photos as a ZIP in **Import Media Files**.

## Data and backup

Everything is under `${DATA_ROOT}/gramps` (tree, users, photos, search index and session key), which the Backrest plan already copies. To restore, stop the stack, copy the folder back and deploy. Moving to another host is the same.

## Upgrading

Take a Backrest snapshot, change the image tag and sync. If Gramps Web then asks to upgrade the tree, accept it; that step cannot be undone.

## Checklist

- [x] Throwaway run of this Compose file (2027-01-01): healthy, owner created, data refused without a login, registration refused, GEDCOM with accents imported and exported.
- [x] Deployed from `main` (2027-01-01); owner created; login through `gramps.casa.home` works from the host and from a phone; port 3013 is bound to `127.0.0.1` only.
- [x] Uptime Kuma monitor was up and on the `homelab` status page; the portal serves the card (2027-01-01).
