require "test_helper"
require "minitest/mock"

class BrowserLoginTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(email: "user@example.com", password: "a secure password")
  end

  test "renders an accessible login and sets an http-only cookie" do
    get "/login"
    assert_response :success
    assert_select "input[type=email][autocomplete=username][required]"
    assert_select "input[type=password][autocomplete=current-password][required]"
    post "/login", params: { email: @user.email, password: "a secure password" }
    assert_redirected_to "/welcome"
    assert_match(/hanoi_token=.*HttpOnly/i, Array(response.headers["Set-Cookie"]).join("\n"))
    get "/api/now"
    assert_response :not_found
  end

  test "does not sign in with invalid credentials" do
    post "/login", params: { email: @user.email, password: "wrong" }
    assert_response :unprocessable_entity
    assert_select "[role=alert]", text: "Invalid email or password"
    get "/api/now"
    assert_response :unauthorized
  end

  test "cookie-authenticated mutations require a csrf token" do
    previous = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    get "/login"
    token = css_select("input[name=authenticity_token]").first["value"]
    post "/login", params: { email: @user.email, password: "a secure password", authenticity_token: token }
    assert_redirected_to "/welcome"

    post "/api/newGame"
    assert_response :unprocessable_entity
    assert_nil @user.reload.game

    get "/login"
    token = css_select("meta[name=csrf-token]").first["content"]
    post "/api/newGame", headers: { "X-CSRF-Token" => token }
    assert_response :created
    assert @user.reload.game
  ensure
    ActionController::Base.allow_forgery_protection = previous
  end

  test "production browser login sets secure cookie" do
    Rails.env.stub(:production?, true) do
      https!
      post "/login", params: { email: @user.email, password: "a secure password" }
      cookie = Array(response.headers["Set-Cookie"]).find { |value| value.start_with?("hanoi_token=") }
      assert_match(/;\s*secure/i, cookie)
      assert_match(/;\s*httponly/i, cookie)
      assert_match(/samesite=strict/i, cookie)
    end
  end
end
