require "test_helper"

class GameSolverTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user(email: "user@example.com")
    @headers = { "Authorization" => "Bearer #{JwtToken.issue(@user)}" }
  end

  test "returns the next optimal move without changing the game" do
    game = start_game(@user, 3)
    get "/api/solve", headers: @headers
    assert_response :success
    assert_equal({ "disk" => 1, "from" => "A", "to" => "C" }, response.parsed_body["next_move"])
    assert_equal "AAA", game.reload.positions
    assert_equal "0", game.move_count
  end

  test "reports a completed game without a next move" do
    game = start_game(@user, 3)
    game.update!(positions: "CCC")
    get "/api/solve", headers: @headers
    assert_response :success
    assert_equal true, response.parsed_body["complete"]
    assert_nil response.parsed_body["next_move"]
  end

  test "handles a 64 disk game" do
    start_game(@user, 64)
    get "/api/solve", headers: @headers
    assert_response :success
    assert_equal({ "disk" => 1, "from" => "A", "to" => "B" }, response.parsed_body["next_move"])
    assert_operator response.body.bytesize, :<, 200
  end
end
