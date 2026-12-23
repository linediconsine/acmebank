# Design

## Context

`App.jsx` loads the game from `/api/now`. Rod arrays are bottom-to-top, and the move API accepts a disk number and destination, returning the complete updated board. Cookie-authenticated POSTs require the Rails CSRF token from the page's meta tag. Games can contain up to 64 disks.

## Goals / Non-Goals

**Goals:** Keep the server authoritative, separate presentation from move handling, and preserve the existing game summary.

**Non-Goals:** Change the API, game rules, authentication, solver, or add new game controls.

## Decisions

- Add a wrapper component for selection, API requests, animation state and toast feedback, and a container component for the SVG board and rod activation. `App` retains the game state and passes it and its update callback to the wrapper. This avoids embedding network logic in the drawing component.
- Use the last disk in the selected rod array as the disk to move. Selecting the same source cancels; an empty source does not send a request. Let the server validate destination legality rather than duplicating game rules.
- POST `/api/move/<disk>-to-<rod>` with the same-origin cookie and `X-CSRF-Token` from the existing meta tag. Disable rod activation until the response and any animation finish. On success animate from the prior state toward the returned state, then commit the returned board and summary. For reduced motion, commit immediately.
- Treat 422 as an invalid move and display the requested toast. Distinguish expired sessions and other failures. If a network failure leaves the outcome uncertain, reload `/api/now` before allowing another move; if that fails, report the error and keep moves disabled until the page is reloaded. Do not retry a move automatically.
- Scale the SVG and disks to the returned disk count, including 64 disks. Use native buttons for rod controls, with visible keyboard focus, accessible names describing each rod and its disks, and an exposed selected state. Native buttons provide Tab navigation and Enter/Space activation without custom keyboard handlers. Use a live region for toast feedback.
- Size the SVG responsively to its available width and keep the native rod buttons aligned with the drawing, with touch-friendly targets. The same activation path handles mouse, touch, and keyboard. Reflow on viewport changes and phone rotation without horizontal page scrolling.

## Risks / Trade-offs

- A response can arrive after the server committed a move but the connection failed → refresh the authoritative state instead of assuming failure or resubmitting.
- Animating while accepting another move can use stale state → block input through the animation and use the returned board as the only committed result.
- Many disks can be visually dense → scale the rendering and preserve accessible rod descriptions.
