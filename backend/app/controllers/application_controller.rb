class ApplicationController < ActionController::Base
  protect_from_forgery with: :exception
  around_action :use_request_locale

  private

  def require_browser_login
    @user = current_browser_user
    redirect_to login_path, flash: { alert_key: "navigation.sign_in_required" } unless @user
  end

  def current_browser_user
    return @current_browser_user if defined?(@current_browser_user)

    @current_browser_user = JwtToken.user(cookies[:hanoi_token]) if cookies[:hanoi_token].present?
  end

  def use_request_locale(&action)
    language = LocaleResolver.resolve(
      account_language: current_browser_user&.language,
      accept_language: request.headers["Accept-Language"]
    )
    I18n.with_locale(language, &action)
  end
end
