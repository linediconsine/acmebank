class ApplicationController < ActionController::Base
  protect_from_forgery with: :exception

  private

  def require_browser_login
    @user = JwtToken.user(cookies[:hanoi_token]) if cookies[:hanoi_token].present?
    redirect_to login_path, alert: "Please sign in" unless @user
  end
end
