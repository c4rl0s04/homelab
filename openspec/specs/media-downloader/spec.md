# media-downloader Specification

## Purpose

Lets people at home save media from a pasted link with a self-hosted page, without public download websites.

## Requirements

### Requirement: Download page on the home network
The homelab SHALL serve the cobalt download page at `http://cobalt.casa.home` to devices on the home network, using the homelab's own API at `http://cobalt-api.casa.home`.

#### Scenario: Open the page
- **WHEN** a signed-in user opens `http://cobalt.casa.home` on a home device
- **THEN** the cobalt page loads and its requests go to `cobalt-api.casa.home`, not a public instance

#### Scenario: Download from a supported link
- **WHEN** a user whose browser has the instance access key pastes a public link from a supported service and starts the download
- **THEN** the browser receives the media file

### Requirement: Page behind the shared login
The download page SHALL be reachable from the network only through Nginx Proxy Manager with the Tinyauth check, like the other tools.

#### Scenario: Not signed in
- **WHEN** a browser without a Tinyauth session opens `http://cobalt.casa.home`
- **THEN** it is redirected to the Tinyauth login

### Requirement: API requires a key
The API SHALL refuse requests without a valid API key, because the page calls it from another origin where the Tinyauth session does not apply.

#### Scenario: Request without a key
- **WHEN** a client sends a download request to `http://cobalt-api.casa.home` without an `Api-Key` authorization header
- **THEN** the API answers with the error `error.api.auth.key.missing` and downloads nothing

### Requirement: No direct port access
Both containers SHALL listen on the host only on `127.0.0.1`.

#### Scenario: Direct port access
- **WHEN** another device on the network connects to the API or web container ports on the host
- **THEN** the connection is refused

### Requirement: Monitored like other services
The homelab SHALL report the download service's availability in Uptime Kuma and show it on the portal.

#### Scenario: Service down
- **WHEN** the cobalt API container stops
- **THEN** its Uptime Kuma monitor reports it down within a few minutes
