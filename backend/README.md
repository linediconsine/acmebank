# Hanoi backend

Requires Ruby 3.4.13 and Bundler. From this directory:

```sh
bundle install
bin/rails db:prepare
HANOI_DISKS=3 bin/rails server
```

`HANOI_DISKS` selects the disk count for all new games; it defaults to 3
and must be an integer from 1 through 64. Restart the application to change
it. Existing saved games retain their original size. The application rejects
invalid settings at startup.

Run the test suite with `bin/rails test`.

To run the Playwright API tests, install the frontend dependencies with
`cd ../frontend && npm ci`, then run `npm run test:api`. The suite starts its
own Rails test server on port 3217 with three disks and uses the separate
`backend/storage/playwright.sqlite3` database. Test accounts remain in that
database between runs. No browser installation is needed for API tests.

See the [API reference](../docs/API.md) for all endpoints, authentication, and example requests.

## React mounting page

Browser login redirects to the authenticated `/games` HTML page. The React
starter mounts into `#game-root`. See the [frontend guide](../frontend/README.md)
for running Vite with Rails in development and building assets for production.
The game interface itself is not implemented yet.

The browser sends the HttpOnly JWT cookie with same-origin requests. Read
the Rails `csrf-token` meta tag and send it as `X-CSRF-Token` on
cookie-authenticated POST requests. Do not copy the JWT into JavaScript
storage. For example:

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
HTTPS and set `DATABASE_URL` to a PostgreSQL database on persistent storage.
The app enforces HTTPS in production by default; set `RAILS_FORCE_SSL=false`
only for a local HTTP environment. Set `RAILS_SERVE_STATIC_FILES=true` when
Rails must serve the built frontend without an upstream static-file server.
Configure trusted proxy handling if TLS terminates upstream.
Rack::Attack defaults to 120 API requests and 20 authentication requests per IP
per minute. Override these with `RACK_ATTACK_API_LIMIT` and
`RACK_ATTACK_AUTHENTICATION_LIMIT` only where the deployment requires it.

Tokens expire after 30 minutes. There is no token revocation or password
reset; a copied token remains valid until expiry. Rate limits use an
in-process cache and are not shared across workers or servers. Use a
shared rate-limiting store and a production-ready database before scaling.
