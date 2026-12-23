secret = ENV["JWT_SECRET"]

if Rails.env.production?
  raise "JWT_SECRET must be at least 32 bytes in production" if secret.nil? || secret.bytesize < 32
else
  secret = Rails.application.secret_key_base if secret.nil? || secret.empty?
end

Rails.application.config.x.jwt_secret = secret
