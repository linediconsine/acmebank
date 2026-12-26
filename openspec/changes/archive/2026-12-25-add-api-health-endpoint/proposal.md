# Proposal

## Why

The only health check today, `/games/health`, returns an HTML page that says
Rails booted. It stays green when the database is down and does not say which
version is running. Operators and monitors need a machine-readable answer, both
locally and in production.

## What Changes

- Add a public JSON endpoint at `/games/api/health` (`/api/health` under the
  app's `/games` prefix), with no sign-in.
- Report overall status, database connectivity, environment, app version and
  uptime.
- Return `200` when healthy and `503` when the database check fails.
- Declare the app version as one constant in the backend, starting at `1.0.0`.
- Bound how long a production database connection attempt may take, so an
  unreachable database produces a `503` instead of a hung request.
- Document the endpoint.

Out of scope: an HTML status page, Ruby or Rails versions, database type,
migration state, and any change to `/games/health` or the Docker Compose
container health check.

## Capabilities

### New Capabilities

- `system-health`: Public reporting of whether the running system can serve
  requests, and which version is running.

### Modified Capabilities

None.

## Impact

- Backend: a new route, API controller and version constant, and a production
  database connection timeout.
- Docs: `README.md`, `backend/API.md` and `docs/API.md`.
- No new dependencies, database migrations or breaking changes.
