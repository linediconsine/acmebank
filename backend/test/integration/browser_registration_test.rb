require "test_helper"

class BrowserRegistrationTest < ActionDispatch::IntegrationTest
  test "sign-in links to registration and a user can create an account" do
    get "/login"
    assert_select "a[href=?]", "/register", text: "Create an account"
    get "/register"
    assert_response :success
    assert_select 'main img[src="/acme-bank-logo.png"][alt="Acme Bank"]'
    assert_select "input[type=email][autocomplete=username][required]"
    assert_select "input[type=password][autocomplete=new-password][required]"

    assert_difference "User.count", 1 do
      post "/register", params: { email: "Player@Example.com", password: "a secure password" }
    end
    assert_redirected_to "/login"
    follow_redirect!
    assert_select "[role=status]", text: "Account created. Please sign in."
    assert User.last.authenticate("a secure password")
  end

  test "registration displays validation errors without exposing passwords" do
    User.create!(email: "player@example.com", password: "a secure password")
    assert_no_difference "User.count" do
      post "/register", params: { email: "player@example.com", password: "short" }
    end
    assert_response :unprocessable_entity
    assert_select "[role=alert]"
    assert_not_includes response.body, 'value="short"'
  end

  test "browser registration requires a csrf token" do
    previous = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    assert_no_difference "User.count" do
      post "/register", params: { email: "player@example.com", password: "a secure password" }
      assert_response :unprocessable_entity
    end
  ensure
    ActionController::Base.allow_forgery_protection = previous
  end
end
