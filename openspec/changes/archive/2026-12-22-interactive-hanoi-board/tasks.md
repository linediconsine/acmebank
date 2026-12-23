# Tasks

## 1. Board and interaction

- [x] 1.1 Add the SVG container and replace the rod list in `App`; verify rod order, disk sizing, summary, and rendering with both 3 and 64 disks.
- [x] 1.2 Add the wrapper's source selection, highlighting, cancellation, and empty-source feedback; verify equivalent mouse, touch, and keyboard moves, including tapping the selected source again to cancel without submitting, in focused browser tests.
- [x] 1.3 Submit the top disk and destination to the existing move endpoint with the CSRF token; verify successful and invalid moves against the API, including unchanged state and toast on 422.
- [x] 1.4 Animate only accepted moves, lock input during requests and animations, and honor reduced-motion preferences; verify accepted, invalid, and reduced-motion cases in browser tests.
- [x] 1.5 Handle session and network errors distinctly and refresh after an uncertain outcome; verify failed refresh prevents further moves and no unconfirmed move animates.
- [x] 1.6 Make rod names, disk contents, selected state, and toast announcements accessible; verify Tab navigation, Enter/Space selection and cancellation, visible focus, and announcement semantics in browser tests.
- [x] 1.7 Make the SVG and rod controls responsive and touch-friendly; verify rendering and usable controls without horizontal page scrolling on desktop, tablet, and phone portrait and landscape viewports, including rotation.

## 2. Integration

- [x] 2.1 Run the focused browser tests, frontend lint and build; verify existing loading and game-summary behavior still works.
