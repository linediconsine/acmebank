# Spec Delta

## MODIFIED Requirements

### Requirement: Show the outcome of a move
The board SHALL animate a move only after the API accepts it, then display the returned game state. If the API rejects a move as invalid, it SHALL keep the board unchanged, clear the selection, and show an invalid-move toast in the selected language.

#### Scenario: Accepted move
- **WHEN** the move API returns an updated game
- **THEN** the moved disk animates from source to destination and the board and summary reflect that returned game

#### Scenario: Invalid move
- **WHEN** the move API rejects an illegal move
- **THEN** no disk animation occurs, the board and summary remain unchanged, and an invalid-move toast appears in the selected language

#### Scenario: Reduced motion
- **WHEN** an accepted move is displayed with reduced motion requested
- **THEN** the board updates to the accepted state without requiring an animation
