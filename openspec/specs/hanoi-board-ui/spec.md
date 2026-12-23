# hanoi-board-ui Specification

## Purpose

Let players visualize and play their saved Tower of Hanoi game interactively.

## Requirements

### Requirement: Visualize the board
The game page SHALL replace the textual rod list with an SVG board showing rods A, B and C and every disk in its server-provided bottom-to-top order. Disk widths SHALL distinguish disk sizes. The existing disk count, move count and completion status SHALL remain visible.

#### Scenario: Board is loaded
- **WHEN** a game is loaded or updated
- **THEN** the board displays the returned rods and disks in their correct positions and the summary reflects the returned game

### Requirement: Select and submit a move
The board SHALL support equivalent rod selection and move behavior with mouse, touch, and keyboard. It SHALL let players select a nonempty source rod and then a destination rod, visibly highlighting the source. It SHALL submit the source's top disk to the destination and prevent further selections while the request or accepted-move animation is in progress.

#### Scenario: Two rods selected
- **WHEN** a player selects a nonempty source and then a different destination
- **THEN** the game submits that source's top disk and the chosen destination to the move API

#### Scenario: Mouse, touch, and keyboard
- **WHEN** a player selects the same source and destination using a mouse, touch, or keyboard
- **THEN** each input method produces the same selection and move behavior

#### Scenario: Empty source
- **WHEN** a player selects an empty rod as the source
- **THEN** no move is submitted and the board indicates that a source with a disk is needed

#### Scenario: Cancel selection
- **WHEN** a player selects the already highlighted source again
- **THEN** the source selection is cleared without submitting a move

#### Scenario: Cancel selection by touch
- **WHEN** a player taps a selected source rod a second time
- **THEN** its highlight is removed and no move is submitted

### Requirement: Show the outcome of a move
The board SHALL animate a move only after the API accepts it, then display the returned game state. If the API rejects a move as invalid, it SHALL keep the board unchanged, clear the selection, and show a toast saying "Move not valid".

#### Scenario: Accepted move
- **WHEN** the move API returns an updated game
- **THEN** the moved disk animates from source to destination and the board and summary reflect that returned game

#### Scenario: Invalid move
- **WHEN** the move API rejects an illegal move
- **THEN** no disk animation occurs, the board and summary remain unchanged, and an invalid-move toast appears

#### Scenario: Reduced motion
- **WHEN** an accepted move is displayed with reduced motion requested
- **THEN** the board updates to the accepted state without requiring an animation

### Requirement: Handle other request failures
The board SHALL report authentication, network, and other non-validation failures distinctly from an invalid move and SHALL NOT animate an unconfirmed move.

#### Scenario: Move request fails unexpectedly
- **WHEN** a move request fails for a reason other than an invalid move
- **THEN** the player sees an error and no success animation is shown

### Requirement: Accessible board controls
Players SHALL be able to reach each rod with Tab and activate it with Enter or Space. Keyboard focus SHALL be visible. Each rod's name, disk contents, and selected state SHALL be available to assistive technology. Toast feedback SHALL be announced without stealing focus.

#### Scenario: Select a move with the keyboard
- **WHEN** a keyboard user tabs to a nonempty rod and activates it with Enter or Space, then tabs to and activates another rod
- **THEN** the source is selected and the move is submitted just as with pointer interaction

#### Scenario: Cancel a selection with the keyboard
- **WHEN** a keyboard user activates the selected source again with Enter or Space
- **THEN** the selection is cleared without submitting a move

#### Scenario: Identify a rod and its state
- **WHEN** a user focuses a rod
- **THEN** focus is visible and assistive technology can identify the rod, its disks, and whether it is selected

### Requirement: Responsive board
The board SHALL adapt to desktop, tablet, and phone viewports, including portrait and landscape phone orientations. Rods and their controls SHALL remain visible and usable without horizontal page scrolling, with touch-friendly targets.

#### Scenario: Resize or rotate
- **WHEN** a player opens the game on a desktop, tablet, or phone, or rotates a phone
- **THEN** the board fits the viewport and all rods remain visible and operable without horizontal page scrolling
