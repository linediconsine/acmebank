# Acme Bank Hanoi

A Rails [backend](backend/README.md) with a React [frontend](frontend/README.md).
See the [initial 50,000-user capacity analysis](docs/CAPACITY_50000_USERS.md)
for scale assumptions, architecture requirements, and validation work.

## Scoring and leaderboard

Every board starts partly scrambled. Solving it in the fewest moves earns 110
points; extra moves earn less, never below 10. Each win adds one disk (up to
64) to the next game. Players choose a public nickname when registering and
can hide from the leaderboard, at sign-up or later in **Settings**.

## Language

The app supports English and Latin American Spanish. Before you select a
language, it follows your browser's preferred supported language and defaults
to English if neither is supported. After signing in, open **Settings**, choose
**English** or **Español**, and select **Save** (or **Guardar**). Your choice
is saved to your account, takes precedence over your browser language, and
follows you to other devices.

## Docker Compose

Docker Compose is the simplest way to run the complete project. It builds the
React frontend, serves it through Rails, prepares PostgreSQL, and persists
game data in the `acmebank-postgres` volume.

```sh
docker compose up --build
```

Open `http://localhost:3000`. Stop the app with Ctrl-C, or run
`docker compose down`. To also remove saved accounts and games, use
`docker compose down --volumes`.

Optional settings can be supplied when starting Compose:

```sh
PORT=8080 HANOI_DISKS=4 docker compose up --build
```

The Compose setup disables Rails HTTPS enforcement for local HTTP only and
generates local signing secrets in the persistent volume. For deployment, set
`JWT_SECRET`, `SECRET_KEY_BASE`, `POSTGRES_PASSWORD`, and
`RAILS_FORCE_SSL=true` explicitly, then terminate TLS upstream.

## Local development

You need Ruby (see `backend/.ruby-version`) and Node.js 22.12+.

### Dev mode

```sh
make dev
```

Launches **both** the backend (Rails) and the frontend (Vite). Open
`http://localhost:5173` (not port 3000); edits in `frontend/src/` appear
instantly, without a build. Stop any running Rails or Vite server first, and
press Ctrl-C to stop both.

### Build mode

```sh
make build:vite
(cd backend && bin/rails server)
```

Writes the React bundle to `backend/public/frontend/`, served by Rails at
`http://localhost:3000`. Rebuild after each frontend change. For deployment
settings, see the [backend production notes](backend/README.md#production).
