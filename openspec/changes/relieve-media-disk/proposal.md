# Proposal

## Why

Films stutter in Jellyfin while downloads run. Measured on 2027-01-01: the mechanical disk that holds `MEDIA_ROOT` and `DATA_ROOT` had 9 to 16 operations waiting all the time, and copying 30 MB of a film from it took 35 seconds. At the same time Jellyfin was converting a film on the CPU at 1.02x real time, with no margin. The host has an idle NVIDIA GPU and an SSD.

## What Changes

- Jellyfin can convert video on an NVIDIA GPU, turned on per host with one stack variable. Off by default.
- Unfinished downloads can live on another disk, set per host with one stack variable. By default they stay under `MEDIA_ROOT`.
- qBittorrent uses its folder for unfinished downloads. The README says it already does, but the setting is off.
- qBittorrent counts slow downloads in its limit of 4, so the space used on the faster disk has a practical bound.
- Bazarr compares a subtitle with the film's audio only when the match is doubtful (score of 85% or less). Today it reads the whole film for practically every subtitle.

Issue: [c4rl0s04/homelab#22](https://github.com/c4rl0s04/homelab/issues/22)

**Out of scope:** moving the library, the databases or Jellyfin's transcode cache to another disk; buying disks; GPU use by other stacks; Castilian subtitles and audio.

## Capabilities

### New Capabilities
- `film-library`: how films are downloaded, stored and played without one activity starving another.

### Modified Capabilities

None.

## Impact

- `stacks/media/compose.yaml`: `jellyfin` and `qbittorrent`; two optional variables in `.env.example`.
- State outside Git: Dockhand variables of `media`; settings in Jellyfin, qBittorrent and Bazarr.
- Docs: `stacks/media/README.md`, `docs/INSTALL.md`, root `README.md` (moving to a new host), the state table in `AGENTS.md`.
- Deploying recreates `jellyfin` and `qbittorrent`: playback stops and downloads pause for a moment.
