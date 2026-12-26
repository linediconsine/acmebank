Rails.application.config.session_store :cookie_store,
  key: "_acmebank_session",
  same_site: :strict,
  httponly: true
