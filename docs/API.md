# Tower of Hanoi API

The local base URL is `http://localhost:3000`. See the [backend setup guide](../backend/README.md) to start the service. Paths are case-sensitive.

## Endpoints

| Method | Path | Purpose | Authentication |
| --- | --- | --- | --- |
| POST | `/api/register` | Create an account | Public |
| POST | `/api/login` | Exchange credentials for a JWT | Public |
| POST | `/api/newGame` | Create or replace your game | JWT |
| POST | `/api/move/:move` | Make one legal move | JWT |
| GET | `/api/now` | Retrieve your current board, creating a game if needed | JWT |
| GET | `/api/solve` | Get an optimal next move | JWT |
| GET | `/health` | Check application health | Public |
| GET | `/` or `/login` | Display the sign-in form | Public |
| POST | `/login` | Submit the sign-in form | Public, CSRF protected |
| GET | `/register` | Display the registration form | Public |
| POST | `/register` | Submit the registration form | Public, CSRF protected |
| GET | `/games` | Display the authenticated React mounting page | JWT cookie |
| GET | `/welcome` | Display sign-in confirmation | JWT cookie |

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

The browser sign-in form sets an HttpOnly, SameSite=Strict JWT cookie, marked Secure in production. Game requests can use this cookie instead of an Authorization header; cookie-authenticated POST requests require a Rails CSRF token. If an Authorization header is supplied, it takes precedence over the cookie.

There is no token refresh, individual revocation, or password-reset endpoint. A copied token remains valid until expiration. Keep credentials and tokens private, and use HTTPS in production.

## POST `/api/register`

Create a new user.

**Request:** `Content-Type: application/json`

```json
{"email":"player@example.test","password":"example password 123"}
```

Both fields must be strings. Email is stripped of surrounding whitespace, lowercased, validated, limited to 254 characters, and must be unique. Passwords must be at least 12 characters and no more than 72 bytes; they are stored as bcrypt hashes.

**Success:** `201 Created`

```json
{"id":1,"email":"player@example.test"}
```

**Errors:** `422` for missing, incorrectly typed, invalid, or duplicate credentials. Errors use either `{"error":"..."}` or `{"errors":["..."]}`; the response never contains the password.

```sh
curl -sS -X POST http://localhost:3000/api/register \
  -H 'Content-Type: application/json' \
  -d '{"email":"player@example.test","password":"example password 123"}'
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

The new-game, move, and current-board endpoints return this shape:

```json
{
  "disk_count": 3,
  "rods": {"A": [3, 2, 1], "B": [], "C": []},
  "move_count": "0",
  "complete": false
}
```

- `disk_count`: number of disks in the saved game.
- `rods`: arrays ordered **bottom to top**; disk `1` is the smallest.
- `move_count`: decimal string, preserving precision beyond JavaScript's safe integer range.
- `complete`: `true` when all disks are on rod C.

Each user has one active game. An authenticated user can only access their own game.

## POST `/api/newGame`

Start a game or replace the authenticated user's existing game. No query or JSON body parameters are accepted.

The server reads `HANOI_DISKS` at startup: it defaults to `3` and must be an integer from `1` to `64`. Users cannot select a count in the request. Changing the setting affects new games only; existing games keep their original count.

**Success:** `201 Created`, with the board response. All disks start on A, B and C are empty, and `move_count` is `"0"`.

**Error:** `422` if parameters are supplied:

```json
{"error":"New games do not accept parameters"}
```

```sh
curl -sS -X POST http://localhost:3000/api/newGame \
  -H "Authorization: Bearer $TOKEN"
```

## POST `/api/move/:move`

Move a disk using the case-sensitive path format `<disk>-to-<rod>`, for example `1-to-B`. `disk` is a positive integer and `rod` is `A`, `B`, or `C`. The disk must be the top disk on its source rod; the destination must differ from the source and be empty or have a larger disk on top.

**Success:** `200 OK`, with the updated board and incremented `move_count`.

**Errors:** `422` with `{"error":"Invalid move"}` for malformed or illegal moves; `404` with `{"error":"Game not found"}` if no game exists. An invalid move does not change the game.

```sh
curl -sS -X POST http://localhost:3000/api/move/1-to-B \
  -H "Authorization: Bearer $TOKEN"
```

## GET `/api/now`

Retrieve the authenticated user's current saved board. If the user has no game, one is created first, using the configured `HANOI_DISKS` count. An existing game, including a completed one, is never replaced.

**Success:** `200 OK`, with the board response, whether the game already existed or was just created.

```sh
curl -sS http://localhost:3000/api/now \
  -H "Authorization: Bearer $TOKEN"
```

## GET `/api/solve`

Return one legal move on a shortest path from the current board to the goal of all disks on C. This does not modify the game and does not generate a full solution.

**Success:** `200 OK`. For a new three-disk game:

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

## GET `/health`

Public Rails health check. It returns an HTML response with `200 OK` when the application is healthy.

```sh
curl -i http://localhost:3000/health
```

## Browser routes

- `GET /` and `GET /login` show the sign-in form; `POST /login` verifies credentials and redirects to `/games` on success. Invalid credentials return `422` with the form and an error.
- `GET /register` shows the account creation form; `POST /register` creates an account and redirects to `/login` on success. Invalid or duplicate input returns `422` with the form and an error.
- `GET /games` serves an authenticated HTML page with the `#game-root` React mount point. It redirects to `/login` if the JWT cookie is missing or invalid. See the [frontend guide](../frontend/README.md) to start Vite or build the production bundle.
- `GET /welcome` shows sign-in confirmation for a valid browser JWT cookie, otherwise redirects to `/login`.
- Browser form submissions require the Rails CSRF token included in the form.

## Rate limits and errors

The service limits `/api/` requests to **120 per IP per minute** and `POST` requests to `/api/login`, `/api/register`, `/login`, and `/register` to **20 per IP per minute**. Both limits apply to API authentication requests. Exceeding either returns `429`, a `Retry-After: 60` header, and:

```json
{"error":"Too many requests"}
```

Limits use an in-memory store per process, so they are not shared across workers or servers. Rails may return its own error page for errors such as a CSRF failure or an unmatched route; clients should not assume every error response is JSON.
