# Tasks

## 1. Application setup

- [x] 1.1 Scaffold the Rails application and persistence without overwriting existing discovery files; verify the app boots and migrations run locally.
- [x] 1.2 Add the necessary password and JWT dependencies and secret configuration; verify dependency installation and that a missing production secret fails explicitly.

## 2. Authentication

- [x] 2.1 Implement validated, unique user accounts and public registration; verify success, invalid input, duplicate emails, and password hashing with tests.
- [x] 2.2 Implement public JSON login and JWT verification for protected routes; test valid, missing, expired, malformed, and forged tokens and generic invalid-credential errors.
- [x] 2.3 Implement the public browser login with an HttpOnly JWT cookie, CSRF defenses, and production cookie settings; test successful and failed login and cookie-authenticated mutations.
- [x] 2.4 Add the public `/health` endpoint and request throttling for authentication and API traffic; verify anonymous health access, throttled responses, and protected-route enforcement.
- [x] 2.5 Document registration, API and browser login, token lifetime, storage and revocation limitations; verify the documented authentication examples work locally.

## 3. Game and solver

- [x] 3.1 Read `HANOI_DISKS` at startup, default to 3, and validate the 1–64 range; test default, valid boundaries, and startup failure on invalid settings, and document configuration.
- [x] 3.2 Implement one persistent, isolated active game per user and safe replacement using the configured count; test initialization, rejecting user-supplied counts, isolation, replacement, and existing games after configuration changes.
- [x] 3.3 Implement board rendering and legal move validation with atomic persistence and precision-safe decimal move counts; test legal and illegal moves, large counts, missing games, ownership isolation and concurrent mutation behavior.
- [x] 3.4 Implement optimal next-move guidance for arbitrary positions; compare shortest distances and returned moves against an independent breadth-first search of every small board, and verify completion and 50- and 64-disk cases.
- [x] 3.5 Expose the requested game routes and document request methods, board ordering, move-count format, error cases and examples; exercise the documented flows using authenticated requests.

## 4. Integration verification

- [x] 4.1 Run the complete relevant test suite and a local end-to-end flow covering registration, login, new game, move, current board, solver, and unauthorized access; record any remaining limitations.
