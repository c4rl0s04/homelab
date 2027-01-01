# media

Films and downloads: Jellyfin, Jellyseerr, Radarr, Prowlarr, Bazarr and Byparr, plus qBittorrent behind a ProtonVPN gateway (Gluetun) that forwards a port automatically (qb-port-sync). Dockhand deploys it as a Git stack.

It was migrated on 2026-11-12 from an older single Compose project (`streaming`). The image digests and **container paths did not change**, so application settings such as library paths, the download client and indexer links kept working. Do not start both: their container names and ports overlap.

## Services

| Container | Job | Web UI | Login |
| --- | --- | --- | --- |
| `jellyfin` | Streams the library to TVs, phones and browsers | `jellyfin.casa.home`; port `8096` is open on the LAN for TV and phone apps | Jellyfin's own accounts |
| `jellyseerr` | Where people request films | `jellyseer.casa.home` (one `r`) → `127.0.0.1:5055` | Jellyfin accounts |
| `radarr` | Finds, downloads, renames and files films | `radarr.casa.home` → `127.0.0.1:7878` | Tinyauth (own login `External`) |
| `prowlarr` | Manages the indexers and pushes them to Radarr | `prowlarr.casa.home` → `127.0.0.1:9696` | Tinyauth (own login `External`) |
| `bazarr` | Downloads subtitles for Radarr's films | `bazarr.casa.home` → `127.0.0.1:6767` | Tinyauth (own login off) |
| `byparr` | Solves Cloudflare challenges for Prowlarr (FlareSolverr API), capped at 2 CPUs | none; `127.0.0.1:8191` | none |
| `gluetun` | ProtonVPN WireGuard tunnel and firewall; owns qBittorrent's network | qBittorrent's UI is published here: `qbit.casa.home` → `gluetun:8080`, `127.0.0.1:8080` | none of its own |
| `qbittorrent` | Downloads torrents, only through the VPN | through `gluetun:8080` | Tinyauth; its own login is skipped for the `proxy` subnet (`172.21.0.0/16` whitelist) |
| `qb-port-sync` | Copies ProtonVPN's forwarded port into qBittorrent's listening port every 5 minutes | none | uses `QBIT_API_KEY` |

## How the apps talk to each other

Every container is on infra's `proxy` network (this stack's default network *is* `proxy`), so apps reach each other by container name. These links are stored in each app's own database, not in Git; check them after a restore or a container rename.

| From | To | Address set in the app | Where |
| --- | --- | --- | --- |
| Jellyseerr | Jellyfin | `jellyfin:8096` | Jellyseerr settings → Jellyfin |
| Jellyseerr | Radarr | `radarr:7878`, root folder `/data/media/movies` | Jellyseerr settings → Services |
| Prowlarr | Radarr | Prowlarr `http://prowlarr:9696`, Radarr `http://radarr:7878`; Prowlarr pushes its indexers to Radarr as `http://prowlarr:9696/<id>/` | Prowlarr → Settings → Apps |
| Prowlarr | Byparr | `http://byparr:8191`, type FlareSolverr | Prowlarr → Settings → Indexers (proxies) |
| Radarr | qBittorrent | host `gluetun`, port `8080`, category `movies` | Radarr → Settings → Download Clients |
| Bazarr | Radarr | `radarr:7878` | Bazarr → Settings → Radarr |
| Radarr | Jellyfin | host `jellyfin`, port `8096`, a Jellyfin API key, Update Library on, map paths from `/data/media/movies` to `/media/movies` | Radarr → Settings → Connect (Emby / Jellyfin) |

Without the last link, Jellyfin can miss a film that Radarr replaced and fail to play it, because it still points to the old file.

### Paths

Radarr and qBittorrent see the download folder under different names, so Radarr has a **remote path mapping**: host `gluetun`, remote `/downloads/` → local `/data/downloads/`.

| Host folder | qBittorrent | Radarr / Bazarr | Jellyfin |
| --- | --- | --- | --- |
| `${MEDIA_ROOT}/downloads` | `/downloads` (unfinished in `incomplete/`, finished in `movies/`) | `/data/downloads` (also mounted as `/downloads`) | — |
| `INCOMPLETE_ROOT` (default `${MEDIA_ROOT}/downloads/incomplete`) | `/downloads/incomplete` | — | — |
| `${MEDIA_ROOT}/media/movies` | — | `/data/media/movies` (root folder; also mounted as `/movies`, an older root folder) | `/media/movies` (library) |

`/data` is all of `MEDIA_ROOT` in one mount, so downloads and the library are on the same filesystem as Radarr sees them.

### Quality and language rules

Radarr picks a release by quality first, then by custom format score. The profile "Películas 1080p", used by Jellyseerr and every film, allows 720p and 1080p from web and Blu-ray (no cinema recordings), upgrades up to WEB 1080p and has a minimum score of 0. 1080p releases need at least 30 MB per minute (Settings → Quality).

The profile's language is **Any**, because "Original" rejects a release labelled only as Spanish. These custom formats do the filtering:

| Custom format | Matches | Score |
| --- | --- | --- |
| Audio Castellano | `castellano`, `español`, `spanish` or `esp` in the title, not about subtitles; not with `latino` or `lat`, unless it says `castellano` | 100 |
| Solo latino | `latino` or `lat`, without `castellano` or `esp`, and no original language | -10000 |
| Solo otro idioma | Neither the original language, Spanish nor an unknown one | -10000 |
| Audio indio | Hindi, Tamil or Telugu in the title | -10000 |

Limits: an English 1080p release still beats a 720p one in Spanish, a film already at 1080p is not replaced for its language, and a release labelled only as Spanish may lack English audio.

### Keeping playback smooth

Downloads, subtitle syncs and playback compete for the disk that holds `MEDIA_ROOT`. On a mechanical disk that makes films stutter, so:

- **Unfinished downloads go to a faster disk.** Set `INCOMPLETE_ROOT` to a folder on an SSD and turn on qBittorrent → Options → Downloads → "Keep incomplete torrents in" `/downloads/incomplete`. Each film is copied once to `${MEDIA_ROOT}/downloads` when it completes.
- **At most 4 downloads at a time, slow ones included:** Options → BitTorrent → Torrent Queueing, maximum active downloads 4, "Do not count slow torrents in these limits" off. Four films usually need 12 to 64 GB. Keep at least that much free on the SSD; queued downloads that had already started and very large films add to it.
- **Bazarr syncs only doubtful subtitles:** Settings → Subtitles, automatic synchronization on, "Movies Score Threshold For Audio Sync" 85. A sync reads the whole film. If a subtitle above 85 is out of time, sync it by hand from the film's page in Bazarr.
- **Jellyfin converts video on the GPU.** Needs an NVIDIA GPU; on Linux, also the NVIDIA Container Toolkit with its `nvidia` runtime registered in Docker. Set `JELLYFIN_RUNTIME=nvidia`, then in Dashboard → Playback → Transcoding choose NVIDIA NVENC, enable decoding of H.264, HEVC (8 and 10 bit), VC1 and VP9, and turn on tone mapping for HDR films. Check it with `docker exec jellyfin nvidia-smi -L`.

Image subtitles (PGS, DVDSUB) make Jellyfin convert the whole video in a browser. External or SUBRIP subtitles avoid it.

To go back: let the unfinished downloads end, remove the two variables, redeploy, and choose no hardware acceleration in Jellyfin. With `JELLYFIN_RUNTIME=nvidia` on a host without that runtime, the container does not start.

### VPN and the forwarded port

- `qbittorrent` and `qb-port-sync` use `network_mode: service:gluetun`: they have no network of their own. Gluetun's firewall lets traffic out only through the WireGuard tunnel, so if the VPN drops, downloads stop instead of leaking. `FIREWALL_INPUT_PORTS=8080` lets npm reach the web UI.
- ProtonVPN forwards one port for incoming peers and may change it on every reconnect. Gluetun writes it to `/tmp/gluetun/forwarded_port` (the shared volume `gluetun_port`). qb-port-sync reads it and sets qBittorrent's listening port through the API.
- Gluetun's health check allows 2 minutes to connect (`start_period`). qBittorrent waits until it is healthy, which avoids a failed first start.
- Recreating `gluetun` cuts the network of the two containers inside it. Restart them after it; a stack redeploy does this in order.

## Deploy with Dockhand

Git stack `media`: repository `homelab`, branch `main`, compose file `stacks/media/compose.yaml`. Stack variables, also listed in `.env.example`:

| Variable | Windows PC value |
| --- | --- |
| `DATA_ROOT` | `E:/homelab/data` |
| `MEDIA_ROOT` | `E:/homelab/media` (holds `downloads/` and `media/`) |
| `TZ` | `Europe/Madrid` |
| `PUID` / `PGID` | `1000` |
| `PROTON_WG_PRIVATE_KEY` | Secret. A ProtonVPN WireGuard configuration with port forwarding (NAT-PMP) on: its `PrivateKey` |
| `QBIT_API_KEY` | Secret. qBittorrent's Web UI API key (`WebUI\APIKey` in its config) |
| `INCOMPLETE_ROOT` | Optional. A folder on the SSD for unfinished downloads; see "Keeping playback smooth" |
| `JELLYFIN_RUNTIME` | Optional. `nvidia` to convert video on the GPU; unset, Jellyfin uses the CPU |

Requires `infra` first: it provides the names, the login and the `proxy` network this stack joins.

## Data

| Path | Content | Backed up |
| --- | --- | --- |
| `${DATA_ROOT}/media/<app>/` | Settings and databases of each app (`radarr/radarr.db`, `prowlarr/prowlarr.db`, `jellyseerr/settings.json`, `qbittorrent/qBittorrent/qBittorrent.conf`, …) | Yes (Backrest; log folders excluded) |
| `${DATA_ROOT}/media/jellyfin-cache/` | Jellyfin image and transcode cache; regenerates | Yes (small) |
| `${MEDIA_ROOT}/media/` | Films | No: re-downloadable; protect separately if needed |
| `${MEDIA_ROOT}/downloads/` | qBittorrent downloads | No |
| `${INCOMPLETE_ROOT}` | Unfinished downloads | No |

## Checklist

- [x] Cutover done and verified 2026-11-12:
  - backup taken first, and app configs copied with identical file counts and sizes;
  - Gluetun healthy on its own ProtonVPN exit IP, and the forwarded port synced into qBittorrent;
  - all web UIs and names respond;
  - Jellyfin keeps its server identity and its library (`/media/movies`).
- [x] Own logins off behind Tinyauth (2026-11-13 and 11-15; details in `stacks/infra/README.md`).
- [x] Byparr capped at 2 CPUs (2026-11-16): its headless Chrome spiked past that and slowed other stacks.
- [x] Radarr tells Jellyfin about new and replaced films, and Bazarr also uses the YIFY provider, which needs no account (2027-01-01). Checked: the connection settings; not yet seen on a real import.
- [x] GPU conversion on (2027-01-01): a film with image subtitles plays and the FFmpeg log shows `h264_nvenc` at 2.9x; it was 1.02x on the CPU.
- [x] Radarr language rules (2027-01-01): in real searches, a release labelled only as Spanish scores 100 and is no longer rejected for its language, and French-only and Ukrainian-only ones are rejected. Not yet seen: a download chosen by these rules.
- [ ] Unfinished downloads on the SSD: one download goes from start to library and leaves nothing behind.
- [ ] Bazarr threshold at 85: a subtitle above it is saved without an audio sync.
- [ ] A film plays for 10 minutes without stopping while 4 downloads run.
- Known issue: Radarr and Prowlarr log SSL errors reaching their update and notification servers. The old logs show the same before the migration, so it is a host network issue, not the cutover.
