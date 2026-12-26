class Rack::Attack
  self.cache.store = ActiveSupport::Cache::MemoryStore.new

  api_limit = Integer(ENV.fetch("RACK_ATTACK_API_LIMIT", "120"))
  authentication_limit = Integer(ENV.fetch("RACK_ATTACK_AUTHENTICATION_LIMIT", "20"))
  login_email_limit = Integer(ENV.fetch("RACK_ATTACK_LOGIN_EMAIL_LIMIT", "5"))

  # Rails routes also accept a format suffix, such as /login.html.
  authentication_path = %r{\A/(?:api/)?(?:login|register)(?:\.[^/]*)?\z}
  login_path = %r{\A/(?:api/)?login(?:\.[^/]*)?\z}

  throttle("api/ip", limit: api_limit, period: 1.minute) do |request|
    request.ip if request.path_info.start_with?("/api/")
  end

  throttle("authentication/ip", limit: authentication_limit, period: 1.minute) do |request|
    request.ip if request.post? && request.path_info.match?(authentication_path)
  end

  throttle("login/email", limit: login_email_limit, period: 1.minute) do |request|
    next unless request.post? && request.path_info.match?(login_path)

    email = ActionDispatch::Request.new(request.env).params[:email]
    Digest::SHA256.hexdigest(email.strip.downcase) if email.is_a?(String)
  rescue ActionDispatch::Http::Parameters::ParseError, ActionController::BadRequest
    nil
  end

  self.throttled_responder = lambda do |_request|
    [429, { "content-type" => "application/json", "retry-after" => "60" }, ['{"error":"Too many requests"}']]
  end
end
