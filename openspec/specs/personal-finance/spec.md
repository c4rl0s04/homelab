# personal-finance Specification

## Purpose

Lets the owner record, import and review personal transactions in a self-hosted finance manager on the home network, and lets other homelab services read that data through an API.

## Requirements

### Requirement: Finance manager on the home network
The homelab SHALL serve Firefly III at `http://firefly.casa.home` to devices on the home network.

#### Scenario: Open Firefly III
- **WHEN** a user signed in to Tinyauth opens `http://firefly.casa.home` on a home device
- **THEN** Firefly III opens already logged in as that user, without asking for a second password

#### Scenario: Not signed in
- **WHEN** a browser without a Tinyauth session opens `http://firefly.casa.home`
- **THEN** it is redirected to the Tinyauth login and Firefly III shows nothing

### Requirement: Login identity cannot be forged from outside
Firefly III SHALL take the user's identity only from the header Nginx Proxy Manager sets after the Tinyauth check, and npm SHALL overwrite that header on every request.

#### Scenario: Forged header through the proxy
- **WHEN** a client sends its own `Remote-Email` header to `http://firefly.casa.home` without a Tinyauth session
- **THEN** it is redirected to the Tinyauth login and is not logged in to Firefly III

### Requirement: CSV import
When the owner turns it on, the homelab SHALL serve the Firefly III Data Importer at `http://firefly-importer.casa.home`, behind Tinyauth, able to import a bank's CSV export into Firefly III without further login.

#### Scenario: Import a CSV export
- **WHEN** a signed-in user uploads a bank CSV file and its import configuration in the importer
- **THEN** the transactions appear in Firefly III, and importing the same file again does not create duplicates

#### Scenario: Importer off by default
- **WHEN** the `finance` stack is deployed without turning the importer on
- **THEN** only Firefly III runs, and `http://firefly-importer.casa.home` does not answer

### Requirement: API for other homelab services
Firefly III's REST API SHALL be readable by other containers on the `proxy` network at `http://firefly:8080/api/v1/`, authenticated with a personal access token.

#### Scenario: Read with a token
- **WHEN** a container on the `proxy` network calls `http://firefly:8080/api/v1/about` with a valid personal access token
- **THEN** the API answers with Firefly III's version information

#### Scenario: Read without a token
- **WHEN** a client calls an API endpoint without a token
- **THEN** the API refuses the request and returns no financial data

### Requirement: No direct port access
The Firefly III and importer containers SHALL listen on the host only on `127.0.0.1`.

#### Scenario: Direct port access from another device
- **WHEN** another device on the network connects to the Firefly III or importer ports on the host
- **THEN** the connection is refused

### Requirement: Data is backed up and portable
All Firefly III data (database and uploaded attachments) SHALL live under `DATA_ROOT`, so the existing nightly backup includes it and moving to another host needs no path changes.

#### Scenario: Restore on a new host
- **WHEN** `DATA_ROOT/firefly` is restored on a new host and the `finance` stack is deployed with the same stack variables
- **THEN** Firefly III starts with all accounts and transactions
