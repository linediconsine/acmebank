require "test_helper"

class HealthAndThrottleTest < ActionDispatch::IntegrationTest
  setup { Rack::Attack.cache.store.clear }
  teardown { Rack::Attack.cache.store.clear }

  test "health is public and game API is protected" do
    get "/health"
    assert_response :success
    get "/api/now"
    assert_response :unauthorized
  end

  test "authentication requests are throttled" do
    20.times do |attempt|
      post "/api/login", params: { email: "missing#{attempt}@example.com", password: "wrong" }, as: :json
      assert_response :unauthorized
    end
    post "/api/login", params: { email: "another@example.com", password: "wrong" }, as: :json
    assert_response :too_many_requests
    assert_equal "Too many requests", response.parsed_body["error"]
  end

  test "a format suffix does not avoid the authentication limit" do
    %w[/api/login.json /login.html /register.html].each do |path|
      Rack::Attack.cache.store.clear
      20.times do |attempt|
        post path, params: { email: "missing#{attempt}@example.com", password: "wrong" }
        assert_not_equal 429, response.status, path
      end
      post path, params: { email: "another@example.com", password: "wrong" }
      assert_response :too_many_requests, path
    end
  end

  test "login attempts for one email are limited across IPs and login paths" do
    5.times do |attempt|
      post "/api/login", params: { email: " Victim@Example.com", password: "wrong" }, as: :json,
        headers: { "REMOTE_ADDR" => "203.0.113.#{attempt + 1}" }
      assert_response :unauthorized
    end
    post "/login.html", params: { email: "victim@example.com", password: "wrong" },
      headers: { "REMOTE_ADDR" => "203.0.113.50" }
    assert_response :too_many_requests

    post "/api/login", params: { email: "other@example.com", password: "wrong" }, as: :json,
      headers: { "REMOTE_ADDR" => "203.0.113.50" }
    assert_response :unauthorized
  end

  test "API traffic is throttled" do
    120.times { get "/api/now" }
    assert_response :unauthorized
    get "/api/now"
    assert_response :too_many_requests
  end

  test "health checks share the API limit" do
    120.times { get "/api/now" }
    get "/api/health"
    assert_response :too_many_requests
  end
end
