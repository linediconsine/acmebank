# This file is used by Rack-based servers to start the application.

require_relative "config/environment"

# Everything (pages, API, health check and files) lives under this prefix, so the
# app can share a domain with others. Anything outside it is a 404.
map Rails.application.config.relative_url_root do
  run Rails.application
end

Rails.application.load_server
