module Api
  class RegistrationsController < ActionController::API
    def create
      email, password, nickname = params.values_at(:email, :password, :nickname)
      unless [ email, password, nickname ].all?(String)
        return render json: { error: "Email, password and nickname are required" }, status: :unprocessable_entity
      end

      leaderboard_visible = params.fetch(:leaderboard_visible, true)
      unless [ true, false ].include?(leaderboard_visible)
        return render json: { error: "leaderboard_visible must be true or false" }, status: :unprocessable_entity
      end

      user = User.new(email:, password:, nickname:, leaderboard_visible:)
      if user.save_unique
        render json: user.as_json(only: %i[id email nickname leaderboard_visible]), status: :created
      else
        render json: { errors: user.errors.full_messages }, status: :unprocessable_entity
      end
    end
  end
end
