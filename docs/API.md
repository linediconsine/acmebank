# Tower of Hanoi API

The local base URL is `http://localhost:3000`. See the [backend setup guide](../backend/README.md) to start the service. Paths are case-sensitive.

## Endpoints

| Method | Path | Purpose | Authentication |
| --- | --- | --- | --- |
| POST | `/api/register` | Create an account | Public |
| POST | `/api/login` | Exchange credentials for a JWT | Public |
| POST | `/api/newGame` | Deal a new board at your current level | JWT |
| POST | `/api/continue/:round` | Start the next level after a win | JWT |
| POST | `/api/move/:move` | Make one legal move | JWT |
| GET | `/api/now` | Retrieve your current board and result, creating a game if needed | JWT |
| GET | `/api/solve` | Get an optimal next move | JWT |
| GET | `/api/leaderboard` | Retrieve one page of the ranking | JWT |
| GET | `/api/health` | Report system health and app version | Public |
| GET | `/health` | Check application health | Public |
| GET | `/` or `/login` | Display the sign-in form | Public |
| POST | `/login` | Submit the sign-in form | Public, CSRF protected |
| POST | `/auth/google_oauth2` | Start Google OpenID Connect sign-in | Public, CSRF protected |
| GET | `/auth/google_oauth2/callback` | Complete Google OpenID Connect sign-in | Public, provider callback |
| GET | `/auth/failure` | Handle a cancelled or failed provider sign-in | Public |
| GET | `/register` | Display the registration form | Public |
| POST | `/register` | Submit the registration form | Public, CSRF protected |
| GET | `/games` | Display the authenticated React mounting page | Rails session |
| GET | `/leaderboard` | Display the leaderboard page | Rails session |
| GET | `/settings` | Display language and leaderboard profile settings | Rails session |
| PATCH | `/settings` | Save the language | Rails session, CSRF protected |
| PATCH | `/settings/profile` | Save the nickname and leaderboard visibility | Rails session, CSRF protected |
| GET | `/welcome` | Display sign-in confirmation | Rails session |

The `/api` endpoints return JSON. The health and browser endpoints return HTML or redirects.

## Authentication

Send the token returned by `/api/login` in the header:

```http
Authorization: Bearer <token>
```

Tokens expire after 1,800 seconds (30 minutes). A missing, malformed, expired or invalid token produces `401`:

```json
{"error":"Unauthorized"}
```

The browser sign-in form creates an encrypted Rails session cookie that is
HttpOnly and SameSite=Lax, and Secure in production. `Lax` permits a safe
top-level OAuth callback to carry the state cookie while cross-site POST
requests remain blocked. Browser game requests
use this session; cookie-authenticated POST requests require a Rails CSRF
token. If an Authorization header is supplied to a protected API endpoint, the
Bearer JWT takes precedence over the browser session.

When `GOOGLE_OAUTH_CLIENT_ID` and `GOOGLE_OAUTH_CLIENT_SECRET` are configured,
the login page also offers Google OpenID Connect. The provider callback
requires a verified Google email, links a durable Google subject to the local
user, and then creates the same Rails browser session. Google provider tokens
are not sent to JavaScript or persisted by the application.

There is no JWT refresh, individual revocation, or password-reset endpoint. A
copied API token remains valid until expiration. Browser sessions expire after
30 minutes and are reset on login and logout. Because the Rails cookie store is
stateless, a copied session cookie can also remain usable until its timestamp
expires. Keep credentials, tokens, and session cookies private, and use HTTPS
in production.

## POST `/api/register`

Create a new user.

**Request:** `Content-Type: application/json`

```json
{"email":"player@example.test","password":"example password 123","nickname":"Player One","leaderboard_visible":true}
```

- `email`, `password`, `nickname`: required strings.
- `leaderboard_visible`: optional boolean, default `true`. The nickname is public: signed-in players see it with your score unless this is `false`.

Email is stripped of surrounding whitespace, lowercased, validated, limited to 254 characters, and must be unique. Passwords must be at least 12 characters and no more than 72 bytes; they are stored as bcrypt hashes. Nicknames are trimmed, must be 3–20 characters (letters, digits, spaces, `-`, `_`), and are unique regardless of case.

**Success:** `201 Created`

```json
{"id":1,"email":"player@example.test","nickname":"Player One","leaderboard_visible":true}
```

**Errors:** `422` for missing, incorrectly typed, invalid, or duplicate values. Errors use either `{"error":"..."}` or `{"errors":["..."]}`; the response never contains the password.

```sh
curl -sS -X POST http://localhost:3000/api/register \
  -H 'Content-Type: application/json' \
  -d '{"email":"player@example.test","password":"example password 123","nickname":"Player One"}'
```

The credentials in these examples are for local testing only.

## POST `/api/login`

Authenticate an existing user.

**Request:** `Content-Type: application/json`

```json
{"email":"player@example.test","password":"example password 123"}
```

**Success:** `200 OK`

```json
{"token":"<JWT>","expires_in":1800}
```

**Error:** `401 Unauthorized` for missing, invalid, or incorrectly typed credentials:

```json
{"error":"Invalid email or password"}
```

```sh
TOKEN=$(curl -sS -X POST http://localhost:3000/api/login \
  -H 'Content-Type: application/json' \
  -d '{"email":"player@example.test","password":"example password 123"}' |
  ruby -rjson -e 'puts JSON.parse(STDIN.read).fetch("token")')
```

## Board response

The new-game, continue, move, and current-board endpoints return this shape:

```json
{
  "disk_count": 3,
  "rods": {"A": [2], "B": [3, 1], "C": []},
  "move_count": "0",
  "complete": false,
  "round": 1,
  "points_earned": null,
  "total_score": "0"
}
```

- `disk_count`: number of disks in the saved game.
- `rods`: arrays ordered **bottom to top**; disk `1` is the smallest.
- `move_count`: decimal string, preserving precision beyond JavaScript's safe integer range.
- `complete`: `true` when all disks are on rod C.
- `round`: identifies the current board; pass it to `/api/continue/:round`.
- `points_earned`: points for this board once complete, otherwise `null`. Also `null` for games finished before scoring existed.
- `total_score`: your cumulative points, as a decimal string.

Each user has one active game. An authenticated user can only access their own game.

### New boards

Every new board starts from all disks on A and applies `disk_count + 2` random legal moves, never ending on the full stack on A or C. Those moves are not counted. Your first game uses the server's `HANOI_DISKS` setting (default `3`, range `1`–`64`, read at startup); each win adds one disk, up to 64. Users cannot choose a disk count.

### Scoring

Completing a board awards `floor(110 × optimal / moves)`, kept between 10 and 110, where `optimal` is the shortest solution from the board's starting position. Points are added to `total_score` exactly once; further moves on a completed board are rejected.

A move made after calling `GET /api/solve` adds **5** to `move_count` instead of 1, so relying on the solver earns fewer points (about 22 for a board solved only that way).

## POST `/api/newGame`

Deal a new board at your current level, discarding an unfinished one without points (or create your first game). No query or JSON body parameters are accepted.

**Success:** `201 Created`, with the board response.

**Errors:** `409` with `{"error":"Continue to the next game first"}` if the current board is complete; `422` if parameters are supplied:

```json
{"error":"New games do not accept parameters"}
```

```sh
curl -sS -X POST http://localhost:3000/api/newGame \
  -H "Authorization: Bearer $TOKEN"
```

## POST `/api/continue/:round`

After completing round `:round`, start the next level. Safe to retry: a request for an earlier round returns the current board unchanged, so duplicate requests cannot skip levels.

**Success:** `200 OK`, with the board response.

**Errors:** `409` with `{"error":"Finish this game before continuing"}` if the round is unfinished or has not happened yet; `422` for a malformed round; `404` if no game exists.

```sh
curl -sS -X POST http://localhost:3000/api/continue/1 \
  -H "Authorization: Bearer $TOKEN"
```

## GET `/api/leaderboard`

Return one page of 10 visible players, highest `total_score` first; ties are ordered by account age. Only ranks, nicknames and scores are returned. `page` is optional (default `1`); pages past the end are empty.

**Success:** `200 OK`

```json
{"page":1,"total_pages":1,"entries":[{"rank":1,"nickname":"Player One","total_score":"220"}]}
```

**Errors:** `422` for an invalid `page`; `401` without authentication.

```sh
curl -sS "http://localhost:3000/api/leaderboard?page=1" \
  -H "Authorization: Bearer $TOKEN"
```

## POST `/api/move/:move`

Move a disk using the case-sensitive path format `<disk>-to-<rod>`, for example `1-to-B`. `disk` is a positive integer and `rod` is `A`, `B`, or `C`. The disk must be the top disk on its source rod; the destination must differ from the source and be empty or have a larger disk on top.

**Success:** `200 OK`, with the updated board and incremented `move_count`. The move that completes the board also sets `points_earned`.

**Errors:** `422` with `{"error":"Invalid move"}` for malformed or illegal moves, or any move on a completed board; `404` with `{"error":"Game not found"}` if no game exists. An invalid move does not change the game.

```sh
curl -sS -X POST http://localhost:3000/api/move/1-to-B \
  -H "Authorization: Bearer $TOKEN"
```

## GET `/api/now`

Retrieve the authenticated user's current saved board. If the user has no game, one is created first. An existing game, including a completed one, is never replaced, so a result stays available until you continue.

**Success:** `200 OK`, with the board response, whether the game already existed or was just created.

```sh
curl -sS http://localhost:3000/api/now \
  -H "Authorization: Bearer $TOKEN"
```

## GET `/api/solve`

Return one legal move on a shortest path from the current board to the goal of all disks on C. The board does not change and no full solution is generated, but the service remembers that help was given: your next move counts as 5 (asking again before moving adds nothing).

**Success:** `200 OK`, for example:

```json
{"complete":false,"next_move":{"disk":1,"from":"A","to":"C"}}
```

When complete, the response is:

```json
{"complete":true,"next_move":null}
```

**Error:** `404` with `{"error":"Game not found"}` if no game exists.

```sh
curl -sS http://localhost:3000/api/solve \
  -H "Authorization: Bearer $TOKEN"
```

## GET `/api/health`

Public health report, for people and uptime monitors. No token is needed and the response is not cacheable. Like the whole app, it is served under `/games`.

```sh
curl -i http://localhost:3000/games/api/health
```

```json
{"status":"ok","environment":"production","version":"1.0.0","uptime_seconds":1234,"checks":{"database":"ok"}}
```

| Field | Meaning |
| --- | --- |
| `status` | `ok`, or `error` when the database check fails |
| `environment` | `development` or `production` |
| `version` | The number in [`backend/config/version.rb`](../backend/config/version.rb) |
| `uptime_seconds` | Whole seconds since the application started |
| `checks.database` | `ok` or `error` |

- `200` means healthy and `503` means the database is unavailable.
- `429` means the caller exceeded the [`/api/` rate limit](#rate-limits-and-errors); it does not mean the app is unhealthy.
- In production, use the HTTPS address: HTTP requests are redirected.
- If the database host does not respond, the `503` takes about 10 seconds, so give monitors a longer timeout. A database that accepts connections but stops answering queries can hold the request longer.

## GET `/health`

Public Rails health check. It returns an HTML response with `200 OK` when the application is healthy.

```sh
curl -i http://localhost:3000/health
```

## Browser routes

- `GET /` and `GET /login` show the sign-in form; `POST /login` verifies credentials and redirects to `/games` on success. Invalid credentials return `422` with the form and an error.
- `GET /register` shows the account creation form; `POST /register` creates an account (email, password, `nickname`, and `leaderboard_visible` = `0` to opt out) and redirects to `/login` on success. Invalid or duplicate input returns `422` with the form and an error.
- `GET /leaderboard` shows the paginated leaderboard; `GET /settings` edits the language, and the nickname and leaderboard visibility via `PATCH /settings/profile`.
- `GET /games` serves an authenticated HTML page with the `#game-root` React mount point. It redirects to `/login` if the Rails session is missing or expired. See the [frontend guide](../frontend/README.md) to start Vite or build the production bundle.
- `GET /welcome` shows sign-in confirmation for a valid browser session, otherwise redirects to `/login`.
- Browser form submissions require the Rails CSRF token included in the form.

## Rate limits and errors

The service limits `/api/` requests to **120 per IP per minute** and `POST` requests to `/api/login`, `/api/register`, `/login`, and `/register` to **20 per IP per minute**. Login attempts are also limited to **5 per email per minute**, whichever IP they come from. A format suffix such as `/login.html` counts as the same path. All matching limits apply to a request. Exceeding any of them returns `429`, a `Retry-After: 60` header, and:

```json
{"error":"Too many requests"}
```

Limits use an in-memory store per process, so they are not shared across workers or servers. Rails may return its own error page for errors such as a CSRF failure or an unmatched route; clients should not assume every error response is JSON.
