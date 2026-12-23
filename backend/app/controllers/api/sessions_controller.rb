module Api
  class SessionsController < ActionController::API
    def create
      email = params[:email]
      password = params[:password]
      user = User.authenticate_by(email: email, password: password) if email.is_a?(String) && password.is_a?(String)
      if user
        render json: { token: JwtToken.issue(user), expires_in: JwtToken::LIFETIME.to_i }
      else
        render json: { error: "Invalid email or password" }, status: :unauthorized
      end
    end
  end
end
