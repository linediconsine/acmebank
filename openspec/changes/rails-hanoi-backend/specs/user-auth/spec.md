# User Authentication

## Purpose

Allow users to create accounts and authenticate securely to access their own game.

## ADDED Requirements

### Requirement: Account registration
The service SHALL expose public JSON registration for an email address and password, enforce email uniqueness, validate credentials, and store passwords as salted, modern password hashes.

#### Scenario: Successful registration
- **WHEN** a client registers a valid new email address and password
- **THEN** the service creates an account without returning its password or password hash

#### Scenario: Duplicate or invalid registration
- **WHEN** a client submits an existing email address or invalid credentials
- **THEN** the service rejects the request without creating an account

### Requirement: JWT login
The service SHALL expose a public JSON login that validates credentials and returns a signed, expiring JWT to an authenticated user.

#### Scenario: Valid credentials
- **WHEN** a registered user submits valid login credentials
- **THEN** the service returns a JWT usable for authenticated API requests

#### Scenario: Invalid credentials
- **WHEN** a client submits invalid login credentials
- **THEN** the service rejects the request without issuing a token

### Requirement: Visual login
The service SHALL provide a browser-accessible login page that authenticates using the same account credentials and grants the browser authenticated access using a JWT.

#### Scenario: Browser login
- **WHEN** a user submits valid credentials through the login page
- **THEN** the browser receives an authenticated JWT-backed session without exposing the token to page scripts

#### Scenario: Browser login failure
- **WHEN** a user submits invalid credentials through the login page
- **THEN** the page reports the failure and does not authenticate the browser

### Requirement: API access control
The service SHALL require a valid, unexpired JWT for every API endpoint except registration, login, and health. It SHALL reject missing, expired, malformed, or invalid tokens and SHALL associate successful requests with the token's user.

#### Scenario: Protected API without valid token
- **WHEN** a client requests a protected API without a valid JWT
- **THEN** the service returns an unauthorized response without exposing game data

#### Scenario: Authenticated API request
- **WHEN** a client supplies a valid JWT to a protected API
- **THEN** the request acts only as the JWT's user

### Requirement: Public health check
The service SHALL make `/health` accessible without authentication.

#### Scenario: Health check without credentials
- **WHEN** a client requests `/health` without credentials
- **THEN** the service responds without requiring a JWT
