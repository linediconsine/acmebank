# Acme Bank Hanoi

A Rails [backend](backend/README.md) with a React [frontend](frontend/README.md).
See the [initial 50,000-user capacity analysis](docs/CAPACITY_50000_USERS.md)
for scale assumptions, architecture requirements, and validation work.

## Run it locally

Pick **one** of these two ways.

### Option 1: Docker Compose (only Docker needed)

```sh
docker compose up --build
```

Then open **<http://0.0.0.0:3000/games>**
(or <http://localhost:3000/games>, for example on Windows).

### Option 2: `make dev` (for development)

```sh
make dev
```

Then open **<http://localhost:5173/games>**.

Needs Ruby and Node.js ([details](#local-development)).

Keep `/games` in the address: the app is not served at `/`.

## Scoring and leaderboard

Every board starts partly scrambled. Solving it in the fewest moves earns 110
points; extra moves earn less, never below 10. A move made with **Solve**
counts as 5. Each win adds one disk (up to 64) to the next game. Players
choose a public nickname when registering and can hide from the leaderboard,
at sign-up or later in **Settings**.

See [how the solver works and how it scales](docs/HANOI_SOLVER.md).

## Language

The app supports English and Latin American Spanish. Before you select a
language, it follows your browser's preferred supported language and defaults
to English if neither is supported. After signing in, open **Settings**, choose
**English** or **Español**, and select **Save** (or **Guardar**). Your choice
is saved to your account, takes precedence over your browser language, and
follows you to other devices.

## Health endpoint and version

A public JSON report of status, database, environment, version and uptime
([details](docs/API.md#get-apihealth)):

- Docker Compose: <http://localhost:3000/games/api/health>
- `make dev`: <http://localhost:5173/games/api/health>
- Production: `https://<your-domain>/games/api/health`

The app version is stored in one place,
[`backend/config/version.rb`](backend/config/version.rb):

```ruby
module Backend
  VERSION = "1.0.0"
end
```

To release a new version, edit that number and restart the app (with Docker,
rebuild it).

## Docker Compose

Docker Compose is the simplest way to run the complete project. It builds the
React frontend, serves it through Rails, prepares PostgreSQL, and persists
game data in the `acmebank-postgres` volume.

```sh
docker compose up --build
```

Open `http://localhost:3000/games`. Stop the app with Ctrl-C, or run
`docker compose down`. To also remove saved accounts and games, use
`docker compose down --volumes`.

Optional settings can be supplied when starting Compose:

```sh
PORT=8080 HANOI_DISKS=4 docker compose up --build
```

The Compose setup disables Rails HTTPS enforcement for local HTTP only and
generates local signing secrets in the persistent volume. Kamal fetches
`RAILS_MASTER_KEY`, `JWT_SECRET`, `SECRET_KEY_BASE`, and `POSTGRES_PASSWORD`
from the `acmebank-production` Bitwarden item; their values are never stored
in the repository. Install and unlock the Bitwarden CLI in the shell used for
deployment:

```sh
export BITWARDEN_ACCOUNT="your-account"
kamal accessory boot postgres
kamal deploy
```

The Bitwarden item must contain fields with those exact names. The local
`.kamal/secrets` loader contains only the fetch instructions and is ignored by
Git.

The database uses persistent storage on the private Kamal network; its port is
not exposed publicly. Terminate TLS upstream and keep
`RAILS_FORCE_SSL=true` in production.

## Local development

You need Ruby (see `backend/.ruby-version`) and Node.js 22.12+.

### Dev mode

```sh
make dev
```

Launches **both** the backend (Rails) and the frontend (Vite). Open
`http://localhost:5173/games` (not port 3000); edits in `frontend/src/` appear
instantly, without a build. Stop any running Rails or Vite server first, and
press Ctrl-C to stop both.

#### Test accounts (local development only)

`make dev` creates these accounts, all with the password `tester`:

| Email | Starting board |
| --- | --- |
| `test_initial@tester.com` | First level: 3 disks (or `HANOI_DISKS`) |
| `test_20@tester.com` | 20 disks |
| `test_60@tester.com` | 63 disks |

**Every `make dev` resets them**: a new board at that level, zero points,
default settings. To reset them while the app is running, use:

```sh
make reset_testing_user
```

Then reload the page. They are never created outside development, including
by Docker Compose. The 20- and 63-disk boards are for checking how large boards
look; finishing one would take about a million moves or more.

### Run all tests

```sh
make test
```

Installs anything missing, then runs the Rails tests, React tests, lint,
build and Playwright tests. It needs Ruby and Node.js as above, and can run
while `make dev` is running. The screenshot tests only have macOS baselines,
so they are skipped on other systems. On Linux, if Chromium fails to start,
run `cd frontend && npx playwright install-deps chromium` once.

### Healthcheck

```sh
bin/healthcheck            # or: make healthcheck
bin/healthcheck --docker   # also build the production image
```

Run this before merging, especially after a dependency update. It installs
from the lockfiles (failing if `Gemfile.lock` or `package-lock.json` is out of
date), does everything `make test` does, then loads all Ruby code and
precompiles assets with production settings. It stops at the first failure and
ends with `healthcheck PASSED` or `healthcheck FAILED`. It reinstalls
`frontend/node_modules`, so stop `make dev` first.

### Build mode

```sh
make build:vite
(cd backend && bin/rails server)
```

Writes the React bundle to `backend/public/frontend/`, served by Rails at
`http://localhost:3000/games`. Rebuild after each frontend change. For deployment
settings, see the [backend production notes](backend/README.md#production).
