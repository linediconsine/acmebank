# system-health Specification

## Purpose

Lets anyone, including uptime monitors, check whether a running local or
production system can serve requests and which version it is running.

## Requirements

### Requirement: Public health endpoint
The system SHALL answer `GET /games/api/health` with a JSON document, without
requiring sign-in, in every environment. The response MUST NOT be cacheable.

#### Scenario: Anonymous request
- **WHEN** a client with no token or cookie requests `/games/api/health`
- **THEN** it receives a JSON health report
- **AND** the response has `Cache-Control: no-store`

#### Scenario: Invalid credentials are ignored
- **WHEN** a client sends an expired or malformed token
- **THEN** it receives the same report as an anonymous client

### Requirement: Health status reflects the database
The report SHALL contain `status` and `checks.database`, each `ok` or `error`.
The response code SHALL be `200` when the database answers and `503` when it
does not.

#### Scenario: Healthy system
- **WHEN** the database answers a query
- **THEN** the response code is `200`
- **AND** `status` and `checks.database` are `ok`

#### Scenario: Database unavailable
- **WHEN** the running application cannot query its database
- **THEN** the response code is `503`
- **AND** `status` and `checks.database` are `error`

#### Scenario: Database host does not respond
- **WHEN** a production database connection attempt gets no reply
- **THEN** the attempt is abandoned and the response code is `503`

### Requirement: Runtime information
Every report, healthy or not, SHALL contain `environment` (the name of the
running environment), `version` (the release number declared in the backend
source) and `uptime_seconds` (whole seconds since the application process
started).

#### Scenario: Declared version
- **WHEN** the backend source declares version `1.0.0`
- **THEN** `version` is `1.0.0`, both locally and in production

#### Scenario: Environment and uptime
- **WHEN** a client requests the report from a production system
- **THEN** `environment` is `production`
- **AND** `uptime_seconds` is a non-negative integer

### Requirement: No sensitive details
The report MUST contain only the fields defined in this specification. It MUST
NOT expose error messages, connection details, secrets, user data, or the
versions of the software it runs on.

#### Scenario: Failure details stay private
- **WHEN** the database check fails with an error naming a host or user
- **THEN** none of that text appears in the response

### Requirement: Rate limiting
Health requests SHALL count toward the same per-address limit as other API
requests.

#### Scenario: Too many requests
- **WHEN** an address exceeds the API request limit within a minute
- **THEN** further health requests receive `429`
