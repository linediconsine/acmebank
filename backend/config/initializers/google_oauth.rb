client_id = ENV["GOOGLE_OAUTH_CLIENT_ID"]
client_secret = ENV["GOOGLE_OAUTH_CLIENT_SECRET"]

if Rails.env.production? && client_id.present? != client_secret.present?
  raise "GOOGLE_OAUTH_CLIENT_ID and GOOGLE_OAUTH_CLIENT_SECRET must be configured together"
end

Rails.application.config.x.google_oauth_enabled =
  !Rails.env.test? && client_id.present? && client_secret.present?

if Rails.application.config.x.google_oauth_enabled
  Rails.application.config.middleware.use OmniAuth::Builder do
    provider :google_oauth2,
      client_id,
      client_secret,
      scope: "email",
      prompt: "select_account"
  end
end
