# Spec Delta

## Purpose

Lets people at home watch films smoothly while the homelab downloads new ones and prepares their subtitles on the same machine.

## ADDED Requirements

### Requirement: Video conversion on the GPU
Jellyfin SHALL convert video on the host's NVIDIA GPU when the host enables it.

#### Scenario: Film that needs conversion
- **WHEN** the GPU is enabled and a browser plays a film with image subtitles
- **THEN** Jellyfin converts it with the GPU encoder, faster than real time

### Requirement: Works without a GPU
The `media` stack SHALL deploy on a host without an NVIDIA GPU with no change to its Compose file.

#### Scenario: Variable not set
- **WHEN** the stack is deployed without the GPU variable
- **THEN** Jellyfin starts and converts video on the CPU

### Requirement: Unfinished downloads on a separate folder
qBittorrent SHALL write unfinished downloads to a folder whose host location is configurable, and move each one to the downloads folder when it completes.

#### Scenario: Download completes
- **WHEN** a film finishes downloading
- **THEN** it is moved under `MEDIA_ROOT/downloads`, Radarr imports it, and nothing of it remains in the unfinished folder

#### Scenario: Location not set
- **WHEN** the stack is deployed without that variable
- **THEN** unfinished downloads are kept in `MEDIA_ROOT/downloads/incomplete`

### Requirement: Bounded simultaneous downloads
qBittorrent SHALL run at most 4 downloads at a time, slow ones included.

#### Scenario: Slow downloads
- **WHEN** 4 downloads are active and some are slow
- **THEN** the next one stays queued

### Requirement: Subtitle sync only when doubtful
Bazarr SHALL compare a film's subtitle with its audio only when the subtitle's score is 85% or less.

#### Scenario: Good match
- **WHEN** Bazarr downloads a film subtitle with a score above 85%
- **THEN** it saves it without reading the film's audio

#### Scenario: Doubtful match
- **WHEN** Bazarr downloads a film subtitle with a score of 85% or less
- **THEN** it compares it with the audio and corrects its timing if needed
