module Api
  class BaseController < ActionController::Base
    wrap_parameters false
    protect_from_forgery with: :exception, unless: :bearer_request?
    before_action :authenticate_user!

    private

    def bearer_request?
      request.headers["Authorization"].present?
    end

    def authenticate_user!
      header = request.headers["Authorization"]
      token = if header.present?
        header.match(/\ABearer ([^\s]+)\z/)&.captures&.first
      else
        cookies[:hanoi_token]
      end
      @current_user = JwtToken.user(token) if token.present?
      render json: { error: "Unauthorized" }, status: :unauthorized unless @current_user
    end
  end
end
