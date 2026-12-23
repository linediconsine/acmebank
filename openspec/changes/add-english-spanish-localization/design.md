# Design

## Context

Rails renders sign-in, registration, and the game shell; React renders the interactive game. Both contain English strings, and the document language is fixed to English. Browser authentication uses an HttpOnly JWT cookie; the user record has no language preference and there is no settings page. The Vite development server proxies an explicit list of Rails routes. See the proposal and delta specs for scope and behavior.

## Goals / Non-Goals

**Goals:**
- Use a single resolved language for each rendered request and its React game.
- Preserve language choices across devices without storing authentication tokens in JavaScript.
- Keep existing game API payloads and behavior compatible.

**Non-Goals:**
- Separate Mexican and Colombian translations, additional languages, or region-specific formatting.
- Translating developer documentation or changing the game rules.
- Changing existing API response contracts or treating machine-oriented API error strings as the UI translation source.

## Decisions

### Persist explicit choices on the account

Add a nullable, validated language field to users, with only `en` and `es` allowed when set. Existing and newly created users remain unset until they choose explicitly; a database default of English would incorrectly override Spanish browser preferences. Add an authenticated settings tab and a CSRF-protected update that operates only on the current user, validates input, and reports save failures. Reject unsupported values and do not accept a target user ID. Reuse the existing browser authentication mechanism; do not expose JWTs to scripts. Add the settings path to the Vite proxy.

Alternative: browser storage only. It cannot satisfy the requested cross-device persistence. Automatically saving the browser language at registration would also prevent later browser-language detection where the user has made no choice.

### Resolve locale on each request

For browser pages, resolve a verified authenticated user's saved choice first; otherwise select the highest-priority supported language from `Accept-Language`, honoring quality values, ignoring zero-quality entries, recognizing regional variants such as `es-MX` and `es-CO`, and falling back to English. Scope the Rails locale to each request using `I18n.with_locale` or equivalent so concurrent requests cannot leak language state. Unauthenticated pages use browser preferences; after sign-in the account preference takes precedence. Translate notices at the appropriate destination language across redirects.

Alternative: resolve only in React or only from a cookie. Either would leave server-rendered authentication pages inconsistent or fail to carry preferences across devices.

### Share the resolved language with React

Use Rails I18n translation catalogs for server-rendered UI, validations, and customer-facing controller feedback, and provide React with the resolved locale and translated game messages in a safely encoded bootstrap payload on the game page. Translate complete sentences with placeholders and pluralization rather than concatenating fragments. The React game uses this resolved payload instead of independently re-detecting the browser language. Set the document `lang` attribute from the same locale and translate loading text, SVG/control labels, notifications, and confirmation dialogs. Provide English fallback for a missing key while tests check both catalogs for coverage.

Alternative: separate frontend translation catalogs and language detection. This duplicates content and can produce mixed-language pages; a shared server-resolved payload avoids extra client dependencies and keeps the initial render consistent. Do not translate API keys, status codes, rod identifiers, or existing JSON response structure.

### Localize framework error pages

Route HTML framework errors through a minimal localized error handler that uses the same account and browser preference resolution as normal pages, preserves the original HTTP status, and does not expose exception details. Keep non-HTML error responses compatible with Rails' existing handling. Replace the static 404, 406, 422, and 500 pages with bilingual English/Spanish fallbacks so a failure to load the account, database, or localized error handler does not leave an English-only page. Log failures to resolve the account and use the static fallback rather than silently pretending to know the preference.

Alternative: translate only the static pages. Static files cannot determine an account preference and therefore cannot consistently select a single language.

## Risks / Trade-offs

- **Mixed-language pages or stale preferences** → Resolve the account on every relevant request and bootstrap React from that result; cover sign-in, redirects, reloads, and language changes end to end.
- **Incorrect language negotiation** → Test regional tags, quality weights, unsupported languages, absent headers, and account precedence.
- **Missing or unsafe translations** → Check matching translation keys and interpolation placeholders in both languages; escape output and supply readable English fallback.
- **Mobile or assistive-technology regressions** → Translate accessible names and live feedback, and test keyboard and narrow-phone layouts.
- **Preference or account changes without authorization** → Scope updates to the authenticated user, retain CSRF protection, and test invalid and cross-account requests.

## Migration Plan

Add the nullable preference column with no backfill, deploy the migration and code together, and verify both SQLite and PostgreSQL migration compatibility. Existing accounts continue to negotiate their language until they select one. Roll back application code and the migration using the normal database rollback procedure; rolling back the column discards saved language preferences.
