# Endpoints

For the complete API reference, see [docs/API.md](../docs/API.md).

The examples assume the server is running at `http://localhost:3000`.
JSON API requests use `Content-Type: application/json`. Register and login
are public, as is `/api/health`; all other `/api` endpoints require a valid JWT.
`/health` and the browser login page are public.

| Method | Path | Meaning | Authentication |
|---|---|---|---|
| POST | `/api/register` | Create an account with an email, password and public nickname. | Public |
| POST | `/api/login` | Exchange credentials for a 30-minute JWT. | Public |
| POST | `/api/newGame` | Deal a new board at your current level (not after winning it). | JWT |
| POST | `/api/continue/:round` | After winning round `:round`, start the next level. | JWT |
| POST | `/api/move/:disk-to-:rod` | Move a topmost disk to rod A, B, or C. | JWT |
| GET | `/api/now` | Return your saved board and result, creating a game if you have none. | JWT |
| GET | `/api/solve` | Suggest one optimal next move; your next move then counts as 5. | JWT |
| GET | `/api/leaderboard` | Return one page of the ranking. | JWT |
| GET | `/api/health` | [Report status, database, environment, version and uptime](../docs/API.md#get-apihealth). | Public |
| GET | `/health` | Check whether the application booted successfully. | Public |
| GET | `/` or `/login` | Display the browser sign-in form. | Public |
| POST | `/login` | Sign in through the browser form. | Public; CSRF token required |
| GET | `/register` | Display the browser account creation form. | Public |
| POST | `/register` | Create an account through the browser form. | Public; CSRF token required |
| GET | `/games` | Show the authenticated React mounting page. | Rails session |
| GET | `/leaderboard` | Show the leaderboard page. | Rails session |
| GET | `/welcome` | Show browser sign-in confirmation. | Rails session |

## Register and sign in

Email addresses are normalized to lowercase and must be unique. Passwords
must contain at least 12 characters and are stored as bcrypt hashes.
Nicknames are public on the leaderboard unless you opt out. These are
example credentials for a local development instance only:

```sh
curl -sS -X POST http://localhost:3000/api/register \
  -H 'Content-Type: application/json' \
  -d '{"email":"player@example.test","password":"example password 123","nickname":"Player One"}'

TOKEN=$(curl -sS -X POST http://localhost:3000/api/login \
  -H 'Content-Type: application/json' \
  -d '{"email":"player@example.test","password":"example password 123"}' |
  ruby -rjson -e 'puts JSON.parse(STDIN.read).fetch("token")')
```

The API login response contains `token` and `expires_in` (seconds). Send
the token as `Authorization: Bearer <token>` on every game request. Keep
tokens private; do not put real passwords or tokens into source control.
Browser login creates an encrypted Rails session cookie that is HttpOnly and
SameSite=Strict, and Secure in production. Session-authenticated POST requests
require a Rails CSRF token; bearer-authenticated requests do not use the
session for authorization. Browser sessions and JWT tokens expire after 30
minutes and cannot currently be individually revoked.

## Play

```sh
curl -sS -X POST http://localhost:3000/api/newGame \
  -H "Authorization: Bearer $TOKEN"
curl -sS http://localhost:3000/api/now \
  -H "Authorization: Bearer $TOKEN"
curl -sS http://localhost:3000/api/solve \
  -H "Authorization: Bearer $TOKEN"
curl -sS -X POST http://localhost:3000/api/move/1-to-B \
  -H "Authorization: Bearer $TOKEN"
```

New games take no parameters. Your first game has `HANOI_DISKS` disks
(default 3, range 1–64), and each win adds one disk, up to 64. Every board
starts with `disks + 2` random moves already made. `/api/newGame` replaces an
unfinished board at the same level.

Board responses use bottom-to-top arrays, for example:

```json
{"disk_count":3,"rods":{"A":[3,2],"B":[1],"C":[]},"move_count":"1","complete":false,"round":1,"points_earned":null,"total_score":"0"}
```

Winning a board sets `points_earned` (10–110) and adds it to `total_score`.
Call `/api/continue/:round` with the board's `round` to start the next level.

`move_count` and `total_score` are decimal strings so large values retain
precision. A solve response has `complete` and `next_move`; the latter is an
object such as `{"disk":1,"from":"A","to":"C"}`, or `null` when complete. The
target is always rod C. No full solution is generated.

Invalid input or an illegal move returns 422, invalid or missing JWTs return
401, a missing game returns 404, and a request that does not fit the current
round returns 409. The service rate-limits API traffic to 120 requests per IP
per minute and registration/login to 20 per IP per minute, and login to 5
attempts per email per minute, returning 429 when
exceeded. The in-memory limiter is per process, not a distributed production
limit.
