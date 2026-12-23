# Tasks

## 1. Locale Resolution and Persistence

- [x] 1.1 Add a nullable, validated account language preference with a migration; verify existing and new users remain unset and only `en`/`es` are accepted in model tests, and exercise the migration against SQLite and PostgreSQL.
- [x] 1.2 Implement request-scoped locale resolution using the authenticated account preference and ordered `Accept-Language` negotiation; test `es-MX`, `es-CO`, English, quality weights, zero-quality and unsupported values, missing headers, override precedence, and isolation between requests.
- [x] 1.3 Add authenticated, CSRF-protected settings routes and a mobile-friendly language tab, including the Vite proxy route; test successful updates, persistence, invalid values, unauthenticated and cross-account requests, and save failure feedback.
- [x] 1.4 Document browser detection, account preference precedence, and changing language in the user-facing guides; verify the instructions match the delivered settings flow.

## 2. Rails Translations

- [x] 2.1 Add English and shared Latin American Spanish catalogs for browser pages, form validation, notices, and errors; translate Rails-rendered authentication, welcome, game shell, settings, and document titles; verify both languages through controller or integration tests.
- [x] 2.2 Set document language from the resolved locale and ensure redirected notices follow the destination language; test login, logout, registration, and switching between an account preference and the browser preference.
- [x] 2.3 Safely expose the resolved locale and game translations to React and configure readable English fallback; verify escaping, matching catalog keys and interpolation placeholders, and missing-translation behavior.
- [x] 2.4 Localize HTML framework errors, preserve HTTP status and existing non-HTML handling, and provide bilingual static fallbacks for 404, 406, 422, and 500; test account/browser language selection and an unavailable account database.

## 3. Interactive Game Localization

- [x] 3.1 Replace hard-coded React game text, complete sentences, confirmation dialogs, status/error messages, and accessible rod and control labels with the supplied translations; verify English and Spanish component tests including invalid moves and loading/error states.
- [x] 3.2 Preserve game behavior and existing API response contracts while using the server-resolved locale; verify existing game and API tests and that the server shell and React game agree after sign-in and language changes.

## 4. End-to-End Validation

- [x] 4.1 Add browser tests for Spanish browser detection, English fallback, preference override in both directions, reload, sign-out/sign-in, and a separate device context; verify the choice persists with the same account.
- [x] 4.2 Exercise sign-in, registration validation, settings, game feedback, and accessible labels in both languages at desktop and 320 CSS pixel mobile widths; verify keyboard operation and no horizontal page scrolling.
- [x] 4.3 Run the relevant Rails, frontend, and Playwright suites and record any environment-dependent verification that could not be completed.
