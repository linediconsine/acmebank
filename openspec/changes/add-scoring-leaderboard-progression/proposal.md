# Proposal

## Why

Games currently start in the same arrangement and do not reward completion or carry progress between games. Randomized starting boards, persistent scores, and a leaderboard give players a reason to return and compare progress.

## What Changes

- Start games from an unfinished legal arrangement produced by `disk_count + 2` random legal moves; the player's move counter starts at zero.
- Award 10–110 points based on moves compared with the shortest solution from that randomized starting position, and add points to the user's persistent total exactly once.
- Show earned points, cumulative points, and the public leaderboard after completion. The next game begins when the player continues, with one additional disk up to 64.
- Collect a unique nickname at registration, clearly disclose that it will appear publicly, and allow players to opt out and later change their visibility. Give existing accounts unique generated nicknames and make them visible by default as requested.
- **BREAKING**: New-game starting positions, progression, registration inputs, and related API responses and contracts change. The configured disk count becomes the starting level rather than the count for every new game.
- Preserve the existing game solver, responsive controls, and English/Spanish customer experience.

## Capabilities

### New Capabilities

- `hanoi-progression`: Randomized games, completion scoring, persistent progress, and results.
- `public-leaderboard`: Nicknames, visibility controls, and ranked public scores.

### Modified Capabilities

None in the currently published main specifications.

## Impact

- Rails game and user models, database migrations, registration/settings flows, game APIs, and solver integration.
- React game/results views, bilingual translations, mobile accessibility, API documentation, and Rails/React/Playwright tests.
- The completed but unarchived `rails-hanoi-backend` change specifies canonical starting boards and fixed configured disk counts. This proposal supersedes those behaviors; reconcile the two changes before archiving either one to avoid restoring obsolete requirements.
