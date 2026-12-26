class OmniauthCallbacksController < ApplicationController
  def google_oauth2
    user = GoogleIdentity.authenticate(request.env["omniauth.auth"])
    if user
      reset_session
      BrowserSession.start(session, user)
      redirect_to games_path
    else
      redirect_to login_path, flash: { alert_key: "sessions.google_failed" }
    end
  end

  def failure
    redirect_to login_path, flash: { alert_key: "sessions.google_failed" }
  end
end
