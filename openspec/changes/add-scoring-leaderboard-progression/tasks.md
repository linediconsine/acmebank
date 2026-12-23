# Tasks

## 1. Data and Migration

- [x] 1.1 Add persistent nickname, visibility, cumulative score, round identity, initial optimal distance, and completion result fields; backfill unique non-email nicknames and legacy game state without modifying boards or credentials, then enforce constraints. Verify migration and rollback considerations against SQLite and PostgreSQL with existing in-progress and completed accounts.
- [x] 1.2 Add nickname normalization, bounds, case-insensitive uniqueness, and visibility validation; verify invalid values, duplicate races, and generated nickname collisions in model/database tests.

## 2. Games and Scoring

- [x] 2.1 Generate legal, unfinished, noncanonical starting boards using exactly `disk_count + 2` random legal moves and record the solver's initial shortest distance; verify legal walks, zero counted moves, controlled randomness, bounded work, and 1-, 3-, and 64-disk cases.
- [x] 2.2 Calculate and persist completion points and cumulative totals atomically with the final move using exact integer arithmetic; verify optimal, longer, minimum, large-number, repeated request, concurrent completion, rollback, and legacy-game cases.
- [x] 2.3 Implement retry-safe round continuation and same-level restart with a 64-disk cap; verify completed results survive reload, stale or concurrent continuation cannot skip levels, and unfinished restart never awards points.
- [x] 2.4 Update authenticated game API contracts, callers, and the API reference for randomized boards, scoring, round identity, continuation, and changed startup-count semantics; verify input rejection, user isolation, CSRF, solver behavior, and documented response shapes.

## 3. Nicknames and Leaderboard

- [x] 3.1 Update browser and API registration to require a nickname and accept visibility with a visible-by-default choice and explicit disclosure; document API changes and test validation, unique nickname collisions, opt-out, translations, and existing authentication behavior.
- [x] 3.2 Extend authenticated settings to change nickname and leaderboard visibility; test ownership, CSRF, opt-out and opt-in, retained points, save failures, and English/Spanish feedback.
- [x] 3.3 Add authenticated, bounded, paginated leaderboard access returning only visible nicknames, scores, and ranks; document its contract and test exact large-score ordering, deterministic ties, pagination, opted-out exclusion, and unauthorized access.

## 4. Player Experience

- [x] 4.1 Show persistent completion results, personal and cumulative points, leaderboard, and an accessible Continue action; test animation and reduced-motion behavior, reload, failed leaderboard requests, retries, and no duplicate awards.
- [x] 4.2 Add accessible leaderboard navigation and localized nickname/privacy controls, translating every new visible and assistive string into English and Spanish; verify safe nickname rendering, matching translation keys, keyboard use, touch targets, and 320px layouts.
- [x] 4.3 Update game restart and progression UI for randomized rounds and the 64-disk limit; verify existing solver, move, restart, and navigation behavior with component and browser tests.

## 5. Integrated Verification

- [x] 5.1 Exercise registration, opt-out, randomized play, completion scoring, continuation, restart, and cross-device persistence in English and Spanish using Rails and Playwright; include both desktop and mobile cases and document any environment-dependent gaps.
- [x] 5.2 Run relevant Rails tests, frontend unit tests and lint/build, Playwright tests, and strict OpenSpec validation; investigate failures and record any checks that cannot be completed.

## 6. Follow-up: Solver Cost and Full-Page Results

- [x] 6.1 Count a move made after solver help as 5, enforced by the service; verify repeated requests, illegal moves, restart, scoring, API and browser behavior.
- [x] 6.2 Show results in an animated full-page dialog that only Continue leaves, with a transition into the next board; verify focus, Esc, reduced motion, errors, phone and desktop layouts.

## Workflow follow-up

- Reconcile the canonical-start and fixed-count requirements in the completed but unarchived `rails-hanoi-backend` change with this change before archiving either one.
- Review the completed implementation before requesting archival.
