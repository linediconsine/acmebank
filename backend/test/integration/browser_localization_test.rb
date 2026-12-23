require "test_helper"

class BrowserLocalizationTest < ActionDispatch::IntegrationTest
  setup do
    @spanish = { "Accept-Language" => "es-MX,es;q=0.9" }
  end

  test "Spanish authentication pages and validation errors are translated" do
    get "/login", headers: @spanish
    assert_select "html[lang=es]"
    assert_select "title", "Iniciar sesión"
    assert_select "label", text: "Correo electrónico (obligatorio)"
    post "/login", params: { email: "missing@example.com", password: "wrong" }, headers: @spanish
    assert_select "[role=alert]", "Correo electrónico o contraseña incorrectos"

    get "/register", headers: @spanish
    assert_select "h1", "Crear una cuenta"
    assert_select "#visibility-hint", /Tu apodo es público/
    post "/register", params: { email: "invalid", password: "short", nickname: "x" }, headers: @spanish
    assert_response :unprocessable_entity
    assert_select "[role=alert]", /Correo electrónico no es válido/
    assert_select "[role=alert]", /Contraseña es demasiado corto/
    assert_select "[role=alert]", /Apodo es demasiado corto/
    assert_no_match(/translation missing/i, response.body)
  end

  test "saved preference controls game shell and welcome page" do
    user = create_user(email: "spanish@example.com", language: "es")
    cookies[:hanoi_token] = JwtToken.issue(user)
    get "/games", headers: { "Accept-Language" => "en" }
    assert_select "html[lang=es]"
    assert_select "title", "Juegos"
    assert_select "h1", "Torres de Hanói"
    assert_select 'form[action="/logout"] button', "Cerrar sesión"
    assert_select "#game-root", /Cargando tu juego/
    get "/welcome", headers: { "Accept-Language" => "en" }
    assert_select "h1", "Sesión iniciada"
    assert_match(/spanish@example.com/, response.body)
  end

  test "redirect notices use the language of their destination" do
    user = create_user(email: "logout@example.com", language: "en")
    cookies[:hanoi_token] = JwtToken.issue(user)
    post "/logout", headers: @spanish
    assert_redirected_to "/login"
    get "/login", headers: @spanish
    assert_select "[role=status]", "Cerraste sesión."

    post "/register", params: { email: "new@example.com", password: "a secure password", nickname: "Nueva" }, headers: @spanish
    assert_redirected_to "/login"
    get "/login", headers: @spanish
    assert_select "[role=status]", "Cuenta creada. Inicia sesión."
  end

  test "sign in and preference changes use the current account and sign out returns to browser language" do
    create_user(email: "switch@example.com", language: "en")
    post "/login", params: { email: "switch@example.com", password: "a secure password" }, headers: @spanish
    assert_redirected_to "/games"
    get "/games", headers: @spanish
    assert_select "html[lang=en]"
    assert_select "h1", "Tower of Hanoi"

    patch "/settings", params: { language: "es" }, headers: { "Accept-Language" => "en" }
    assert_redirected_to "/settings"
    get "/settings", headers: { "Accept-Language" => "en" }
    assert_select "html[lang=es]"
    assert_select "[role=status]", "Idioma guardado."

    post "/logout", headers: { "Accept-Language" => "en" }
    get "/login", headers: { "Accept-Language" => "en" }
    assert_select "html[lang=en]"
    assert_select "[role=status]", "You have signed out."
  end
end
