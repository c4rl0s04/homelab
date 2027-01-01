# Design

## Context

The `media` stack owns this change. On the current host `DATA_ROOT` and `MEDIA_ROOT` share one mechanical disk, and the system disk is an SSD with 99 GB free (2027-01-01). Conversion and disk load are separate problems: the GPU removes the first, the other two changes reduce the second.

Measured with the pinned Jellyfin image in throwaway containers:

| Test | Result |
| --- | --- |
| A film with image subtitles on the CPU, as Jellyfin ran it, with the disk busy | 1.02x |
| Same film and subtitle on the GPU, 20-second clip read from the container's own disk | 3.03x |
| Synthetic 1080p on the GPU | 2.6x to 6.6x |

The clips are short, so start-up weighs on these figures, and the two film tests read from different disks. They show that the GPU works, not an exact gain.

State outside Git: two Dockhand variables, Jellyfin's playback settings, qBittorrent's download settings and Bazarr's subtitle settings.

## Goals / Non-Goals

**Goals:**
- Smooth playback while downloads run.
- The same Compose file works on a host with no NVIDIA GPU and with a single disk.

**Non-Goals:**
- Making the mechanical disk faster. Seeding, library scans and the final copy of each film still use it.

## Decisions

### GPU through the container runtime, chosen by a variable
`runtime: ${JELLYFIN_RUNTIME:-runc}`, with `NVIDIA_VISIBLE_DEVICES=all` and `NVIDIA_DRIVER_CAPABILITIES=compute,video,utility`. With `nvidia` the container sees the GPU; with the default `runc` those variables do nothing. Both were tested on this host.

Alternatives: a `deploy.resources` GPU reservation, as Beszel's agent uses (rejected: it cannot be turned off with a variable, and the stack would fail on a host without a GPU); a second Compose file (rejected: two files to keep in step).

### Unfinished downloads as a second mount
`${INCOMPLETE_ROOT:-${MEDIA_ROOT}/downloads/incomplete}:/downloads/incomplete` on `qbittorrent`, inside the existing `/downloads`. Container paths do not change, so Radarr's path mapping stays as it is. qBittorrent moves a finished film to `/downloads/movies`; Radarr's hard link into the library still works, because both folders remain on `MEDIA_ROOT`.

Alternatives: a Docker named volume (rejected: Docker Desktop's virtual disk grows and does not shrink on its own); all downloads on the SSD (rejected: seeding would fill it and hard links would stop working).

### Four downloads, slow ones included
qBittorrent does not count slow downloads today, so many can be open at once. Counting them bounds the space. Typical films take 3 to 16 GB, so four use about 12 to 64 GB. Downloads that are queued after starting also keep their partial files, so this is not a hard limit.

### Sync threshold of 85%
Of the 121 film subtitles in Bazarr's history, 16 scored 75% or less and one 83%; the rest scored 90% or more. At 85%, 17 of 121 would have been compared with the audio. The setting already exists and is now 100.

Alternative: turn syncing off (rejected: doubtful subtitles are the ones that need it).

## Risks / Trade-offs

- [The SSD is also the system disk and could fill up] → 4 downloads at most, Radarr has no size limit so very large films are checked by the owner, and the README says how much free space to keep and how to go back.
- [A well-scored subtitle can still be out of sync] → sync it by hand from Bazarr.
- [The GPU is shared with games while converting] → only when a film needs conversion; clearing the variable turns it off.
- [The `nvidia` runtime is missing on a new host and Jellyfin does not start] → the default is `runc`; the README names the NVIDIA Container Toolkit as the requirement.
- [Downloads in progress during the switch] → apply it when the queue is empty or paused, and check one download from start to import.

## Migration Plan

Merge, set the variables, sync `media`, then change the settings of the three apps. To go back: remove the variables, redeploy and restore the settings; move any unfinished file first.
