class Rack::Attack
  self.cache.store = ActiveSupport::Cache::MemoryStore.new

  api_limit = Integer(ENV.fetch("RACK_ATTACK_API_LIMIT", "120"))
  authentication_limit = Integer(ENV.fetch("RACK_ATTACK_AUTHENTICATION_LIMIT", "20"))

  throttle("api/ip", limit: api_limit, period: 1.minute) do |request|
    request.ip if request.path_info.start_with?("/api/")
  end

  throttle("authentication/ip", limit: authentication_limit, period: 1.minute) do |request|
    request.ip if request.post? && ["/api/login", "/api/register", "/login", "/register"].include?(request.path_info)
  end

  self.throttled_responder = lambda do |_request|
    [429, { "content-type" => "application/json", "retry-after" => "60" }, ['{"error":"Too many requests"}']]
  end
end
