class SessionsController < ApplicationController
  before_action :require_browser_login, only: :welcome

  def new
  end

  def create
    email = params[:email]
    password = params[:password]
    user = User.authenticate_by(email: email, password: password) if email.is_a?(String) && password.is_a?(String)
    if user
      reset_session
      cookies[:hanoi_token] = {
        value: JwtToken.issue(user),
        path: cookie_path,
        httponly: true,
        secure: secure_cookie?,
        same_site: :strict,
        expires: JwtToken::LIFETIME.from_now
      }
      redirect_to games_path
    else
      flash.now[:alert] = t("sessions.invalid_credentials")
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    cookies.delete(:hanoi_token, path: cookie_path, secure: secure_cookie?, same_site: :strict)
    reset_session
    redirect_to login_path, flash: { notice_key: "sessions.signed_out" }
  end

  def welcome
  end

  private

  # Keeps the sign-in token from being sent to other apps on the same domain.
  def cookie_path
    request.script_name.presence || "/"
  end

  def secure_cookie?
    Rails.env.production? && ENV.fetch("RAILS_FORCE_SSL", "true") == "true"
  end
end
