module Api
  class RegistrationsController < ActionController::API
    def create
      email = params[:email]
      password = params[:password]
      unless email.is_a?(String) && password.is_a?(String)
        return render json: { error: "Email and password are required" }, status: :unprocessable_entity
      end

      user = User.new(email: email, password: password)
      if user.save
        render json: { id: user.id, email: user.email }, status: :created
      else
        render json: { errors: user.errors.full_messages }, status: :unprocessable_entity
      end
    rescue ActiveRecord::RecordNotUnique
      render json: { error: "Email has already been taken" }, status: :unprocessable_entity
    end
  end
end
