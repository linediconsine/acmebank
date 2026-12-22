# Hanoi backend

Requires Ruby 3.4.13 and Bundler. From this directory:

```sh
bundle install
bin/rails db:prepare
HANOI_DISKS=3 bin/rails server
```

`HANOI_DISKS` selects the disk count for all new games; it defaults to 3
and must be an integer from 1 through 64. Restart the application to change
it. Existing saved games retain their original size. The application rejects
invalid settings at startup.

Run the test suite with `bin/rails test`.

See the [API reference](../docs/API.md) for all endpoints, authentication, and example requests.

## Production

Set `JWT_SECRET` to a unique random secret of at least 32 bytes and set
Rails' `SECRET_KEY_BASE` securely. Neither belongs in source control. Serve
HTTPS and set `DATABASE_PATH` to an SQLite database on persistent storage.
The app enforces HTTPS in production; configure trusted proxy handling if
TLS terminates upstream.

Tokens expire after 30 minutes. There is no token revocation or password
reset; a copied token remains valid until expiry. Rate limits use an
in-process cache and are not shared across workers or servers. Use a
shared rate-limiting store and a production-ready database before scaling.
