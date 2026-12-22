module Api
  class GamesController < BaseController
    def create
      if request.query_parameters.present? || request.request_parameters.except("authenticity_token").present?
        return render json: { error: "New games do not accept parameters" }, status: :unprocessable_entity
      end

      game = Game.start_for!(@current_user, Rails.configuration.x.hanoi_disks)
      render json: game.board, status: :created
    end

    def show
      game = Game.find_by(user_id: @current_user.id)
      if game
        render json: game.board
      else
        render json: { error: "Game not found" }, status: :not_found
      end
    end

    def move
      match = params[:move].match(/\A([1-9]\d*)-to-([ABC])\z/)
      return render json: { error: "Invalid move" }, status: :unprocessable_entity unless match

      game = Game.move_for!(@current_user, match[1].to_i, match[2])
      render json: game.board
    rescue Game::InvalidMove
      render json: { error: "Invalid move" }, status: :unprocessable_entity
    rescue ActiveRecord::RecordNotFound
      render json: { error: "Game not found" }, status: :not_found
    end

    def solve
      game = Game.find_by(user_id: @current_user.id)
      return render json: { error: "Game not found" }, status: :not_found unless game

      result = HanoiSolver.new(game.positions).solve
      render json: { complete: result.distance.zero?, next_move: result.move }
    end
  end
end
