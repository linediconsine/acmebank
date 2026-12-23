require "test_helper"
require "minitest/mock"
require "yaml"

class GameTranslationsTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(email: "translations@example.com", password: "a secure password", language: "es")
    cookies[:hanoi_token] = JwtToken.issue(@user)
  end

  test "game bootstrap follows the resolved language" do
    get "/games", headers: { "Accept-Language" => "en" }
    assert_response :success
    root = css_select("#game-root").first
    assert_equal "es", root["data-locale"]
    assert_equal "Movimiento no válido", JSON.parse(root["data-translations"])["invalid_move"]
  end

  test "game translation values are escaped in HTML attributes" do
    original = I18n.t("game_ui.invalid_move", locale: :es)
    I18n.backend.store_translations(:es, game_ui: { invalid_move: '"><script>alert(1)</script>' })
    get "/games"
    assert_select "#game-root script", count: 0
    root = css_select("#game-root").first
    assert_equal '"><script>alert(1)</script>', JSON.parse(root["data-translations"])["invalid_move"]
  ensure
    I18n.backend.store_translations(:es, game_ui: { invalid_move: original })
  end

  test "a missing Spanish game translation falls back to readable English" do
    translate = lambda do |_key, locale:, **_options|
      locale.to_sym == :en ? { example: "Readable English" } : {}
    end
    I18n.with_locale(:es) do
      I18n.stub(:t, translate) do
        assert_equal "Readable English", ApplicationController.helpers.game_translations[:example]
      end
    end
  end

  test "English and Spanish app catalogs have matching keys and interpolation placeholders" do
    english = YAML.safe_load_file(Rails.root.join("config/locales/en.yml")).fetch("en")
    spanish = YAML.safe_load_file(Rails.root.join("config/locales/es.yml")).fetch("es")
    %w[app navigation browser_errors sessions registrations games game_ui settings].each do |section|
      assert_equal english.fetch(section).keys.sort, spanish.fetch(section).keys.sort
      english.fetch(section).each do |key, value|
        assert_equal value.scan(/%\{[^}]+\}/).sort, spanish.fetch(section).fetch(key).scan(/%\{[^}]+\}/).sort,
          "#{section}.#{key}"
      end
    end
  end
end
