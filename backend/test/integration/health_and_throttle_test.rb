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
    20.times do
      post "/api/login", params: { email: "missing@example.com", password: "wrong" }, as: :json
      assert_response :unauthorized
    end
    post "/api/login", params: { email: "missing@example.com", password: "wrong" }, as: :json
    assert_response :too_many_requests
    assert_equal "Too many requests", response.parsed_body["error"]
  end

  test "API traffic is throttled" do
    120.times { get "/api/now" }
    assert_response :unauthorized
    get "/api/now"
    assert_response :too_many_requests
  end
end
