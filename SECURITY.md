# Security

For each main OWASP risk: why it cannot happen in this app, or what can still go wrong.

Last checked on 2026-12-25 by reading the code and sending requests to the app in-process. Not covered: a real browser, a built Docker image, and a network dependency audit.

## Why the base is solid

- **Rails does the risky parts for us.** Password hashing, parameterized queries, HTML escaping, CSRF tokens, encrypted session cookies, default security headers and log filtering all come from the framework. We use them as they come and never switch them off.
- **The frontend decides nothing.** React only draws the screen. Who you are, which game is yours and how many disks you get are all decided by the Rails API, so editing the frontend in the browser gains nothing.
- **Frontend and API share one origin.** Rails serves the built frontend, and in development Vite proxies the API. No CORS is configured, so the browser stops other sites from reading API responses.

Rails does not cover rate limiting or deployment settings. The largest open problem, HTTPS being off by default in Docker Compose, is there.

## Broken access control (A01)

**Cannot happen.** API routes take no IDs: every game read and write starts from the logged-in user, so there is no ID to edit ([base_controller.rb](backend/app/controllers/api/base_controller.rb), [game.rb](backend/app/models/game.rb)). The leaderboard only returns the nickname and score of users who have not hidden their profile. Other sites cannot act for a logged-in user, because the login cookie is `SameSite=Strict` and every cookie-authenticated change needs the Rails CSRF token.

**Possible problem (low).** `GET api/solve` marks a hint as used, and CSRF protection does not cover GET. A page on the same site could trigger it and cost the player score ([routes.rb](backend/config/routes.rb)). Fix: make it a POST.

## Injection (A05)

**Cannot happen.** Active Record parameterizes every query, and the only SQL string in the app is a constant. Inputs are checked for type and format, and nothing is mass assigned. Users cannot send a disk count or an ID at all: the server sets both.

## Cross-site scripting

**Cannot happen.** Rails and React escape everything they display. The app never uses `html_safe`, `raw`, `dangerouslySetInnerHTML` or `innerHTML`, and nicknames are limited to an allowed character set ([user.rb](backend/app/models/user.rb)). A Content Security Policy starting from `default-src 'self'` is a second barrier ([content_security_policy.rb](backend/config/initializers/content_security_policy.rb)).

## Security misconfiguration (A02)

**In place.** Content Security Policy, the Rails default security headers, and no error details in production.

**Possible problems.**

- **HTTPS is off by default in Docker Compose (medium).** `RAILS_FORCE_SSL` defaults to `false` and port 3000 is published on all interfaces, so there is no HTTPS redirect, no HSTS and no `Secure` cookie. On public Wi-Fi a password or login cookie can be read in transit. Setting it to `true` currently makes the container healthcheck fail ([compose.yaml](compose.yaml), [production.rb](backend/config/environments/production.rb)). Fix: default it to `true`, exclude the health path from the redirect, and put a TLS proxy in front. We can address it in deploy.

- **Any `Host` header is accepted (low).** `config.hosts` is not set, so redirects repeat whatever host the request claims ([production.rb](backend/config/environments/production.rb)). We can address it in deploy.

- **The session cookie is sent to the whole domain (low).** The app lives under `/games`, but the Rails session cookie uses `path=/`. Other apps on the same domain have to be trusted ([application.rb](backend/config/application.rb)).
- **The public health endpoint says too much (low).** It returns the environment name, version and uptime without login ([health_controller.rb](backend/app/controllers/api/health_controller.rb)).

## Unrestricted resource consumption

**Cannot happen.** The solver cannot be made expensive: the server sets the disk count, caps it at 64 and caches results, and 64 disks took under 1 ms ([hanoi_solver.rb](backend/app/services/hanoi_solver.rb)). The leaderboard returns pages of 10. Login and registration are limited to 20 attempts per IP address per minute, and login to 5 attempts per email per minute from any address. Adding a format suffix such as `/login.html` no longer avoids the limit ([rack_attack.rb](backend/config/initializers/rack_attack.rb)).

**Possible problems.**

- **Limits are counted per process.** Each extra server process counts separately, so the real limit grows with the number of processes.
- **Per-IP limits are shared.** Mobile users behind one shared carrier address share 120 API calls and 20 logins per minute.
- **A login can be blocked on purpose.** Anyone who knows an email can use up its 5 attempts and keep that user from signing in for up to a minute at a time.

## Authentication (A07)

**In place.** Passwords are hashed with bcrypt and need at least 12 characters. A failed login gives the same error whether or not the email exists. Password guessing is limited to 5 attempts per email per minute. Browser authentication uses an encrypted Rails session cookie that is `HttpOnly`, `SameSite=Lax`, Secure in production, and expires after 30 minutes. `Lax` allows a safe top-level OIDC callback while cross-site POST requests remain blocked. The session is reset on login and logout. Google sign-in uses an authorization-code OpenID Connect flow through OmniAuth, requires a verified provider email, validates provider state, and stores only the unique Google subject. Programmatic API JWTs are signed with HS256 and expire after 30 minutes; production refuses to start with a JWT secret shorter than 32 bytes.

**Possible problems.**

- **Logout does not invalidate a copied credential (low).** A copied Rails session cookie or API JWT can remain usable until its 30-minute timestamp expires ([sessions_controller.rb](backend/app/controllers/sessions_controller.rb), [jwt_token.rb](backend/app/services/jwt_token.rb)).
- **Registration reveals registered emails (low).** It reports when an email is already taken, and emails are not verified, so anyone can register with someone else's address.

## Secrets and sensitive data (A04)

**Cannot happen.** No real secret is tracked in git: `master.key`, the SQLite databases, logs and `.env` files are ignored and were never committed. `master.key` is also excluded from Docker images ([.dockerignore](.dockerignore)). Page scripts cannot read the login cookie. Logs filter passwords, emails and tokens. The seed accounts with a public password are only created in development.

**Possible problems.**

- **Default database password (low).** Postgres falls back to `acmebank` in [compose.yaml](compose.yaml). The database port is not published.
- **Encryption in transit depends on HTTPS.** See the HTTPS problem above.

## Vulnerable dependencies and supply chain (A03, A08)

**In place.** Dependabot opens weekly update pull requests for npm and Bundler ([dependabot.yml](.github/dependabot.yml)), and GitHub vulnerability alerts and automated security updates are enabled. Lockfiles pin every version, and all npm packages come from the npm registry with integrity hashes. The last recorded `npm audit` found 0 vulnerabilities (the date was not recorded).

**Possible problems.** There is no CI, so `npm audit`, Brakeman and the tests only run when someone runs them by hand. Dependabot does not cover the Docker base images.

## Errors and logging (A09, A10)

**In place.** Production never shows error details, and the API answers errors as JSON.

**Not checked.** Whether anyone is alerted about repeated failed logins or errors.

## References

- [OWASP Top 10:2025](https://owasp.org/projects/top-ten)
- [OWASP API Security Top 10](https://owasp.org/www-project-api-security/)

Insecure design (A06) has no section of its own. The design weaknesses are the shared per-IP limits and the logout that does not cancel tokens.
