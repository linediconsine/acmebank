# Proposal

## Why

The current board is a text list, so players cannot move disks directly or see moves as they happen.

## What Changes

- Replace the rod list with an interactive SVG board split into a wrapper and a presentation component.
- Select a source and destination using mouse, touch, or keyboard; submit moves through the existing API.
- Adapt the board to desktop, tablet, and phone screens, including both phone orientations.
- Animate accepted moves and show a toast for invalid moves without animating them.
- Preserve the existing game summary and loading behavior.

## Capabilities

### New Capabilities

- `hanoi-board-ui`: Visualize and interact with a Hanoi game board.

### Modified Capabilities

None.

## Impact

- React game view, two new components, styling, and focused browser tests.
- Uses the existing cookie-authenticated move API and CSRF token; no API changes or new dependencies are required.
