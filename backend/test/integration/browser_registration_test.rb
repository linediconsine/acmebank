require "test_helper"

class BrowserRegistrationTest < ActionDispatch::IntegrationTest
  test "sign-in links to registration and a user can create an account" do
    get "/login"
    assert_select "a[href=?]", "/register", text: "Create an account"
    get "/register"
    assert_response :success
    assert_select 'main img[src="/games/acme-bank-logo.png"][alt="Acme Bank"]'
    assert_select "input[type=email][autocomplete=username][required]"
    assert_select "input[type=password][autocomplete=new-password][required]"
    assert_select "input[name=nickname][autocomplete=nickname][required][aria-describedby=nickname-hint]"
    assert_select "input[type=checkbox][name=leaderboard_visible][checked]"
    assert_select "#visibility-hint", /Your nickname is public/

    assert_difference "User.count", 1 do
      post "/register", params: { email: "Player@Example.com", password: "a secure password", nickname: "Ana" }
    end
    assert_redirected_to "/login"
    follow_redirect!
    assert_select "[role=status]", text: "Account created. Please sign in."
    assert User.last.authenticate("a secure password")
    assert User.last.leaderboard_visible
  end

  test "registration honours the leaderboard opt-out" do
    post "/register", params: { email: "quiet@example.com", password: "a secure password", nickname: "Quiet", leaderboard_visible: "0" }
    assert_redirected_to "/login"
    assert_not User.last.leaderboard_visible
  end

  test "registration displays validation errors without exposing passwords" do
    create_user(email: "player@example.com", nickname: "Ana")
    assert_no_difference "User.count" do
      post "/register", params: { email: "player@example.com", password: "short", nickname: "ANA", leaderboard_visible: "0" }
    end
    assert_response :unprocessable_entity
    assert_select "[role=alert]", /Nickname has already been taken/
    assert_select "input[name=nickname][value=ANA]"
    assert_select "input[type=checkbox][name=leaderboard_visible][checked]", count: 0
    assert_not_includes response.body, 'value="short"'
  end

  test "browser registration requires a csrf token" do
    previous = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    assert_no_difference "User.count" do
      post "/register", params: { email: "player@example.com", password: "a secure password", nickname: "Ana" }
      assert_response :unprocessable_entity
    end
  ensure
    ActionController::Base.allow_forgery_protection = previous
  end
end
