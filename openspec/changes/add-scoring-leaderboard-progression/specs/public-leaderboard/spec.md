# Spec Delta

## Purpose

Let signed-in players compare cumulative game scores while controlling whether their public nicknames appear.

## ADDED Requirements

### Requirement: Collect a unique nickname at registration
Registration SHALL require a unique nickname, disclose that it will be shared on the leaderboard, and provide an opt-out control. New accounts SHALL be visible by default unless the player opts out. Nicknames SHALL be bounded, validated, and unique regardless of case.

#### Scenario: Register with leaderboard visibility
- **WHEN** a player registers with a valid unique nickname and leaves visibility enabled
- **THEN** the account is created and its nickname and score are eligible for the leaderboard

#### Scenario: Register privately
- **WHEN** a player opts out during registration
- **THEN** the account is created but does not appear on the leaderboard

#### Scenario: Duplicate or invalid nickname
- **WHEN** a player submits a missing, invalid, or case-insensitively duplicate nickname
- **THEN** registration is rejected without creating an account and a clear validation message is shown

### Requirement: Initialize existing accounts
Existing accounts SHALL receive distinct generated nicknames unrelated to their email addresses, a zero starting score, and enabled leaderboard visibility. Their existing credentials and game data SHALL remain intact.

#### Scenario: Existing users after migration
- **WHEN** existing accounts are migrated
- **THEN** each has a unique generated nickname and can sign in and appear on the leaderboard

### Requirement: Let users manage leaderboard visibility
An authenticated user SHALL be able to opt out or back in from settings and change their own nickname. An opt-out SHALL remove the user from leaderboard responses without deleting their earned points; opting back in SHALL use their current total.

#### Scenario: Hide an existing score
- **WHEN** a user turns off leaderboard visibility
- **THEN** subsequent leaderboard responses exclude that user's nickname and score while their own total is retained

#### Scenario: Rejoin the leaderboard
- **WHEN** an opted-out user turns visibility back on
- **THEN** their nickname and accumulated score appear on the leaderboard

#### Scenario: Unauthorized account change
- **WHEN** a user attempts to change another account's nickname or visibility
- **THEN** the other account remains unchanged

### Requirement: Rank and protect leaderboard data
The leaderboard SHALL be accessible only to signed-in users, ordered by cumulative score descending, with deterministic tie ordering and bounded, paginated results. It SHALL expose only public nicknames, scores, and ranking information for opted-in users, never email addresses or private game data.

#### Scenario: Ranked leaderboard
- **WHEN** a signed-in user views the leaderboard
- **THEN** eligible players appear in descending score order and ties are ordered consistently across requests

#### Scenario: Unauthenticated access
- **WHEN** a signed-out visitor requests leaderboard data
- **THEN** access is denied without returning player data

#### Scenario: Large leaderboard
- **WHEN** the number of eligible accounts exceeds one page
- **THEN** the user can navigate bounded pages without receiving an unbounded response

### Requirement: Present leaderboard and privacy controls accessibly
Signed-in players SHALL be able to reach the leaderboard and their visibility controls on desktop and phone. Disclosure, nickname validation, rankings, and controls SHALL be available in English and Spanish and operable by keyboard and touch.

#### Scenario: Spanish registration and privacy
- **WHEN** a Spanish-language player registers or changes visibility
- **THEN** the nickname disclosure and visibility control are presented in Spanish and remain usable at a 320 CSS pixel viewport

#### Scenario: Opted-out completion
- **WHEN** an opted-out user completes a game
- **THEN** the user sees their own earned and cumulative points and the leaderboard without appearing in its public entries
