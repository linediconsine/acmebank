# Tasks

## 1. Health endpoint

- [x] 1.1 Add `Backend::VERSION = "1.0.0"` in `backend/config/version.rb` and
  require it from `config/application.rb`. Verify
  `bin/rails runner 'puts Backend::VERSION'` prints `1.0.0`.
- [x] 1.2 Add `GET api/health` with `Api::HealthController`, the boot-time clock
  reading and the response shape from design.md. Verify in a new
  `backend/test/integration/api_health_test.rb` that anonymous and bad-token
  requests get `200`, `no-store` and exactly the specified fields, with
  `version` equal to `Backend::VERSION`.
- [x] 1.3 Handle database failures. Verify with a stubbed failing connection
  that the response is `503`, both `status` and `checks.database` are `error`,
  and the exception message is absent from the body.
- [x] 1.4 Cover routing and throttling. Verify that
  `url_prefix_test.rb` finds `/games/api/health` but not `/api/health`, that
  `health_and_throttle_test.rb` gets `429` past the API limit, and that
  `bin/rails test` passes.
- [x] 1.5 Add `connect_timeout: 5` to the production database configuration.
  Verify in the Compose app container that the loaded database configuration
  includes it.
- [x] 1.6 Document the endpoint, its fields, `200`/`503`/`429` and the HTTPS
  requirement in `backend/API.md` and `docs/API.md`. Add the health address to
  `README.md` and remove the "planned" note from its Version section. Verify the
  documented `curl` command works against a running app.

## 2. Integration check

- [x] 2.1 With the Compose app running, verify that `/games/api/health` reports
  `1.0.0` and `production`. Stop the `db` service and verify it returns `503`,
  then `200` after the database restarts.
- [x] 2.2 Run `bin/healthcheck --docker` and verify it ends with
  `healthcheck PASSED`.
