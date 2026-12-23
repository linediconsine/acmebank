# syntax=docker/dockerfile:1

FROM node:22-bookworm-slim AS frontend
WORKDIR /app
COPY frontend/package.json frontend/package-lock.json ./
RUN npm ci
COPY frontend/ ./
RUN npm run build

FROM ruby:3.4.13-slim-bookworm AS bundle
WORKDIR /rails
RUN apt-get update \
    && apt-get install --no-install-recommends -y build-essential libpq-dev libsqlite3-dev libyaml-dev pkg-config \
    && rm -rf /var/lib/apt/lists/*
COPY backend/Gemfile backend/Gemfile.lock ./
RUN bundle config set without "development test" \
    && bundle install --jobs 4 --retry 3
COPY backend/ ./
COPY --from=frontend /backend/public/frontend/ ./public/frontend/
RUN SECRET_KEY_BASE=build-only-secret-key-base \
    JWT_SECRET=build-only-jwt-secret-with-at-least-32-bytes \
    DATABASE_URL=postgresql://acmebank:build-only@localhost/acmebank \
    RAILS_ENV=production \
    bundle exec rails assets:precompile

FROM ruby:3.4.13-slim-bookworm
WORKDIR /rails
ENV RAILS_ENV=production \
    RACK_ENV=production \
    RAILS_LOG_TO_STDOUT=1 \
    RAILS_SERVE_STATIC_FILES=1 \
    BUNDLE_WITHOUT="development:test"
RUN apt-get update \
    && apt-get install --no-install-recommends -y ca-certificates libpq5 libsqlite3-0 libyaml-0-2 \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --system --gid 1000 rails \
    && useradd --system --uid 1000 --gid rails --create-home --shell /bin/bash rails
COPY --from=bundle /usr/local/bundle/ /usr/local/bundle/
COPY --from=bundle --chown=rails:rails /rails /rails
RUN chmod +x /rails/bin/docker-entrypoint
USER rails
EXPOSE 3000
ENTRYPOINT ["/rails/bin/docker-entrypoint"]
CMD ["bundle", "exec", "rails", "server", "--binding=0.0.0.0"]
