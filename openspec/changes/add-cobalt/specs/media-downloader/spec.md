# Spec Delta

## Purpose

Lets people at home save media from a pasted link with a self-hosted page, without public download websites.

## ADDED Requirements

### Requirement: Download page on the home network
The homelab SHALL serve the cobalt download page at `http://cobalt.casa.home` to devices on the home network.

#### Scenario: Open the page
- **WHEN** a signed-in user opens `http://cobalt.casa.home` on a home device
- **THEN** the cobalt page loads and its requests go to the homelab's own API, not a public instance

#### Scenario: Download from a supported link
- **WHEN** the user pastes a public link from a supported service and starts the download
- **THEN** the browser receives the media file

### Requirement: Behind the shared login
The download page and its API SHALL be reachable from the network only through Nginx Proxy Manager with the Tinyauth check, like the other tools.

#### Scenario: Not signed in
- **WHEN** a browser without a Tinyauth session opens `http://cobalt.casa.home`
- **THEN** it is redirected to the Tinyauth login

#### Scenario: Direct port access
- **WHEN** another device on the network connects to the API or web container ports on the host
- **THEN** the connection is refused, because both ports listen only on `127.0.0.1`

### Requirement: Monitored like other services
The homelab SHALL report the download service's availability in Uptime Kuma and show it on the portal.

#### Scenario: Service down
- **WHEN** the cobalt API container stops
- **THEN** its Uptime Kuma monitor reports it down within a few minutes
