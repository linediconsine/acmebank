# React frontend

The React application mounts inside the authenticated Rails `/games` page.
It shows the current game from `GET /api/now`. Select a source column and then a
destination with a mouse, touch, or keyboard to move its top disk. The Start,
Spare, and Goal towers and labels are selectable. Select the source again to
cancel. The server validates each move.
Select Solve to play one optimal move; select it again for the next move.
Each use counts as 5 moves.

Winning opens a full-page results dialog with the points earned, your total,
and the leaderboard. Only Continue closes it, flying the card away to reveal
the next level (`GameResults.jsx` and `GameResults.css`; no animation with
reduced motion). The same ranking is on `/leaderboard`; `Leaderboard.jsx` is
shared by both.

## Docker Compose

With Docker and Docker Compose installed, run from the repository root:

```sh
docker compose up --build
```

Open `http://localhost:3000`. Compose builds the frontend and serves it
through Rails; rebuild to pick up frontend changes. Stop any local server
using port 3000 first. Press Ctrl-C or run `docker compose down` to stop.
See the [project Docker instructions](../README.md#docker-compose) for
configuration and data persistence.

## Development

Use Node.js 22.12+ (or a newer version supported by Vite) and the Ruby
version in `backend/.ruby-version`. From the repository root, run:

```sh
make dev
```

This installs missing dependencies, prepares the database, and starts Rails
and Vite together. Stop any Rails or Vite server that is already running
first. Press Ctrl-C to stop both.

Visit `http://localhost:5173`, register or sign in, and edit files in
`frontend/src/`: changes appear in the browser without a rebuild or reload.
Do not use port 3000 while developing; it cannot serve the Vite modules.

Vite proxies Rails pages and `/api` requests to
`http://127.0.0.1:3000`, keeping the browser on one origin. Set `PORT` to
run Rails on a different port. `bin/dev` also sets `VITE_DEV_SERVER=1`,
which makes Rails load React from Vite and allows the Vite WebSocket and
injected styles in the development content security policy. Arguments are
passed to Vite, for example `bin/dev --open`.

Cookie-authenticated POST requests must include the `X-CSRF-Token` value
from the Rails `csrf-token` meta tag. Browser login uses an encrypted Rails
session cookie; JWTs are used only by Bearer-token API clients. See the
[API reference](../docs/API.md).

## Production

Build before deploying:

```sh
cd frontend
npm ci
npm run build
```

The build writes `game.js`, `game.css`, and any supporting assets to
`backend/public/frontend/`. Deploy that directory with Rails or serve it at
`/frontend/` through the reverse proxy. Production Rails loads those files
from the same origin; the Vite development server and its CSP exceptions are
not used. See the [backend deployment notes](../backend/README.md).

Run `npm run lint` to check the frontend.

## Component tests

Run the black-box component behavior tests with:

```sh
npm test
```

These tests use Vitest, jsdom, and Testing Library. They interact through
accessible names, keyboard and pointer events, visible state, and mocked HTTP
responses rather than component internals.

## Playwright videos

Run `npm run build` first, then record browser tests with:

```sh
npm run test:video
```

Playwright saves a separate WebM video for each browser page in
`test-results/`. API-only tests do not create videos. A later Playwright run
clears that directory, so copy any recordings you want to keep. To record
only the language tests, use:

```sh
npm run test:video -- tests/language-settings.spec.js
```

To watch tests run in a browser while recording, use:

```sh
npm run test:video -- --headed
```

For Playwright's interactive test UI, use:

```sh
npm run test:video -- --ui
```

Videos may contain test inputs or other sensitive information; review them
before sharing.

### 10-disk demo

```sh
npm run demo:video
```

This records the app solving 10 disks directly (the largest disk moves once,
1,023 moves) and indirectly (it moves twice, 1,535 moves). It takes about two
and a half minutes and saves `videos/hanoi-10-disks.webm`. It uses port 3219
and its own database, and is not part of the test run.

## Visual snapshots

Run `npm run build` followed by `npx playwright test tests/snapshots.spec.js`
to compare the board against generic desktop, tablet, and smartphone screenshots
in portrait and landscape in `tests/Snapshots/`. Tablet and smartphone views
are emulated in Chromium. Snapshots are platform-specific; after reviewing intentional visual changes, regenerate them
on the target platform with `npx playwright test tests/snapshots.spec.js --update-snapshots`.
