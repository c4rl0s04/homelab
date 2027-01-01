# Tasks

## 1. Stack

- [x] 1.1 In `stacks/media/compose.yaml`, give `jellyfin` `runtime: ${JELLYFIN_RUNTIME:-runc}` and the two `NVIDIA_*` variables. Verified with `docker compose config`, with and without the variable.
- [x] 1.2 Give `qbittorrent` the `/downloads/incomplete` mount with `INCOMPLETE_ROOT` and its default. Verified with `docker compose config`, with and without the variable.
- [x] 1.3 Add both optional variables, commented out, to `stacks/media/.env.example`. Verified by review.

## 2. Documentation

- [x] 2.1 Update `stacks/media/README.md`: variables, paths, GPU, space to keep free on the SSD, qBittorrent and Bazarr settings, how to go back, and a dated checklist. Also document the Radarr to Jellyfin connection and the YIFY subtitle provider, set up on 2027-01-01. Verified by reading it against the Compose file.
- [x] 2.2 Update `docs/INSTALL.md` (GPU requirement, first-start settings), the section on moving hosts in the root `README.md`, and the state table in `AGENTS.md`. Verified by review.

## 3. Owner steps (outside Git)

- [ ] 3.1 Owner: when no download is active, create the folder for unfinished downloads on the SSD, set `INCOMPLETE_ROOT` and `JELLYFIN_RUNTIME=nvidia` in Dockhand, and sync `media`. Verified when every container of the stack is healthy and `docker exec jellyfin nvidia-smi -L` lists the GPU.
- [ ] 3.2 Owner: in Jellyfin → Dashboard → Playback → Transcoding, choose NVIDIA NVENC, enable decoding of H.264, HEVC (8 and 10 bit), VC1 and VP9, and turn tone mapping on for HDR films. Verified when a film with image subtitles plays and its log shows `h264_nvenc` above 1x.
- [ ] 3.3 Owner: in qBittorrent, turn on the folder for unfinished downloads (`/downloads/incomplete`) and count slow downloads in the limit. Verified when a new download appears on the SSD, ends in the library and leaves nothing behind.
- [ ] 3.4 Owner: in Bazarr, set the film sync threshold to 85. Verified when a subtitle with a higher score is saved without an audio sync in the log.
- [ ] 3.5 Owner: play a film with 4 downloads running. Verified when it plays for 10 minutes without stopping.

## 4. Final check

- [x] 4.1 Run `bash scripts/check.sh`; it passes.
