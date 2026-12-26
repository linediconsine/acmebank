# Hanoi backend

Requires Ruby 3.4.13 and Bundler. From this directory:

```sh
bundle install
bin/rails db:prepare
HANOI_DISKS=3 bin/rails server
```

`HANOI_DISKS` selects the number of disks for a player's first game; it
defaults to 3 and must be an integer from 1 through 64. Each win adds a disk,
up to 64. Restart the application to change it. Existing saved games retain
their size. The application rejects invalid settings at startup.

Run the test suite with `bin/rails test`.

To run the Playwright tests, install the frontend dependencies with
`cd ../frontend && npm ci`, then run `npm run test:api`. The suite starts two
Rails test servers with three disks: port 3217 with predictable (unscrambled)
boards (`HANOI_SCRAMBLE=false`, honoured only in the test environment), and
port 3218 with random boards. They use `backend/storage/playwright.sqlite3`
and `playwright-random.sqlite3`; accounts in the first remain between runs.
No browser installation is needed for API tests.

See the [API reference](../docs/API.md) for all endpoints, authentication, and example requests.
Google browser sign-in is optional and requires `GOOGLE_OAUTH_CLIENT_ID` and
`GOOGLE_OAUTH_CLIENT_SECRET`; see [the Google sign-in guide](../docs/GOOGLE_SIGN_IN.md).

## React mounting page

Browser login redirects to the authenticated `/games` HTML page. The React
starter mounts into `#game-root`. See the [frontend guide](../frontend/README.md)
for running Vite with Rails in development and building assets for production.
The game interface itself is not implemented yet.

The browser sends an encrypted Rails session cookie with same-origin requests.
The cookie uses `SameSite=Lax` so a safe top-level OAuth callback can complete.
Read the Rails `csrf-token` meta tag and send it as `X-CSRF-Token` on
session-authenticated POST requests. Browser identity is stored in the Rails
session, while JWTs remain available for programmatic API clients. For
example:

```js
const csrfToken = document.querySelector('meta[name="csrf-token"]').content;
const response = await fetch('/api/newGame', {
  method: 'POST',
  credentials: 'same-origin',
  headers: { 'X-CSRF-Token': csrfToken }
});
if (!response.ok) throw new Error(`Request failed: ${response.status}`);
const board = await response.json();
```

## Production

Set `JWT_SECRET` to a unique random secret of at least 32 bytes and set
Rails' `SECRET_KEY_BASE` securely. Neither belongs in source control. Serve
HTTPS and configure PostgreSQL on persistent storage with `DATABASE_URL`, or
with `POSTGRES_HOST`, `POSTGRES_DB`, `POSTGRES_USER`, and `POSTGRES_PASSWORD`.
The app enforces HTTPS in production by default; set `RAILS_FORCE_SSL=false`
only for a local HTTP environment. Set `RAILS_SERVE_STATIC_FILES=true` when
Rails must serve the built frontend without an upstream static-file server.
Configure trusted proxy handling if TLS terminates upstream.
Rack::Attack defaults to 120 API requests and 20 authentication requests per IP
per minute, and 5 login attempts per email per minute. Override these with
`RACK_ATTACK_API_LIMIT`, `RACK_ATTACK_AUTHENTICATION_LIMIT` and
`RACK_ATTACK_LOGIN_EMAIL_LIMIT` only where the deployment requires it.

Tokens expire after 30 minutes. There is no token revocation or password
reset; a copied token remains valid until expiry. Rate limits use an
in-process cache and are not shared across workers or servers. Use a
shared rate-limiting store and a production-ready database before scaling.
