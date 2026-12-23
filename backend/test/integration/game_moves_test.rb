require "test_helper"

class GameMovesTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(email: "user@example.com", password: "a secure password")
    @other = User.create!(email: "other@example.com", password: "a secure password")
    @headers = { "Authorization" => "Bearer #{JwtToken.issue(@user)}" }
    @game = Game.start_for!(@user, 3)
    Game.start_for!(@other, 2)
  end

  test "legal moves persist and preserve other users' games" do
    post "/api/move/1-to-B", headers: @headers
    assert_response :success
    assert_equal({ "A" => [3, 2], "B" => [1], "C" => [] }, response.parsed_body["rods"])
    assert_equal "1", response.parsed_body["move_count"]
    get "/api/now", headers: @headers
    assert_equal [1], response.parsed_body["rods"]["B"]
    assert_equal "AA", @other.reload.game.positions
  end

  test "invalid moves leave the board unchanged" do
    %w[2-to-B 4-to-C 1-to-A 1-to-D 0-to-B nonsense].each do |move|
      post "/api/move/#{move}", headers: @headers
      assert_response :unprocessable_entity
      assert_equal "AAA", @game.reload.positions
      assert_equal "0", @game.move_count
    end
    post "/api/move/1-to-B", headers: @headers
    post "/api/move/2-to-B", headers: @headers
    assert_response :unprocessable_entity
    assert_equal "BAA", @game.reload.positions
    assert_equal "1", @game.move_count
  end

  test "move count preserves arbitrary precision" do
    @game.update!(move_count: "18446744073709551615")
    post "/api/move/1-to-B", headers: @headers
    assert_response :success
    assert_equal "18446744073709551616", response.parsed_body["move_count"]
  end

  test "missing game returns not found" do
    @game.destroy!
    post "/api/move/1-to-B", headers: @headers
    assert_response :not_found
  end
end
