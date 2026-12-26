class SessionsController < ApplicationController
  before_action :configure_session_cookie
  before_action :require_browser_login, only: :welcome

  def new
  end

  def create
    email = params[:email]
    password = params[:password]
    user = User.authenticate_by(email: email, password: password) if email.is_a?(String) && password.is_a?(String)
    if user
      reset_session
      BrowserSession.start(session, user)
      redirect_to games_path
    else
      flash.now[:alert] = t("sessions.invalid_credentials")
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    reset_session
    redirect_to login_path, flash: { notice_key: "sessions.signed_out" }
  end

  def welcome
  end

  def oauth_unavailable
    redirect_to login_path, flash: { alert_key: "sessions.google_failed" }
  end

  private

  def configure_session_cookie
    request.session_options[:secure] =
      Rails.env.production? && ENV.fetch("RAILS_FORCE_SSL", "true") == "true"
  end
end
