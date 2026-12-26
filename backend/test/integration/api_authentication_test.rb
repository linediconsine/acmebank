require "test_helper"

class ApiAuthenticationTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user(email: "user@example.com")
  end

  test "login issues an authenticated token" do
    post "/api/login", params: { email: "USER@example.com", password: "a secure password" }, as: :json
    assert_response :success
    token = response.parsed_body.fetch("token")
    get "/api/now", headers: { "Authorization" => "Bearer #{token}" }
    assert_response :success
  end

  test "invalid credentials produce a generic failure" do
    [ "user@example.com", "missing@example.com" ].each do |email|
      post "/api/login", params: { email: email, password: "incorrect password" }, as: :json
      assert_response :unauthorized
      assert_equal "Invalid email or password", response.parsed_body["error"]
      assert_nil response.parsed_body["token"]
    end
  end

  test "rejects missing malformed expired and forged tokens" do
    now = Time.current.to_i
    expired = JWT.encode({ sub: @user.id.to_s, iat: now - 60, exp: now - 1 }, Rails.configuration.x.jwt_secret, "HS256")
    forged = JWT.encode({ sub: @user.id.to_s, iat: now, exp: now + 60 }, "wrong-secret", "HS256")
    [ nil, "Bearer invalid", "Bearer #{expired}", "Bearer #{forged}" ].each do |authorization|
      headers = authorization ? { "Authorization" => authorization } : {}
      get "/api/now", headers: headers
      assert_response :unauthorized
    end
  end

  test "an authorization header takes precedence over a browser session" do
    sign_in_browser(@user)

    get "/api/now", headers: { "Authorization" => "Bearer invalid" }

    assert_response :unauthorized
  end
end
