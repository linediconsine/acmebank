# Deployment

## Health endpoint and version

A public JSON report of status, database, environment, version and uptime
([details](API.md#get-apihealth)):

- Docker Compose: <http://localhost:3000/games/api/health>
- `make dev`: <http://localhost:5173/games/api/health>
- Production: `https://<your-domain>/games/api/health`

The app version is stored in one place,
[`backend/config/version.rb`](../backend/config/version.rb):

```ruby
module Backend
  VERSION = "1.0.0"
end
```

To release a new version, edit that number and restart the app (with Docker,
rebuild it).

The test environment is deployed with
[Kamal](https://kamal-deploy.org/). The deployment configuration is defined in
[`config/deploy.yml`](../config/deploy.yml).

The Compose setup disables Rails HTTPS enforcement for local HTTP only and
generates local signing secrets in the persistent volume. Kamal fetches
`RAILS_MASTER_KEY`, `JWT_SECRET`, `GOOGLE_OAUTH_CLIENT_ID`,
`GOOGLE_OAUTH_CLIENT_SECRET`, `SECRET_KEY_BASE`, and `POSTGRES_PASSWORD`
from the `acmebank-production` Bitwarden item; their values are never stored
in the repository. Install and unlock the Bitwarden CLI in the shell used for
deployment:

```sh
export BITWARDEN_ACCOUNT="your-account"
kamal accessory boot postgres
kamal deploy
```

The Bitwarden item must contain fields with those exact names. The local
[Kamal secrets loader](../.kamal/secrets) contains the fetch instructions and
is ignored by Git.

For Google OpenID Connect, register these authorized redirect URIs:

- Production: `https://acmebank.bitgarden.blog/games/auth/google_oauth2/callback`
- Local development: `http://localhost:3000/games/auth/google_oauth2/callback`

The database uses persistent storage on the private Kamal network; its port is
not exposed publicly. Terminate TLS upstream and keep
`RAILS_FORCE_SSL=true` in production.
