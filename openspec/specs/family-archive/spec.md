# family-archive Specification

## Purpose

Keeps a private family tree (people, relationships, events, media, sources and places) that the owner and authorised relatives use on the home network.

## Requirements

### Requirement: Family tree on the home network
The homelab SHALL serve Gramps Web at `http://gramps.casa.home` to devices on the home network.

#### Scenario: Open the family tree
- **WHEN** a user with an account logs in at `http://gramps.casa.home`
- **THEN** they can browse the tree, its media, its sources and the map of places

### Requirement: Only authorised accounts see family data
Gramps Web SHALL require a login for all family data, and self-registration SHALL be disabled.

#### Scenario: Request without a login
- **WHEN** a client without a session asks for people or media
- **THEN** the request is refused and no family data is returned

#### Scenario: Attempt to register
- **WHEN** someone tries to register an account
- **THEN** the application refuses

### Requirement: GEDCOM import and export
Users with permission SHALL be able to import a GEDCOM file and export the tree as GEDCOM.

#### Scenario: Exchange a tree
- **WHEN** the owner imports a GEDCOM file with accented names and exports the tree as GEDCOM
- **THEN** the exported file holds the same people with their accents intact

### Requirement: No direct port access
Gramps Web SHALL listen on the host only on `127.0.0.1`, and its worker and Valkey SHALL publish no port.

#### Scenario: Direct port access from another device
- **WHEN** another device on the network connects to the Gramps Web port on the host
- **THEN** the connection is refused

### Requirement: Data under DATA_ROOT
The tree, accounts and media SHALL live under `DATA_ROOT`, so the existing backup includes them and another host needs no Compose changes.

#### Scenario: Restore
- **WHEN** `DATA_ROOT/gramps` is copied back and the stack is deployed
- **THEN** users can log in and find the same people and media
