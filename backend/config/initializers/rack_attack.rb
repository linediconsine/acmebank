class Rack::Attack
  self.cache.store = ActiveSupport::Cache::MemoryStore.new

  throttle("api/ip", limit: 120, period: 1.minute) do |request|
    request.ip if request.path.start_with?("/api/")
  end

  throttle("authentication/ip", limit: 20, period: 1.minute) do |request|
    request.ip if request.post? && ["/api/login", "/api/register", "/login", "/register"].include?(request.path)
  end

  self.throttled_responder = lambda do |_request|
    [429, { "content-type" => "application/json", "retry-after" => "60" }, ['{"error":"Too many requests"}']]
  end
end
