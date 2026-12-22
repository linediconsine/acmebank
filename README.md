# Acme Bank Hanoi

A Rails [backend](backend/README.md) with a React [frontend](frontend/README.md).
You need Ruby (see `backend/.ruby-version`) and Node.js 22.12+.

## Dev mode

```sh
make dev
```

Launches **both** the backend (Rails) and the frontend (Vite). Open
`http://localhost:5173` (not port 3000); edits in `frontend/src/` appear
instantly, without a build. Stop any running Rails or Vite server first, and
press Ctrl-C to stop both.

## Build mode

```sh
(cd frontend && npm ci && npm run build)
(cd backend && bin/rails server)
```

Writes the React bundle to `backend/public/frontend/`, served by Rails at
`http://localhost:3000`. Rebuild after each frontend change. For deployment
settings, see the [backend production notes](backend/README.md#production).
