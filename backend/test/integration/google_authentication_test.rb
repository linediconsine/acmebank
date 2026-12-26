require "test_helper"

class GoogleAuthenticationTest < ActionDispatch::IntegrationTest
  setup do
    @previous = Rails.application.config.x.google_oauth_enabled
  end

  teardown do
    Rails.application.config.x.google_oauth_enabled = @previous
  end

  def env_for(auth)
    { "omniauth.auth" => auth }
  end

  def google_auth(subject: "google-callback", email: "callback@example.com")
    {
      "uid" => subject,
      "info" => { "email" => email, "email_verified" => true },
      "extra" => { "id_info" => {} }
    }
  end

  test "successful callback creates a browser session" do
    get "/auth/google_oauth2/callback", env: env_for(google_auth)

    assert_redirected_to "/"
    get "/"
    assert_response :success
    assert User.find_by(email: "callback@example.com")
  end

  test "failed or cancelled authentication returns to sign in" do
    get "/auth/failure"

    assert_redirected_to "/login"
    follow_redirect!
    assert_select "[role=alert]", "Google sign-in failed or was cancelled. Please try again."
  end

  test "unverified identity does not create an account or session" do
    auth = google_auth
    auth["info"]["email_verified"] = false

    get "/auth/google_oauth2/callback", env: env_for(auth)

    assert_redirected_to "/login"
    assert_nil User.find_by(email: "callback@example.com")
    get "/"
    assert_redirected_to "/login"
  end

  test "Google button is shown only when configured" do
    Rails.application.config.x.google_oauth_enabled = false
    get "/login"
    assert_select "form.google-sign-in", count: 0

    Rails.application.config.x.google_oauth_enabled = true
    get "/login"
    assert_select 'form.google-sign-in[action="/auth/google_oauth2"][method="post"]', 1
    assert_select "button", "Continue with Google"
  end

  test "content security policy permits the Google authorization redirect" do
    get "/login"

    directive = response.headers["Content-Security-Policy"][/form-action[^;]+/]
    assert_equal "form-action 'self' https://accounts.google.com", directive
  end

  test "session cookie permits a safe cross-site callback" do
    get "/login"

    cookie = response.headers["Set-Cookie"]
    assert_match(/samesite=lax/i, cookie)
    assert_no_match(/samesite=strict/i, cookie)
  end
end
