require "test_helper"
require "minitest/mock"

class BrowserLoginTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(email: "user@example.com", password: "a secure password")
  end

  test "renders an accessible login and sets an http-only cookie" do
    get "/login"
    assert_response :success
    assert_select 'main img[src="/acme-bank-logo.png"][alt="Acme Bank"]'
    assert_select "input[type=email][autocomplete=username][required]"
    assert_select "input[type=password][autocomplete=current-password][required]"
    post "/login", params: { email: @user.email, password: "a secure password" }
    assert_redirected_to "/games"
    assert_match(/hanoi_token=.*HttpOnly/i, Array(response.headers["Set-Cookie"]).join("\n"))
    follow_redirect!
    assert_response :success
    assert_select "main h1", "Tower of Hanoi"
    assert_select "#game-root"
    assert_select 'script[type="module"][src="/frontend/game.js"]'
    assert_select 'link[rel="stylesheet"][href="/frontend/game.css"]'
    get "/api/now"
    assert_response :success
  end

  test "does not sign in with invalid credentials" do
    post "/login", params: { email: @user.email, password: "wrong" }
    assert_response :unprocessable_entity
    assert_select "[role=alert]", text: "Invalid email or password"
    get "/api/now"
    assert_response :unauthorized
  end

  test "logout requires csrf and clears the browser cookie without deleting the game" do
    previous = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    get "/login"
    token = css_select("input[name=authenticity_token]").first["value"]
    post "/login", params: { email: @user.email, password: "a secure password", authenticity_token: token }
    follow_redirect!
    assert_select 'form[action="/logout"][method="post"] button', text: "Log out"
    token = css_select('form[action="/logout"] input[name=authenticity_token]').first["value"]
    get "/api/now"
    assert_response :success

    post "/logout"
    assert_response :unprocessable_entity
    get "/api/now"
    assert_response :success

    post "/logout", params: { authenticity_token: token }
    assert_redirected_to "/login"
    assert @user.reload.game
    get "/api/now"
    assert_response :unauthorized
    get "/games"
    assert_redirected_to "/login"
  ensure
    ActionController::Base.allow_forgery_protection = previous
  end

  test "cookie-authenticated mutations require a csrf token" do
    previous = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    get "/login"
    token = css_select("input[name=authenticity_token]").first["value"]
    post "/login", params: { email: @user.email, password: "a secure password", authenticity_token: token }
    assert_redirected_to "/games"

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

  test "games page rejects missing and invalid jwt cookies" do
    get "/games"
    assert_redirected_to "/login"

    cookies[:hanoi_token] = "invalid"
    get "/games"
    assert_redirected_to "/login"

    now = Time.current.to_i
    cookies[:hanoi_token] = JWT.encode(
      { sub: @user.id.to_s, iat: now - 60, exp: now - 1 },
      Rails.configuration.x.jwt_secret, "HS256"
    )
    get "/games"
    assert_redirected_to "/login"
  end

  test "games page provides a csrf token for cookie-authenticated API requests" do
    previous = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    get "/login"
    token = css_select("input[name=authenticity_token]").first["value"]
    post "/login", params: { email: @user.email, password: "a secure password", authenticity_token: token }
    follow_redirect!
    token = css_select("meta[name=csrf-token]").first["content"]
    post "/api/newGame", headers: { "X-CSRF-Token" => token }
    assert_response :created
  ensure
    ActionController::Base.allow_forgery_protection = previous
  end

  test "games page loads vite modules when development mode is enabled" do
    previous = ENV["VITE_DEV_SERVER"]
    ENV["VITE_DEV_SERVER"] = "1"
    Rails.env.stub(:development?, true) do
      post "/login", params: { email: @user.email, password: "a secure password" }
      follow_redirect!
      assert_select 'script[type="module"][src="/@vite/client"]'
      assert_select 'script[type="module"][src="/src/main.jsx"]'
      assert_select 'script[src="/frontend/game.js"]', count: 0
    end
  ensure
    ENV["VITE_DEV_SERVER"] = previous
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
