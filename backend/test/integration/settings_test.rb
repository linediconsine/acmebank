require "test_helper"
require "minitest/mock"

class SettingsTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(email: "settings@example.com", password: "a secure password")
    @other = User.create!(email: "other@example.com", password: "another secure password", language: "en")
  end

  test "settings require authentication" do
    get "/settings"
    assert_redirected_to "/login"
    patch "/settings", params: { language: "es" }
    assert_redirected_to "/login"
    assert_nil @user.reload.language
  end

  test "language changes are saved for the signed-in user only" do
    cookies[:hanoi_token] = JwtToken.issue(@user)
    get "/settings", headers: { "Accept-Language" => "es-MX" }
    assert_select "input[name=language][value=es][checked]"

    patch "/settings", params: { language: "es", user_id: @other.id }
    assert_redirected_to "/settings"
    assert_equal "es", @user.reload.language
    assert_equal "en", @other.reload.language
    follow_redirect!
    assert_select "html[lang=es]"
    assert_select "[role=status]", "Idioma guardado."

    patch "/settings", params: { language: "en" }
    assert_equal "en", @user.reload.language
    follow_redirect!
    assert_select "html[lang=en]"
  end

  test "invalid and failed updates retain the previous preference" do
    @user.update!(language: "en")
    cookies[:hanoi_token] = JwtToken.issue(@user)
    [ "fr", "", nil ].each do |language|
      patch "/settings", params: { language: language }
      assert_response :unprocessable_entity
      assert_select "[role=alert]", /Could not save/
      assert_equal "en", @user.reload.language
    end

    @user.stub(:update, false) do
      User.stub(:find_by, @user) do
        patch "/settings", params: { language: "es" }
        assert_response :unprocessable_entity
        assert_select "[role=alert]", /Could not save/
        assert_equal "en", @user.reload.language
      end
    end
  end

  test "settings updates require a csrf token" do
    previous = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    cookies[:hanoi_token] = JwtToken.issue(@user)
    patch "/settings", params: { language: "es" }
    assert_response :unprocessable_entity
    assert_nil @user.reload.language

    get "/settings"
    token = css_select('form[action="/settings"] input[name=authenticity_token]').first["value"]
    patch "/settings", params: { language: "es", authenticity_token: token }
    assert_redirected_to "/settings"
    assert_equal "es", @user.reload.language
  ensure
    ActionController::Base.allow_forgery_protection = previous
  end
end
