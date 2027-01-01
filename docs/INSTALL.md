# Installing from scratch

This guide sets the homelab up on an empty machine, with no data to restore. To move an existing install, follow "Moving to a new host" in the root `README.md` instead: it copies the data, so none of the first-start steps below are needed.

Each step says what to do; the stack READMEs keep the detail (variables, data, why). Allow an afternoon: most of the work is first-start setup inside the apps, which is not in Git.

## Before you start

| You need | Why | Without it |
| --- | --- | --- |
| A machine running Docker: Linux, or Windows with Docker Desktop | Everything runs in containers | — |
| A fixed LAN address for it, reserved in the router | Every `*.casa.home` name points to it | Names stop working when the address changes |
| A router whose DHCP lets you set the DNS server | Devices must ask AdGuard for the names | Set the DNS by hand on each device |
| A copy of this repository on GitHub (a fork) | Dockhand deploys from Git | Run each stack with `docker compose` instead (see each README) |
| A paid ProtonVPN plan with port forwarding | `media` downloads only through ProtonVPN | Leave `media` out, or adapt Gluetun to another provider |
| An NVIDIA GPU | Beszel's agent uses the NVIDIA image; Jellyfin can convert video on it | Remove `beszel-agent`, or use the plain `henrygd/beszel-agent` image without the GPU reservation. Jellyfin needs no change: it uses the CPU |

**The names are fixed to `casa.home`.** They appear in `infra` (Tinyauth), `monitoring` (Beszel), `tools` (Cobalt), `finance` (Firefly), `genealogy` (Gramps Web), `trek` and about twenty links in `portal`. Using another domain means changing those files and the AdGuard rewrite. Keep two labels before the last one (`casa.home`, not `home`): the shared login cookie needs a parent domain.

## 1. Host

1. Create the folders: one for data (`DATA_ROOT`), one for films with `downloads/` and `media/movies/` inside (`MEDIA_ROOT`), and one for backups on another disk (`BACKUP_ROOT`). On Linux, give the first two to user `1000:1000` (or your `PUID:PGID`).
2. Create the shared network with this exact range. qBittorrent and Beszel trust it:

   ```bash
   docker network create --subnet 172.21.0.0/16 proxy
   ```

3. Clone your fork anywhere and copy `hosts/example.env` to `hosts/<host>.env`. Set the three paths, `HOST_IP`, `PUID`, `PGID` and `TZ`. On Windows also set `DNS_BIND_IP` to the LAN address (see `stacks/infra/README.md`: port 53 is held by another service there).

## 2. Dockhand

1. From `stacks/dockhand`: `docker compose --env-file ../../hosts/<host>.env up -d`, then open `http://127.0.0.1:3001`.
2. Create the admin account, add the local Docker environment and turn authentication on.
3. If your fork is private, add a fine-grained GitHub token with read-only *Contents* access (Settings → Git → Credentials).

From here on, each stack is added as a **Git stack**: Stacks → Git stack, your repository, branch `main`, compose file `stacks/<name>/compose.yaml`, then its variables. **Create** only registers it: press **Desplegar** on its row. `stacks/dockhand/README.md` explains which action applies which change.

## 3. `infra`: names, proxy, login, backups

Deploy it with the variables in `stacks/infra/README.md`. Then, in this order:

1. **AdGuard** (`http://127.0.0.1:3000`): run the setup wizard, keeping the web interface on port 3000 and DNS on port 53. Then:
   - Filters → DNS rewrites: `*.home` → the host's LAN address;
   - Settings → DNS settings: upstream `https://9.9.9.10/dns-query`.
2. **Router:** set the DHCP DNS server to the host's LAN address. A second, public resolver keeps the Internet working when the host is off, but devices that pick it will not see the names (see `stacks/infra/README.md`).
3. **Tinyauth user:** run `docker run --rm -it ghcr.io/tinyauthapp/tinyauth:v5.2.0 user create --interactive`, paste the line it prints into `${DATA_ROOT}/tinyauth/users.txt` and redeploy `infra`.
4. **Nginx Proxy Manager** (`http://<host>:81`): create the admin account. Older versions instead log in with `admin@example.com` / `changeme` and ask you to change it.
5. **Proxy hosts:** add one per row of the name table in `stacks/infra/README.md`, scheme `http`, with websockets on. Paste the Tinyauth block from that README into Advanced on every row marked Tinyauth. The `beszel` host takes two extra lines (`stacks/monitoring/README.md`). `auth.casa.home` and `npm.casa.home` must never get the block. You can add the hosts of later stacks now: npm shows an error page until the container exists.
6. **Check:** from a phone on the Wi-Fi, `http://auth.casa.home` shows the login page.
7. **Turn AdGuard's own login off:** set `users: []` in `${DATA_ROOT}/adguardhome/conf/AdGuardHome.yaml` and redeploy. It is behind Tinyauth from now on.
8. **Backrest** (`http://127.0.0.1:9898`):
   - name the instance;
   - add a repository at `/repos/homelab` with a password you keep **outside** this machine (a password manager);
   - add a plan for `/userdata/homelab-data` with the excludes, schedule and retention from the table in `stacks/infra/README.md`;
   - run it once;
   - turn its own login off in its settings.

## 4. `monitoring`

1. Deploy with `DATA_ROOT` and `TZ`; leave the Beszel key and token empty for now.
2. **Uptime Kuma** (`http://status.casa.home`):
   - choose SQLite and create the account, then turn its own login off (Settings → Security);
   - add the monitors from `stacks/monitoring/README.md`, each by container name, with two retries;
   - create a status page with slug `homelab` listing all of them (the portal widget reads it).

   Monitors of stacks you have not deployed yet stay red until you do.
3. **Beszel:** follow "First start" in `stacks/monitoring/README.md` (account email `<tinyauth user>@casa.home`, then the agent's key and token as secrets, then redeploy).

## 5. `media`

Deploy with the variables in `stacks/media/README.md`. `QBIT_API_KEY` does not exist yet: use any placeholder for the first deploy and replace it in step 1. Then set up each app at its name. The addresses below are exactly what the apps expect; the "How the apps talk to each other" table in that README lists them all.

1. **qBittorrent** (`http://qbit.casa.home`):
   - log in as `admin` with the temporary password from `docker logs qbittorrent`;
   - Options → Downloads: default save path `/downloads/`, turn on "Keep incomplete torrents in" `/downloads/incomplete/`;
   - Options → BitTorrent: 4 active downloads at most, with "Do not count slow torrents in these limits" off;
   - add a category `movies` saving to `/downloads/movies`;
   - Options → Web UI: bypass authentication for clients in `172.21.0.0/16`;
   - create the Web UI API key, store it in Dockhand as the secret `QBIT_API_KEY`, and redeploy `media`.

   After a few minutes the listening port (Options → Connection) equals the port Gluetun forwards (`docker logs qb-port-sync`).
2. **Radarr** (`http://radarr.casa.home`):
   - turn its own login off: stop the container, set `<AuthenticationMethod>External</AuthenticationMethod>` in `${DATA_ROOT}/media/radarr/config.xml` and start it again. `DisabledForLocalAddresses` is not enough: npm forwards the client's address;
   - Settings → Media Management: root folder `/data/media/movies`;
   - Settings → Download Clients: qBittorrent, host `gluetun`, port `8080`, category `movies`;
   - Settings → Download Clients → Remote Path Mappings: host `gluetun`, remote `/downloads/`, local `/data/downloads/`;
   - optional: the quality profile and custom formats in `stacks/media/README.md` ("Quality and language rules").
3. **Prowlarr** (`http://prowlarr.casa.home`):
   - turn the login off the same way, in `${DATA_ROOT}/media/prowlarr/config.xml`;
   - Settings → Indexers: add a FlareSolverr proxy at `http://byparr:8191` with a tag;
   - add your indexers with that tag;
   - Settings → Apps: Radarr, Prowlarr server `http://prowlarr:9696`, Radarr server `http://radarr:7878`, with Radarr's API key (Radarr → Settings → General).
4. **Jellyfin** (`http://jellyfin.casa.home`): run the wizard, create your account and add a Movies library at `/media/movies`. TV and phone apps connect to `http://<host IP>:8096`. Then create an API key (Dashboard → API Keys) and add the Emby / Jellyfin connection in Radarr → Settings → Connect, with the values in `stacks/media/README.md`.
5. **Jellyseerr** (`http://jellyseer.casa.home`):
   - sign in with Jellyfin at `jellyfin:8096`;
   - add Radarr at `radarr` port `7878` with its API key, root folder `/data/media/movies`.
6. **Bazarr** (`http://bazarr.casa.home`):
   - Settings → Radarr: `radarr` port `7878` with its API key;
   - pick languages and subtitle providers;
   - Settings → Subtitles: automatic synchronization on, "Movies Score Threshold For Audio Sync" 85;
   - set authentication to none (it is behind Tinyauth).

If films and downloads share a mechanical disk, or the host has an NVIDIA GPU, see "Keeping playback smooth" in `stacks/media/README.md`.

## 6. `portal`, `tools`, `trek`, `finance`, `genealogy`

- **portal:** collect the five API keys listed in `stacks/portal/README.md` from Jellyfin, Jellyseerr, Radarr, Prowlarr and Bazarr, store them as secrets and deploy. qBittorrent, AdGuard and Kuma widgets need no key.
- **tools:** before deploying, prepare the OCR languages folder for Stirling-PDF as `stacks/tools/README.md` explains. Neko stays off unless you set `COMPOSE_PROFILES=neko`.
- **trek:** generate `TREK_ENCRYPTION_KEY` with `openssl rand -hex 32`, deploy, and log in with the admin password printed once in `docker logs trek` (see `stacks/trek/README.md`).
- **finance:** generate `FIREFLY_APP_KEY` (exactly 32 characters, `openssl rand -hex 16`) and set `FIREFLY_IMPORTER_TOKEN` to any value, then deploy. Create the two proxy hosts, `firefly.casa.home` with the `Remote-Email` lines. Open `firefly.casa.home` after the Tinyauth login, set EUR and the first account, run `docker exec firefly php artisan passport:client --personal --provider=users -n` once, create a personal access token for the importer, store it in `FIREFLY_IMPORTER_TOKEN` and follow "Importing a CSV" in `stacks/finance/README.md` for the first import.
- **genealogy:** deploy, create the owner account on the host at `http://127.0.0.1:3013`, and only then add the proxy host `gramps.casa.home` (see `stacks/genealogy/README.md`).

## 7. Check it works

- Every Uptime Kuma monitor is green.
- From a phone: one Tinyauth login opens `portal.casa.home` and the apps behind it.
- A film requested in Jellyseerr is downloaded, imported by Radarr and plays in Jellyfin.
- A Backrest backup completes, and a test restore to `/tmp/<name>` gives back a file.
- From another device, the loopback ports (`:7878`, `:9898`, …) do not answer: only the names do.
