require "test_helper"

class LocaleResolutionTest < ActionDispatch::IntegrationTest
  test "browser language preferences are negotiated for each request" do
    {
      "es-MX,es;q=0.9,en;q=0.8" => "es",
      "es-CO" => "es",
      "en-US,en;q=0.9" => "en",
      "fr,es;q=0.8,en;q=0.5" => "es",
      "es;q=0.1,en;q=0.9" => "en",
      "es;q=0,en;q=0.5" => "en",
      "es;q=invalid,en;q=0.5" => "en",
      "fr,de" => "en",
      "" => "en"
    }.each do |header, language|
      get "/login", headers: { "Accept-Language" => header }
      assert_response :success
      assert_select "html[lang=?]", language
    end
    get "/login"
    assert_select "html[lang=en]"
  end

  test "the saved account preference overrides the browser and is isolated between requests" do
    user = User.create!(email: "locale@example.com", password: "a secure password", language: "en")
    cookies[:hanoi_token] = JwtToken.issue(user)
    get "/games", headers: { "Accept-Language" => "es-MX" }
    assert_select "html[lang=en]"

    user.update!(language: "es")
    get "/games", headers: { "Accept-Language" => "en-US" }
    assert_select "html[lang=es]"

    post "/logout"
    get "/login", headers: { "Accept-Language" => "en" }
    assert_select "html[lang=en]"
    assert_equal :en, I18n.locale
  end
end
