# Spec Delta

## Purpose

Provide varied, solvable games that award persistent points and advance a player's difficulty.

## ADDED Requirements

### Requirement: Start with a randomized legal board
Each newly created game SHALL start from the canonical stack on A after exactly `disk_count + 2` randomly selected legal moves. Its resulting board SHALL be legal, unfinished, and different from the canonical starting board. Scramble moves SHALL NOT count as player moves.

#### Scenario: New randomized game
- **WHEN** a three-disk game is created
- **THEN** its board is reachable by five legal scramble moves, is neither completed nor the original stack, and reports zero player moves

#### Scenario: Small and large games
- **WHEN** a game is created with one or 64 disks
- **THEN** its scramble completes with a valid unfinished board without enumerating a full solution

### Requirement: Preserve the initial difficulty
The initial game for an account SHALL use the configured starting disk count. A saved game SHALL retain its disk count and board across reloads, sign-ins, and changes to that configuration.

#### Scenario: Existing game after configuration changes
- **WHEN** the starting disk configuration changes while a player has a saved game
- **THEN** the saved game remains unchanged

### Requirement: Award completion points
On the first completion of a game, the service SHALL award `max(10, min(110, floor(110 × optimal / moves)))` points, where `optimal` is the minimum legal moves from that game's initial randomized board to completion and `moves` is the number of accepted player moves. The service SHALL add the award to the account's persistent cumulative score.

#### Scenario: Optimal solution
- **WHEN** a player finishes in the minimum number of moves
- **THEN** the game awards 110 points

#### Scenario: Longer solution
- **WHEN** the starting board's shortest solution is 6 moves and the player completes it in 12 moves
- **THEN** the game awards 55 points

#### Scenario: Minimum score
- **WHEN** the formula produces fewer than 10 points
- **THEN** the game awards 10 points

#### Scenario: Large exact integers
- **WHEN** the optimal distance or player move count exceeds JavaScript's safe integer range
- **THEN** scoring and the displayed values remain exact

### Requirement: Award once and preserve completed results
Completion, points, and the cumulative total SHALL be committed atomically. A completed game SHALL remain completed and its recorded result SHALL be recoverable until the player continues. Duplicate or concurrent submissions, retries, and reloads SHALL NOT award points again.

#### Scenario: Retried completion
- **WHEN** the final move is retried after the original response is lost
- **THEN** the account receives no more than one award and the saved result remains available

#### Scenario: Failure to save completion
- **WHEN** saving the completion or its score fails
- **THEN** neither a partial score nor a completed game without its result is committed

### Requirement: Charge for solver help
After a player asks for the best next move, their next accepted move SHALL count as 5 moves for scoring and display. Asking again before moving SHALL NOT add to that charge, and starting a new board SHALL discard an unused one.

#### Scenario: Solve button
- **WHEN** a player uses Solve on an unfinished board
- **THEN** the board shows the move and the move count increases by 5

#### Scenario: Help without the button
- **WHEN** an API client requests the solution and then submits any legal move
- **THEN** that move counts as 5

### Requirement: Display results and continue
On completion, the player SHALL see the game's earned points, cumulative points, and the leaderboard in a view covering the whole page until choosing to continue. Its appearance and departure SHALL be animated unless reduced motion is requested. Continuing SHALL start the next randomized game with one more disk, capped at 64; it SHALL NOT require a second start action.

#### Scenario: Continue after a win
- **WHEN** a player continues after completing a three-disk game
- **THEN** one new four-disk game starts with zero player moves

#### Scenario: Maximum difficulty
- **WHEN** a player continues after completing a 64-disk game
- **THEN** the next game has 64 disks

#### Scenario: Reload completed results
- **WHEN** a player reloads or signs back in before continuing
- **THEN** the results remain visible and no new game starts prematurely

### Requirement: Restart an unfinished game
Restarting an unfinished game SHALL discard that board without awarding points and create a newly randomized board with the same disk count and a zero move count.

#### Scenario: Restart during play
- **WHEN** a player confirms restart before completion
- **THEN** the cumulative score does not change and a newly randomized game at the same difficulty starts

### Requirement: Migrate existing games safely
Existing active games SHALL remain playable with their saved board and move count. Games already complete before this feature SHALL NOT receive retroactive points; they SHALL allow the player to continue to the next difficulty.

#### Scenario: In-progress legacy game completes
- **WHEN** an existing unfinished game is completed after migration
- **THEN** its award uses the shortest distance from its original canonical board and includes its previously recorded moves

#### Scenario: Previously completed game
- **WHEN** an account has a game completed before the upgrade
- **THEN** no retroactive score is added and the player can proceed to the next game

### Requirement: Keep the experience accessible and localized
The results, progression controls, and score values SHALL be understandable and operable in English and Spanish by touch and keyboard at phone and desktop sizes.

#### Scenario: Spanish mobile results
- **WHEN** a Spanish-language player completes a game at a 320 CSS pixel viewport
- **THEN** the results and continue control appear in Spanish, are keyboard and touch operable, and do not require horizontal page scrolling
