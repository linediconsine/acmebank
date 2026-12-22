# Endpoints

For the complete API reference, see [docs/API.md](../docs/API.md).

The examples assume the server is running at `http://localhost:3000`.
JSON API requests use `Content-Type: application/json`. Register and login
are public; all other `/api` endpoints require a valid JWT. `/health` and
the browser login page are public.

| Method | Path | Meaning | Authentication |
|---|---|---|---|
| POST | `/api/register` | Create an account with an email and password. | Public |
| POST | `/api/login` | Exchange credentials for a 30-minute JWT. | Public |
| POST | `/api/newGame` | Start or replace your game using `HANOI_DISKS`. | JWT |
| POST | `/api/move/:disk-to-:rod` | Move a topmost disk to rod A, B, or C. | JWT |
| GET | `/api/now` | Return your saved board and move count, creating a game if you have none. | JWT |
| GET | `/api/solve` | Suggest one optimal next move; does not alter the game. | JWT |
| GET | `/health` | Check whether the application booted successfully. | Public |
| GET | `/` or `/login` | Display the browser sign-in form. | Public |
| POST | `/login` | Sign in through the browser form. | Public; CSRF token required |
| GET | `/register` | Display the browser account creation form. | Public |
| POST | `/register` | Create an account through the browser form. | Public; CSRF token required |
| GET | `/games` | Show the authenticated React mounting page. | JWT cookie |
| GET | `/welcome` | Show browser sign-in confirmation. | JWT cookie |

## Register and sign in

Email addresses are normalized to lowercase and must be unique. Passwords
must contain at least 12 characters and are stored as bcrypt hashes. These
are example credentials for a local development instance only:

```sh
curl -sS -X POST http://localhost:3000/api/register \
  -H 'Content-Type: application/json' \
  -d '{"email":"player@example.test","password":"example password 123"}'

TOKEN=$(curl -sS -X POST http://localhost:3000/api/login \
  -H 'Content-Type: application/json' \
  -d '{"email":"player@example.test","password":"example password 123"}' |
  ruby -rjson -e 'puts JSON.parse(STDIN.read).fetch("token")')
```

The API login response contains `token` and `expires_in` (seconds). Send
the token as `Authorization: Bearer <token>` on every game request. Keep
tokens private; do not put real passwords or tokens into source control.
Browser login sets an HttpOnly, SameSite=Strict JWT cookie, marked Secure
in production. Cookie-authenticated POST requests require a Rails CSRF
token; bearer-authenticated requests do not use cookies for authorization.
Tokens expire after 30 minutes and cannot currently be individually revoked.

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

New games take no parameters: disk count is configured by `HANOI_DISKS`
when the server starts, defaults to 3, and must be 1–64. Changing it does
not modify saved games. Starting a new game replaces your previous game.

Board responses use bottom-to-top arrays, for example:

```json
{"disk_count":3,"rods":{"A":[3,2],"B":[1],"C":[]},"move_count":"1","complete":false}
```

`move_count` is a decimal string so large values retain precision. A solve
response has `complete` and `next_move`; the latter is an object such as
`{"disk":1,"from":"A","to":"C"}`, or `null` when complete. The target is
always rod C. No full solution is generated.

Invalid input or an illegal move returns 422, invalid or missing JWTs return
401, and a missing game returns 404 from the move and solve endpoints
(`/api/now` creates one instead). The service rate-limits API traffic
to 120 requests per IP per minute and registration/login to 20 per IP per
minute, returning 429 when exceeded. The in-memory limiter is per process,
not a distributed production limit.
