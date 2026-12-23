# Spec Delta

## Purpose

Enable customers to use the application in English or shared Latin American Spanish according to their browser and account preferences.

## ADDED Requirements

### Requirement: Resolve the display language
The application SHALL support English and a shared Latin American Spanish translation. A signed-in user's saved language SHALL override browser preferences; otherwise, the application SHALL select the first supported language from the browser's ordered language preferences and default to English when none is supported.

#### Scenario: Spanish browser preference
- **WHEN** a visitor without a saved preference uses a browser that prefers `es-MX` or `es-CO`
- **THEN** the application displays the shared Spanish translation

#### Scenario: English browser preference
- **WHEN** a visitor without a saved preference uses a browser that prefers English
- **THEN** the application displays English

#### Scenario: Unsupported or missing preference
- **WHEN** no supported browser language is present or the browser sends no language preference
- **THEN** the application displays English

#### Scenario: Ordered browser preference
- **WHEN** an unsupported language precedes Spanish in the browser's preference list and no account preference exists
- **THEN** the application displays Spanish

#### Scenario: Saved choice takes precedence
- **WHEN** a signed-in user has chosen English and the browser prefers Spanish, or vice versa
- **THEN** the application displays the user's saved choice

### Requirement: Change and persist a language preference
An authenticated user SHALL be able to choose English or Spanish from a settings tab. A successful choice SHALL take effect throughout the application and persist with that user's account across sessions and devices.

#### Scenario: Choose Spanish
- **WHEN** a signed-in user selects and saves Spanish in settings
- **THEN** the application displays Spanish and retains that choice after reload and later sign-in on another device

#### Scenario: Choose English
- **WHEN** a signed-in user selects and saves English despite a Spanish browser preference
- **THEN** the application displays English and retains that choice on later visits

#### Scenario: Existing account without a preference
- **WHEN** an existing account has no saved language choice
- **THEN** its language follows the browser until the user explicitly saves a choice

#### Scenario: Preference update fails
- **WHEN** a preference cannot be saved
- **THEN** the user receives an error and the prior saved preference remains in effect

### Requirement: Protect language preferences
Only an authenticated user SHALL be able to change their own language preference. The application SHALL reject unsupported values without changing the saved preference.

#### Scenario: Unauthenticated update
- **WHEN** an unauthenticated request attempts to update a preference
- **THEN** the application rejects the request and changes no account

#### Scenario: Another user's identifier
- **WHEN** a user submits a preference update containing another user's identifier
- **THEN** the application does not modify the other user's preference

#### Scenario: Invalid language
- **WHEN** a user submits an unsupported language value
- **THEN** the update is rejected and the user's prior preference remains unchanged

### Requirement: Translate the customer-facing experience
The application SHALL display customer-facing text in the resolved language, including server-rendered pages, the game, settings, form validation, confirmations, status and error feedback, and accessible names and instructions.

#### Scenario: Authentication and validation
- **WHEN** a Spanish-language visitor views sign-in or registration and submits invalid information
- **THEN** the page labels, instructions, and validation feedback appear in Spanish

#### Scenario: Game and feedback
- **WHEN** a Spanish-language user plays, receives game feedback, or opens a confirmation
- **THEN** the visible and assistive-technology text appears in Spanish

#### Scenario: English content
- **WHEN** the resolved language is English
- **THEN** the same customer-facing flows and feedback appear in English

#### Scenario: Unavailable translation
- **WHEN** a translation is unexpectedly unavailable
- **THEN** the application displays a readable English fallback rather than a translation key or missing-translation marker

### Requirement: Keep the document and interactive game consistent
The HTML document language, server-rendered content, and interactive game SHALL reflect the same resolved language on initial rendering and after a preference change.

#### Scenario: Server-to-game handoff
- **WHEN** a Spanish-language user opens the game page
- **THEN** the page declares Spanish and the loading text and interactive game both display Spanish

#### Scenario: Language changes
- **WHEN** a user successfully changes language in settings and returns to the game
- **THEN** the document language, page content, and interactive game use the new language

### Requirement: Localize browser error pages
Browser error pages SHALL use the resolved language when it is available and preserve the original HTTP status. When a severe application failure prevents resolving or rendering that language, the fallback error page SHALL provide readable English and Spanish messages.

#### Scenario: Missing page with a Spanish preference
- **WHEN** a Spanish-language customer requests a page that does not exist
- **THEN** the application responds with status 404 and a Spanish error page

#### Scenario: Account language cannot be read
- **WHEN** a database failure prevents resolving the saved account language while rendering an error
- **THEN** the fallback page provides both English and Spanish without exposing exception details

#### Scenario: Non-HTML request encounters an error
- **WHEN** an API or other non-HTML request encounters a framework error
- **THEN** its status and existing non-HTML error handling remain unchanged

### Requirement: Keep the language choice usable on phones
The settings tab and language control SHALL be operable with touch and keyboard and SHALL remain readable and usable on phone-sized screens in both languages.

#### Scenario: Mobile settings
- **WHEN** a customer opens settings at a 320 CSS pixel viewport width
- **THEN** the language choice and save action remain visible and operable without horizontal page scrolling

#### Scenario: Keyboard and assistive technology
- **WHEN** a customer uses a keyboard or screen reader to choose a language
- **THEN** the control has an accessible name, exposes its current selection, and can be operated without a pointer
