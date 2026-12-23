# Proposal

## Why

Acme Bank needs an authenticated Tower of Hanoi service that can retain a user's game and provide a useful next move even for large puzzles.

## What Changes

- Create a Rails JSON backend with public registration, JWT login, a visual login page, and a public health check.
- Require a valid JWT for all other API endpoints and keep each user's one active game private.
- Provide APIs to start or replace a game, move a disk, inspect the current board, and request an optimal next move from the current state.
- Configure the disk count at application startup, up to 64 disks, without allowing users to override it when starting a game.
- Avoid generating the entire solution, and add tests and local setup documentation.

## Capabilities

### New Capabilities

- `user-auth`: Account registration, JWT authentication, browser login, and API access control.
- `hanoi-game`: Per-user saved Hanoi game state, legal moves, and optimal next-move guidance.

### Modified Capabilities

None.

## Impact

- Introduces a Rails application, persistent storage, authentication dependencies, and automated tests in a repository without application code.
- Introduces public authentication and health endpoints and authenticated game APIs.
- The game UI beyond login, bank identity integration, deployment, and the broader assignment deliverables are outside this change.
