require "test_helper"
require "yaml"

class GameTranslationsTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user(email: "translations@example.com", language: "es")
    cookies[:hanoi_token] = JwtToken.issue(@user)
  end

  test "game bootstrap follows the resolved language" do
    get "/", headers: { "Accept-Language" => "en" }
    assert_response :success
    root = css_select("#game-root").first
    assert_equal "es", root["data-locale"]
    assert_nil root["data-translations"]
  end

  test "English and Spanish Rails catalogs have matching keys and interpolation placeholders" do
    english = YAML.safe_load_file(Rails.root.join("config/locales/en.yml")).fetch("en")
    spanish = YAML.safe_load_file(Rails.root.join("config/locales/es.yml")).fetch("es")
    %w[app navigation browser_errors sessions registrations games settings leaderboard].each do |section|
      assert_equal english.fetch(section).keys.sort, spanish.fetch(section).keys.sort
      english.fetch(section).each do |key, value|
        assert_equal value.scan(/%\{[^}]+\}/).sort, spanish.fetch(section).fetch(key).scan(/%\{[^}]+\}/).sort,
          "#{section}.#{key}"
      end
    end
  end
end
