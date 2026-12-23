require "test_helper"
require "minitest/mock"

class SettingsTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user(email: "settings@example.com")
    @other = create_user(email: "other@example.com", password: "another secure password", language: "en")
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

  test "players can change their nickname and leave or rejoin the leaderboard" do
    cookies[:hanoi_token] = JwtToken.issue(@user)
    @user.update!(total_score: 330)
    other_nickname = @other.nickname

    patch "/settings/profile", params: { nickname: "Fresh name", leaderboard_visible: "0", user_id: @other.id }
    assert_redirected_to "/settings"
    assert_equal [ "Fresh name", false, 330 ], @user.reload.values_at(:nickname, :leaderboard_visible, :total_score)
    assert_equal [ other_nickname, true ], @other.reload.values_at(:nickname, :leaderboard_visible)
    follow_redirect!
    assert_select "[role=status]", "Profile saved."
    assert_select "input[type=checkbox][name=leaderboard_visible][checked]", count: 0

    patch "/settings/profile", params: { nickname: "Fresh name", leaderboard_visible: "1" }
    assert @user.reload.leaderboard_visible
    assert_equal 330, @user.total_score
  end

  test "invalid profile changes are explained and keep the saved profile" do
    cookies[:hanoi_token] = JwtToken.issue(@user)
    @other.update!(nickname: "Taken")
    original = @user.nickname

    [ "TAKEN", "x", [ "array" ] ].each do |nickname|
      patch "/settings/profile", params: { nickname: nickname, leaderboard_visible: "0" },
        headers: { "Accept-Language" => "es" }
      assert_response :unprocessable_entity, nickname.inspect
      assert_select "[role=alert]", /Apodo/
      assert_equal [ original, true ], @user.reload.values_at(:nickname, :leaderboard_visible)
    end
  end

  test "profile changes require authentication and a csrf token" do
    patch "/settings/profile", params: { nickname: "Intruder" }
    assert_redirected_to "/login"

    previous = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    cookies[:hanoi_token] = JwtToken.issue(@user)
    patch "/settings/profile", params: { nickname: "Intruder" }
    assert_response :unprocessable_entity
    assert_not_equal "Intruder", @user.reload.nickname
  ensure
    ActionController::Base.allow_forgery_protection = previous unless previous.nil?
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
