# Design

## Context

The Rails app keeps one mutable `Game` per user, stores the move count as decimal text, and serializes game mutations through `Game.with_user_lock`. New games currently reset to the canonical board and configured count. `HanoiSolver` computes the shortest distance and next move for arbitrary positions without enumerating solutions. Browser and API registration are separate; React renders the board using Rails-supplied English/Spanish messages. See the proposal and specs for scope.

The published board spec remains applicable. The completed but unarchived `rails-hanoi-backend` change contains conflicting canonical-start and fixed-count requirements. Coordinate their reconciliation before either change is archived; do not silently archive both into contradictory main specs.

## Goals / Non-Goals

**Goals:**
- Keep game state, score, level, and results durable and consistent across retries and devices.
- Reuse the solver and existing authentication, locking, translation, and responsive patterns.
- Limit leaderboard data exposure and response size.

**Non-Goals:**
- Changing the optimal-move solver.
- Public access without sign-in, historical analytics, global score resets, or choosing a disk count in requests.

## Decisions

### Persist round identity and completion

Extend the saved game with a round identity, initial optimal distance, and completion result/award state; extend the account with cumulative points. Keep the existing single-current-game model rather than introducing a complete game-history feature. Under the existing per-user lock, commit the final move, award, account total, and completion state in one transaction. Reject further moves on a completed round. Include the round identity on continuation so duplicate requests cannot skip levels or create multiple next games; stale retries return the already-created current round without awarding again. Maintain the completed result across refresh until continuation succeeds.

### Generate a legal, unfinished scramble

Generate exactly `n + 2` random legal moves from the original stack, with the player move count remaining zero. Generate an unfinished, noncanonical final board using bounded work and no full-state enumeration, including for one disk and 64 disks. Compute and persist its actual shortest distance once via `HanoiSolver`; do not score against `2^n - 1`, which only describes the canonical start. Inject or control randomness in tests and verify reachability, boundary counts, and start-state conditions. Reshuffling merely until success without a bound is rejected.

### Calculate points on the server

Use exact integer arithmetic: `max(10, min(110, (110 * initial_optimal) / player_moves))`, where division truncates positive integers. Never accept points or optimal distance from a client. Preserve large move counts and total scores as exact values across SQLite, PostgreSQL, JSON, and JavaScript; serialize potentially large values as decimal strings and sort nonnegative canonical decimal totals by length and then lexicographically if stored as text. The initial board is unfinished, so its optimal distance and a successful completion's move count are positive. Keep score and progression independent of leaderboard visibility.

### Charge solver help on the server

Requesting a solution marks the game; the next accepted move adds 5 to the move count and clears the mark. Enforcing this in the service means the API cannot be used to get free help. The cost: `GET /api/solve` now writes that one flag (the board is untouched, and the SameSite=Strict cookie prevents cross-site triggering). A separate solve-and-move POST endpoint was rejected to keep the existing API shape.

### Full-page results

Show results in a native modal `<dialog>` so focus and page inertness come from the browser; Esc is ignored because only Continue may leave. Entry uses CSS animations; departure uses a view transition, which can animate an element that is being removed and degrades to an instant change where unsupported.

### Integrate explicit continuation and restart

Return persisted result and round identity in authenticated game responses; document exact new or changed request/response shapes in the API reference during implementation. Show results after the accepted final-move animation and retain them until the player presses Continue; the user's later clarification supersedes automatic timed advancement. Continue creates the next level capped at 64; restarting an unfinished game starts a new scramble at the same level with no award. Make continuation and retries safe across tabs, and surface failures with retry controls instead of assuming success.

### Nicknames, consent, and leaderboard

Add a bounded, case-insensitively unique nickname, visibility preference, and cumulative score to accounts, enforced in both model validation and a database uniqueness constraint. Generate unique non-email nicknames for existing users. New and existing users are visible by default per the user's explicit choice; disclose this at registration and allow changes to nickname and visibility in authenticated CSRF-protected settings. Use deterministic ranking and bounded pagination in an authenticated read endpoint; return nickname, score, and rank only. Escape nicknames as text and omit opted-out users at query time. Personal results remain available to an opted-out player.

### Existing games and API compatibility

Backfill an unfinished legacy game's initial distance from its known canonical `A` stack using its saved disk count, retaining its current positions and moves. Mark previously completed games as legacy-completed without awarding a new score; permit continuing at the next level. Ensure old data cannot be mistaken for an unawarded new completion. The registration API now requires a nickname and accepts an optional visibility choice defaulting to visible; update its callers, examples, validation errors, and tests deliberately. Preserve auth, CSRF, and per-user isolation. Keep existing API errors explicit and document any additions.

## Risks / Trade-offs

- **Existing users appear on the leaderboard by default** → Use generated nicknames unrelated to email, clearly disclose visibility in settings, and allow immediate opt-out. No private information is exposed.
- **Retries or concurrent final moves double-credit or skip a level** → Use transactions, per-user locking, persisted result and round identity; exercise concurrent requests on SQLite and PostgreSQL.
- **Large values lose precision or sorting is wrong** → Use exact server arithmetic and decimal-string API values; test boundary and sorting cases including values beyond JavaScript's safe integer range.
- **Scrambles accidentally solve or recreate the original board** → Generate only legal walks with bounded work and explicitly validate both exclusions across disk-count boundaries.
- **A leaderboard outage hides an already-earned result** → Store and serve the player's result independently, show a localized error for the leaderboard, and provide retry without re-awarding points.
- **The in-flight earlier game spec contradicts this change** → Reconcile its canonical-start/fixed-count requirements with this proposal before archiving either change.

## Migration Plan

Add nullable fields first; backfill unique nicknames, visibility, zero totals, legacy game baselines, and legacy-completion markers without altering boards or credentials. Verify the backfill and uniqueness, then enforce constraints. Deploy compatible application changes with the migration, and update registration clients and API documentation together. Test against SQLite and PostgreSQL with in-progress and completed accounts. Before rollback, preserve a database backup; reverting the app will discard access to new scores and progression, so do not roll back migrations destructively without an explicit data-retention decision.
