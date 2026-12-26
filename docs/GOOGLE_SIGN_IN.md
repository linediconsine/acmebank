# Google Sign-In

## Implementation status

Google sign-in is implemented for browser users. It is optional: the login
button appears only when both Google OAuth environment variables are present.
Existing email/password sign-in remains available.

The implementation uses:

- `omniauth-google-oauth2` for the authorization-code/OpenID Connect flow;
- `omniauth-rails_csrf_protection` to require a CSRF-protected POST request;
- `GoogleIdentity` to validate and link the returned identity;
- `google_subject` as the unique local provider identity;
- the existing encrypted Rails browser session after the callback succeeds.

## Recommended provider

Use **Google / “Continue with Google”** as the primary external sign-in option
for browser users.

Reasons:

- Android represents roughly 74–76% of mobile use in both Mexico and Colombia.
- Most Android users already have access to a Google account, making it a
  good fit for the project's mobile-first audience.
- Google supports OpenID Connect, including standard authorization-code,
  state, nonce, and ID-token validation flows.
- A provider button can reduce password creation and password reuse for new
  users.

The button is labeled **Continue with Google**. Email/password sign-in remains
available as a fallback and for users who do not want to use Google.

## Regional audience context

Acme Bank's primary audience is in Mexico and Colombia. Mobile operating-system
data from Statcounter shows Android at approximately 76% in Mexico and 74–75%
in Colombia, with iOS at approximately one quarter of mobile use.

Facebook also has broad reach in both countries, but it is better treated as
a possible later option rather than the first provider. Google is the
recommended starting point because its OIDC integration maps directly to an
Android-heavy audience and avoids building custom account-token handling.

## Authentication architecture

Google sign-in identifies the user; it does not become the browser session.

```text
User
  -> Google authorization screen
  -> application callback
  -> validate state, nonce, and Google ID token
  -> find or create the local user
  -> create an encrypted Rails browser session
```

Provider access and refresh tokens should not be returned to React or stored
in browser-accessible JavaScript. The application needs only the provider
subject identifier, verified email, and any approved profile fields required
for account creation.

Existing Bearer JWT authentication remains separate for programmatic API
clients.

## Account-linking policy

- Link a Google identity to an existing account only when Google reports the
  email as verified.
- Treat the Google subject identifier as the durable provider identity because
  email addresses can change.
- Store the subject identifier in a unique local user field.
- Do not automatically replace an existing password.
- Report authentication failures without exposing provider tokens or
  internal error details.

## Required deployment configuration

Google sign-in requires:

- `GOOGLE_OAUTH_CLIENT_ID`
- `GOOGLE_OAUTH_CLIENT_SECRET`
- the authorized callback URI:
  `https://acmebank.bitgarden.blog/games/auth/google_oauth2/callback`
- HTTPS in production

The client secret must be supplied through the deployment secret manager and
must never be committed to the repository.

If both credentials are absent, Google sign-in remains disabled. If only one is
supplied in production, Rails refuses to boot so deployment misconfiguration
is explicit.

## Sources

- [Mobile operating systems in Mexico](https://gs.statcounter.com/os-market-share/mobile/mexico/2025)
- [Mobile operating systems in Colombia](https://gs.statcounter.com/os-market-share/mobile/colombia/2025)
