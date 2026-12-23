require "test_helper"
require "minitest/mock"

class ErrorLocalizationTest < ActionDispatch::IntegrationTest
  setup do
    @previous_exceptions = Rails.application.env_config["action_dispatch.show_exceptions"]
    @previous_detailed = Rails.application.env_config["action_dispatch.show_detailed_exceptions"]
    Rails.application.env_config["action_dispatch.show_exceptions"] = :all
    Rails.application.env_config["action_dispatch.show_detailed_exceptions"] = false
  end

  teardown do
    Rails.application.env_config["action_dispatch.show_exceptions"] = @previous_exceptions
    Rails.application.env_config["action_dispatch.show_detailed_exceptions"] = @previous_detailed
  end

  test "missing browser page uses the browser language" do
    get "/missing-page", headers: { "Accept-Language" => "es-CO", "Accept" => "text/html" }
    assert_response :not_found
    assert_select "html[lang=es]"
    assert_select "h1", "La página que buscas no existe."
  end

  test "missing browser page uses the signed-in user's preference" do
    user = User.create!(email: "errors@example.com", password: "a secure password", language: "en")
    cookies[:hanoi_token] = JwtToken.issue(user)
    get "/missing-page", headers: { "Accept-Language" => "es-MX", "Accept" => "text/html" }
    assert_response :not_found
    assert_select "html[lang=en]"
    assert_select "h1", "The page you were looking for doesn't exist."
  end

  test "database failures use the bilingual fallback without exposing exception details" do
    cookies[:hanoi_token] = "present"
    JwtToken.stub(:user, ->(_token) { raise ActiveRecord::ConnectionNotEstablished, "private database details" }) do
      get "/missing-page", headers: { "Accept-Language" => "es", "Accept" => "text/html" }
    end
    assert_response :not_found
    assert_select "h1", "The page you were looking for doesn't exist."
    assert_select 'h1[lang="es"]', "La página que buscas no existe."
    assert_no_match(/private database details/, response.body)
  end

  test "non-HTML framework errors retain the JSON response" do
    get "/api/missing", headers: { "Accept" => "application/json", "Accept-Language" => "es" }
    assert_response :not_found
    assert_match(/application\/json/, response.media_type)
    assert_equal({ "status" => 404, "error" => "Not Found" }, response.parsed_body)
  end

  test "an unavailable error template uses the bilingual fallback" do
    missing_template = ->(_action) { raise ActionView::MissingTemplate.new([], "show", [], false, {}) }
    ErrorsController.stub(:action, missing_template) do
      get "/missing-page", headers: { "Accept" => "text/html" }
    end
    assert_response :not_found
    assert_select "h1", "The page you were looking for doesn't exist."
    assert_select 'h1[lang="es"]', "La página que buscas no existe."
  end

  test "server errors retain their status and do not expose exception details" do
    user = User.create!(email: "failure@example.com", password: "a secure password", language: "es")
    cookies[:hanoi_token] = JwtToken.issue(user)
    calls = 0
    lookup = lambda do |_token|
      calls += 1
      raise "private failure details" if calls == 1
      user
    end
    JwtToken.stub(:user, lookup) { get "/games", headers: { "Accept" => "text/html" } }
    assert_response :internal_server_error
    assert_select "html[lang=es]"
    assert_select "h1", "Algo salió mal."
    assert_no_match(/private failure details/, response.body)
  end

  test "rejected requests retain their status and language" do
    previous = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    post "/login", headers: { "Accept" => "text/html", "Accept-Language" => "es" }
    assert_response :unprocessable_entity
    assert_select "html[lang=es]"
    assert_select "h1", "El cambio solicitado fue rechazado."
  ensure
    ActionController::Base.allow_forgery_protection = previous
  end

  test "static error pages contain bilingual messages" do
    %w[404 406 422 500 406-unsupported-browser].each do |name|
      page = Nokogiri::HTML(File.read(Rails.public_path.join("#{name}.html")))
      assert page.at_css("html[lang=en] h1"), name
      assert page.at_css("h1[lang=es]"), name
    end
  end
end
