module Api
  class GamesController < BaseController
    rescue_from Game::Conflict do |error|
      render json: { error: error.message }, status: :conflict
    end
    rescue_from ActiveRecord::RecordNotFound do
      render json: { error: "Game not found" }, status: :not_found
    end

    def create
      if request.query_parameters.present? || request.request_parameters.except("authenticity_token").present?
        return render json: { error: "New games do not accept parameters" }, status: :unprocessable_entity
      end

      game = Game.restart_for!(@current_user, starting_disks)
      render json: game.board, status: :created
    end

    def show
      render json: Game.current_for!(@current_user, starting_disks).board
    end

    def continue
      unless params[:round].match?(/\A[1-9]\d{0,8}\z/)
        return render json: { error: "Invalid round" }, status: :unprocessable_entity
      end

      render json: Game.continue_for!(@current_user, params[:round].to_i).board
    end

    def move
      match = params[:move].match(/\A([1-9]\d*)-to-([ABC])\z/)
      return render json: { error: "Invalid move" }, status: :unprocessable_entity unless match

      game = Game.move_for!(@current_user, match[1].to_i, match[2])
      render json: game.board
    rescue Game::InvalidMove
      render json: { error: "Invalid move" }, status: :unprocessable_entity
    end

    def solve
      game = Game.find_by!(user_id: @current_user.id)
      result = HanoiSolver.new(game.positions).solve
      render json: { complete: result.distance.zero?, next_move: result.move }
    end

    private

    def starting_disks
      Rails.configuration.x.hanoi_disks
    end
  end
end
