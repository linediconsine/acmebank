# Hanoi Game

## Purpose

Provide isolated, persistent Tower of Hanoi games and optimal guidance from any legal game position.

## ADDED Requirements

### Requirement: Start a game
The authenticated `POST /api/newGame` endpoint SHALL create a game using the startup-configured disk count on rod A, numbered from 1 as the smallest, with rods B and C empty. Each user SHALL have one active game; starting another atomically replaces it. Users SHALL NOT choose the disk count.

#### Scenario: New game
- **WHEN** a user starts a game and the configured disk count is 3
- **THEN** the service returns the board with A containing [3, 2, 1] from bottom to top and B and C empty

#### Scenario: Disk count supplied by a user
- **WHEN** a user supplies a disk count in a new-game request
- **THEN** the service rejects the request without changing the existing game

### Requirement: Configure disk count at startup
The service SHALL read `HANOI_DISKS` at startup as an integer from 1 to 64, defaulting to 3 when unset. Invalid configuration SHALL prevent startup. Changes to the setting SHALL affect new games only and SHALL NOT alter existing saved games.

#### Scenario: Configured disk count
- **WHEN** the service starts with `HANOI_DISKS=64` and a user starts a game
- **THEN** the new game contains 64 disks

#### Scenario: Invalid configuration
- **WHEN** `HANOI_DISKS` is set to a non-integer or a value outside 1 to 64
- **THEN** the service fails to start with an explicit configuration error

#### Scenario: Existing game after configuration changes
- **WHEN** the service restarts with a different disk count
- **THEN** existing games retain their original disk count and remain playable

### Requirement: View current board
The authenticated `GET /api/now` endpoint SHALL return the user's current board as JSON, including disk count, rods A, B and C ordered bottom to top, move count as a decimal string, and whether the puzzle is complete.

#### Scenario: Existing game
- **WHEN** a user requests the current board
- **THEN** the returned board reflects that user's most recently committed game state

#### Scenario: No game
- **WHEN** a user without an active game requests the current board
- **THEN** the service creates one game with the configured disk count and returns its board

### Requirement: Perform a legal move
The authenticated `POST /api/move/:disk-to-:rod` endpoint SHALL move the specified topmost disk to rod A, B, or C only when the destination differs from the source and is empty or topped by a larger disk. A successful move SHALL persist the board and increment the move count once.

#### Scenario: Valid move
- **WHEN** disk 1 is on top of A and the user posts `/api/move/1-to-B`
- **THEN** disk 1 moves to B and the response contains the updated board

#### Scenario: Illegal or malformed move
- **WHEN** the disk is absent, covered, already on the destination, larger than its destination's top disk, or the input is invalid
- **THEN** the service rejects the request without changing the board or move count

### Requirement: Recommend an optimal next move
The authenticated `GET /api/solve` endpoint SHALL return one legal next move on a shortest path from the current board to the goal of all disks on rod C, without changing the game state.

#### Scenario: Initial state
- **WHEN** a user requests guidance for a new game configured with three disks
- **THEN** the response identifies disk 1 moving from A to C

#### Scenario: Arbitrary legal state
- **WHEN** a user requests guidance after any sequence of legal moves
- **THEN** the returned move is legal and lies on a shortest path to the completed board

#### Scenario: Completed game
- **WHEN** a user requests guidance after all disks are on C
- **THEN** the response indicates completion and contains no next move

### Requirement: Bound computation and isolate users
Game operations SHALL handle 64 disks without enumerating the full solution and SHALL access or mutate only the authenticated user's active game.

#### Scenario: Large game
- **WHEN** a user starts a 64-disk game and requests its next move
- **THEN** the service returns a bounded-size response without generating all solution moves

#### Scenario: Separate accounts
- **WHEN** two users have games and one changes or replaces their game
- **THEN** the other user's game remains unchanged and is not returned
