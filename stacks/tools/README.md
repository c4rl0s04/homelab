# tools

Small everyday tools with no shared state, so they can be stopped or redeployed without touching anything else.

| Service | What it does | Name | Login |
| --- | --- | --- | --- |
| [PairDrop](https://github.com/schlagmichdoch/PairDrop) | Send files between devices on the home network, like AirDrop | `drop.casa.home` → `pairdrop:3000` | None: anyone on the home network can use it |
| [Neko](https://github.com/m1k1o/neko) | A Firefox inside a container, streamed to any device; several people can use it at once | `browser.casa.home` → `neko:8080` | Tinyauth (its own login is off) |
| [Stirling-PDF](https://github.com/Stirling-Tools/Stirling-PDF) | Merge, split, compress, OCR and sign PDFs locally | `pdf.casa.home` → `stirling-pdf:8080` | Tinyauth (its own login is off) |
| [Cobalt](https://github.com/imputnet/cobalt) page | Save video or audio from a pasted link (YouTube, Instagram, TikTok, Reddit…) | `cobalt.casa.home` → `cobalt-web:80` | Tinyauth |
| Cobalt API | Fetches and remuxes the media for the page | `cobalt-api.casa.home` → `cobalt-api:9000` | API key (see below) |

## Deploy with Dockhand

Git stack `tools`: repository `homelab`, branch `main`, compose file `stacks/tools/compose.yaml`. Stack variables (no secrets):

| Variable | Windows PC value |
| --- | --- |
| `DATA_ROOT` | `E:/homelab/data` |
| `TZ` | `Europe/Madrid` |
| `HOST_IP` | This machine's LAN address, reserved in the router (e.g. `192.168.1.10`) |

Optional: `PAIRDROP_PORT` (3005), `STIRLING_PDF_PORT` (3006), `NEKO_PORT` (3008), `COBALT_WEB_PORT` (3009), `COBALT_API_PORT` (3010), all on `127.0.0.1` only.

Before the first deploy with Cobalt, create its key file (see Notes). If it is missing, Docker creates a folder in its place and the API does not start.

npm proxy hosts:

- `drop.casa.home` → `http://pairdrop:3000`, websockets on, no Tinyauth. PairDrop groups devices by the client address npm passes in `X-Forwarded-For`; private addresses all count as one network, so every device at home sees the others.
- `browser.casa.home` → `http://neko:8080`, websockets on, with the Tinyauth block.
- `pdf.casa.home` → `http://stirling-pdf:8080`, with the Tinyauth block from `stacks/infra/README.md`.
- `cobalt.casa.home` → `http://cobalt-web:80`, with the Tinyauth block.
- `cobalt-api.casa.home` → `http://cobalt-api:9000`, **without** the Tinyauth block: the page calls it from another origin, where the login cookie is not sent. The API key protects it instead.

## Notes

- PairDrop has no data. Files go device to device over WebRTC; the server only introduces them. Over plain HTTP a few browser extras are unavailable (copy button, installing it as an app, notifications); sending files works.
- Stirling-PDF keeps settings in `${DATA_ROOT}/stirling-pdf/configs` and saved files in `${DATA_ROOT}/stirling-pdf/storage`, backed up with the rest of `DATA_ROOT`. It is a Java app: the first start takes about a minute, and it is capped at 4 GB of memory.
- OCR languages live in `${DATA_ROOT}/stirling-pdf/tessdata`, which replaces the image's folder. The image has no Spanish, so on a new host create it before deploying:

  ```bash
  docker cp stirling-pdf:/usr/share/tesseract-ocr/5/tessdata/. "$DATA_ROOT/stirling-pdf/tessdata/"   # from a first deploy without the mount
  curl -fL -o "$DATA_ROOT/stirling-pdf/tessdata/spa.traineddata" https://github.com/tesseract-ocr/tessdata_fast/raw/main/spa.traineddata
  ```

  It is part of `DATA_ROOT`, so a restored backup already has it.

- **Neko is off by default** (Compose profile `neko`): over the LAN it was too slow to be useful. To use it, add the stack variable `COMPOSE_PROFILES=neko` to `tools` in Dockhand and deploy; remove it and deploy again (then `docker rm -f neko`) to turn it off. Its npm name, portal card and Kuma monitor (paused) stay in place.
- Neko streams video and input over WebRTC on UDP 52000–52100. These ports are published on `HOST_IP`, the LAN address, and announced with `NEKO_WEBRTC_NAT1TO1`; the web page itself only sets up the connection.
  - It has no own login (`noauth`), so everyone who passes Tinyauth is an admin.
  - The browser is not saved: a redeploy starts it clean.
  - It uses up to 3 GB of memory.

- **Cobalt** has two parts. The API is the official image. The page has no official image: `cobalt-web/` builds it from the cobalt source at the API's commit (Dockhand builds it on deploy) and serves it with nginx.
  - **Key file.** The API refuses requests without a key. Create `${DATA_ROOT}/cobalt/keys.json` with a new UUID as the key:

    ```json
    { "<uuid>": { "name": "home", "limit": "unlimited" } }
    ```

    In PowerShell, `[guid]::NewGuid()` makes one. In each browser, open cobalt's settings → instances → "use an instance access key" and paste it once. To rotate it, replace the UUID and redeploy. The file is backed up with `DATA_ROOT`; keep it out of Git.
  - **Local processing.** By default the page may remux in the browser. If a download stalls at "starting remuxing", set settings → local processing → disabled, so the API does it.
  - **Updating.** Bump `cobalt-api` and the `cobalt-web` tag together, and set `COBALT_COMMIT` in `cobalt-web/Dockerfile` to the commit the new API reports at `http://cobalt-api.casa.home/` (`git.commit`). Recheck a download: the API builds its download links from `API_URL`'s origin only, so it must stay at the root of its own name.
  - YouTube sometimes blocks downloads from servers; logged-in content and YouTube session tokens are not set up.
  - The page's code is CC-BY-NC-SA-4.0 and its branding is copyrighted: personal, non-commercial, unmodified use only.

## Checklist

- [x] Deployed as a Git stack (2026-11-15); `drop.casa.home` answers (websocket upgrade 101) and `pdf.casa.home` redirects to Tinyauth; ports 3005/3006 are not reachable from the LAN.
- [ ] PairDrop: a phone and the PC see each other and a file goes through.
- [ ] Stirling-PDF: opens without its own login behind Tinyauth; merge two PDFs; OCR a scanned page in Spanish.
- [x] Neko on the PC (2026-11-16): video arrives over WebRTC (1080p at first, now 1280x720 to match Firefox's window); `browser.casa.home` redirects to Tinyauth.
- [ ] Neko on a phone: video, typing and clicking.
- [x] Portal cards and Uptime Kuma monitors added (2026-11-15, both green).
- [x] Spanish OCR: `tesseract --list-langs` in the container lists `spa` (PR #25).
- [x] Cobalt tested locally (2026-12-10, 11.7.1): the API refuses requests without a key, a YouTube download works with one, and the built page called the keyed API on another origin and offered the download.
- [x] Cobalt deployed (2026-12-10): key file created, both containers running, the API log says the keys loaded.
- [x] Cobalt in a normal browser (2026-12-10, desktop browser on Windows): page behind Tinyauth, key saved in its settings, a YouTube link downloads; the page fetched the video and audio tunnels separately, so in-browser remuxing ran.
- [x] Cobalt (2026-12-10): ports 3009/3010 closed on the LAN address; `cobalt.casa.home` redirects to Tinyauth; the API without a key answers `error.api.auth.key.missing`; CORS only for `cobalt.casa.home`; Kuma monitor up and on the `homelab` status page.
