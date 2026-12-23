module Api
  class LeaderboardController < BaseController
    def show
      page = params.fetch(:page, "1")
      unless page.is_a?(String) && page.match?(/\A[1-9]\d{0,5}\z/)
        return render json: { error: "Invalid page" }, status: :unprocessable_entity
      end

      render json: Leaderboard.new(page.to_i)
    end
  end
end
