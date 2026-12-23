# Proposal

## Why

Most customers are mobile users in Mexico and Colombia, and many prefer Spanish. The application currently presents its interface in English, making it harder for Spanish-speaking customers to use.

## What Changes

- Provide English and one shared Latin American Spanish translation throughout the customer-facing application, including authentication, settings, game interactions, feedback, and accessible text.
- Detect the browser's preferred supported language when no account preference exists, with English as the fallback.
- Add a language choice in settings that saves the authenticated user's preference across devices and takes precedence over browser language.
- Keep server-rendered pages and the React game in the same language, including after sign-in and language changes.
- Localize browser error pages when the request language is available, with a bilingual fallback when severe failures prevent language resolution.
- Preserve existing game and authentication behavior and API contracts while translating customer-visible messages.

## Capabilities

### New Capabilities

- `application-localization`: Language selection, account preference persistence, browser detection, translation coverage, and consistent localized presentation.

### Modified Capabilities

- `hanoi-board-ui`: Present the invalid-move feedback in the selected language instead of requiring a fixed English message.

## Impact

- Rails views, authentication flows, controllers, validation messages, locale configuration, user persistence, and routing.
- React game strings, status and error feedback, accessible labels, and language initialization.
- Tests for language resolution, persistence, authorization, complete translation coverage, and mobile usability; Vite proxy and documentation may need updates for settings routes.
