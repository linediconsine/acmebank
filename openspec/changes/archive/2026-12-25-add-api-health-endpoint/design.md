# Design

## Context

- `config.ru` mounts the whole app under `/games`, so a route written as
  `api/health` is served at `/games/api/health`.
- `/games/health` uses `rails/health#show`. Docker Compose uses it as the
  container health check.
- `Api::BaseController` requires a signed-in user.
- Rack::Attack already throttles every `/api/` path by IP address.
- Development and test use SQLite; production and Compose use PostgreSQL.
- The `Dockerfile` already copies all of `backend/` into the image.
- Puma runs a single process with threads.

## Goals / Non-Goals

**Goals:** One endpoint that behaves the same locally and in production, is
cheap enough to poll, and reveals little.

**Non-Goals:** Checking anything besides the database, collecting metrics or
history, alerting, or replacing the container health check.

## Decisions

**A separate controller outside `Api::BaseController`.** `Api::HealthController`
inherits `ActionController::API`, so it has no authentication, cookies, CSRF or
locale handling that could touch the database first. Skipping the sign-in
filter on the base controller would be easier to break later.

**Database check is `SELECT 1`** on a pooled connection. Any `StandardError`
becomes `error`; only the exception class is logged. Checking a table or
pending migrations would cost more and was not asked for.

**Response shape:**

```json
{
  "status": "ok",
  "environment": "production",
  "version": "1.0.0",
  "uptime_seconds": 1234,
  "checks": { "database": "ok" }
}
```

`checks` is an object so later checks can be added without breaking clients.

**The version is a constant, `Backend::VERSION`, in
`backend/config/version.rb`**, required by `config/application.rb`. It is the
only place the version is set, and it is the same however the app is run.

Alternatives: the frontend's `package.json` would tie the backend to a frontend
file that the runtime image does not contain. An environment variable or git
commit needs extra wiring in `bin/dev`, the `Dockerfile` and Compose.

**Uptime uses a monotonic clock** reading taken when Rails finishes booting, so
system clock changes do not affect it.

**Production gets `connect_timeout: 5`** in `database.yml`. Without it, a
silent database host can hold the request open. This applies to every
connection, not only health checks. Rails retries a failed connection once, so
the `503` can take about 10 seconds.

**The endpoint stays rate limited.** It is public and queries the database, so
exempting it would give anyone an unlimited way to load the database.

**`/games/health` stays as it is.** It answers "is the process alive". Pointing
the container check at the database would mark a working app unhealthy during a
database outage, which restarting it cannot fix.

## Risks / Trade-offs

- [The version is changed by hand, so two different builds can report the same
  number] → Document that each release updates the constant.
- [The version and uptime help someone spot an unpatched or restarting server]
  → The number is the app's own release number; expose nothing else.
- [Monitors behind one address share the 120-per-minute API limit] → Polling
  every 10 seconds uses 6 per minute.
- [A `429` can look like an outage] → Document that only `503` means unhealthy.
- [Production redirects HTTP to HTTPS] → Monitors must use the HTTPS address.
- [A database that accepts connections but stalls on queries is not covered by
  the connect timeout] → Monitors set their own request timeout.
- [If the database is down at container start, the app never boots] → The
  monitor sees a connection failure instead of `503`; this is unchanged.

## Migration Plan

Deploy as usual. There is no data migration. Rolling back removes the endpoint and the connection timeout.
