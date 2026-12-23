require "test_helper"

class GameProgressionApiTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user(email: "user@example.com")
    @headers = { "Authorization" => "Bearer #{JwtToken.issue(@user)}" }
    start_game(@user, 1)
  end

  test "finishing returns the award, which survives reload until the player continues" do
    post "/api/move/1-to-C", headers: @headers
    assert_response :success
    result = { "complete" => true, "round" => 1, "points_earned" => 110, "total_score" => "110" }
    assert_equal result, response.parsed_body.slice(*result.keys)

    post "/api/move/1-to-C", headers: @headers
    assert_response :unprocessable_entity
    post "/api/newGame", headers: @headers
    assert_response :conflict

    get "/api/now", headers: @headers
    assert_equal result, response.parsed_body.slice(*result.keys)
  end

  test "continue deals the next level once, even when retried" do
    post "/api/move/1-to-C", headers: @headers

    post "/api/continue/1", headers: @headers
    assert_response :success
    board = response.parsed_body
    assert_equal [ 2, "0", false, 2, nil, "110" ],
      board.values_at("disk_count", "move_count", "complete", "round", "points_earned", "total_score")

    post "/api/continue/1", headers: @headers
    assert_response :success
    assert_equal board, response.parsed_body
  end

  test "continue rejects unfinished, future and malformed rounds" do
    post "/api/continue/1", headers: @headers
    assert_response :conflict
    assert_equal "Finish this game before continuing", response.parsed_body["error"]
    post "/api/continue/2", headers: @headers
    assert_response :conflict
    %w[0 -1 abc 1234567890].each do |round|
      post "/api/continue/#{round}", headers: @headers
      assert_response :unprocessable_entity, round
    end
    assert_equal 1, @user.game.reload.round
  end

  test "continue requires authentication, a CSRF token for cookies, and a game" do
    previous = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true

    post "/api/continue/1", headers: { "Authorization" => "Bearer invalid" }
    assert_response :unauthorized
    post "/api/continue/1"
    assert_response :unprocessable_entity
    cookies[:hanoi_token] = JwtToken.issue(@user)
    post "/api/continue/1"
    assert_response :unprocessable_entity
    @user.game.destroy!
    post "/api/continue/1", headers: @headers
    assert_response :not_found
  ensure
    ActionController::Base.allow_forgery_protection = previous
  end

  test "asking for a solution makes the next move count as five" do
    get "/api/solve", headers: @headers
    assert_response :success
    post "/api/move/1-to-C", headers: @headers
    assert_equal [ "5", 22 ], response.parsed_body.values_at("move_count", "points_earned")
  end

  test "new rounds are scrambled when scrambling is enabled" do
    assert Rails.configuration.x.scramble_boards
    post "/api/newGame", headers: @headers
    assert_response :created
    assert_equal({ "A" => [], "B" => [ 1 ], "C" => [] }, response.parsed_body["rods"])
    assert_equal "1", @user.game.reload.initial_optimal
  end
end
