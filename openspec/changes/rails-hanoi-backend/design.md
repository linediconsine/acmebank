# Design

## Context

The repository currently has discovery material and the assignment brief, but no application or existing specs. The brief calls for at least 50-disk support and authentication; the configured limit is now 64. The requested scope is the backend and a login page, not a complete game UI.

## Goals / Non-Goals

**Goals:**
- Keep each user's single saved game consistent under concurrent requests.
- Derive an optimal next move from arbitrary legal positions without enumerating solutions.
- Use JWTs for both programmatic access and the browser login.

**Non-Goals:**
- Game visualization, multiplayer, history, bank SSO, and public deployment.

## Decisions

### Rails application and persistence

Create a conventional Rails application with JSON controllers and a server-rendered login page. Use SQLite for local development and tests, with a unique user-to-game relationship, password digest, persisted disk positions and move count. Store and return the move count as a decimal string to preserve precision beyond signed 64-bit and JavaScript's safe integer range; use arbitrary-precision arithmetic when incrementing it. Use transactional locking or equivalent concurrency control for new-game replacement and moves; include a database uniqueness constraint. A separate frontend and in-memory state were rejected because they add deployment complexity or lose progress.

### Disk configuration

Read `HANOI_DISKS` once at startup, defaulting to 3, and fail startup on any value outside integer 1 through 64. New games use this configured count and reject user-supplied counts. Persist each game's count so changing the setting does not affect an existing game. This central setting replaces per-request selection.

### Authentication

Use an established JWT library with an explicitly configured algorithm and a secret supplied outside source control, plus bcrypt-backed password storage. JSON registration and login are public. API clients present a short-lived JWT in the Authorization bearer header. Browser login submits a CSRF-protected form and places an equivalent JWT in an HttpOnly, SameSite cookie, Secure in production; cookie-authenticated mutations require CSRF protection. Validate signature, algorithm, expiry and user on every protected request. Avoid storing tokens in JavaScript-accessible storage. Do not silently downgrade authentication. Document token expiration and the limits of revocation, and configure production HTTPS and secure headers. Sessions without JWTs and credentials embedded in source were rejected.

### Game API

Use `POST /api/newGame`, `POST /api/move/:disk-to-:rod`, `GET /api/now`, and `GET /api/solve`. Return structured JSON and explicit errors; all game operations derive user identity from the JWT, never a caller-provided user ID. Board arrays run bottom to top. Mutations use POST to prevent accidental changes by safe requests, except that `GET /api/now` creates a game when the user has none; it never changes an existing game. One active game matches the requested implicit game selection.

### Optimal guidance

Model each disk's rod and compute shortest distance and the first move to a uniform target using a memoized recurrence over disk prefixes and target rods. When the largest remaining disk is not at the target, compare valid strategies that move it once or twice, rather than assuming a path from the initial configuration; recursively evaluate the smaller disks and choose a minimum. Return only the first move, using arbitrary-precision integer arithmetic, with at most a bounded number of states per disk and no solution expansion. Check the recurrence and its first move exhaustively against breadth-first-search shortest distances for small boards, and test 50 and 64 disks separately. Generating every move is infeasible.

## Risks / Trade-offs

- [JWTs remain valid until expiry unless revocation is added] → Use short expiry and document the limitation; never claim logout revokes a copied token.
- [Public endpoints invite abuse] → Apply request throttling, input bounds, generic login errors, and document operational limits.
- [Browser cookies can introduce CSRF] → Apply Rails CSRF protection to cookie-authenticated state-changing requests, including login, and use SameSite cookies.
- [SQLite concurrency differs by environment] → Use transactions and constraints, exercise concurrent behavior where practical, and document deployment limitations.
- [Incorrect arbitrary-state shortest-path algorithm] → Compare every small legal state with an independent breadth-first search, including nonstandard positions and ties.

## Migration Plan

Generate the application and database migrations, configure a deployment-specific JWT secret, and migrate the database before serving requests. Roll back by stopping the new service and reverting its application deployment; back up any data before removing its tables.
