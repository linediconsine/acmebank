require "test_helper"

class GameCreationTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user(email: "user@example.com")
    @other = create_user(email: "other@example.com")
    @headers = { "Authorization" => "Bearer #{JwtToken.issue(@user)}" }
    @previous_size = Rails.configuration.x.hanoi_disks
    Rails.configuration.x.hanoi_disks = 3
    Rails.configuration.x.scramble_boards = false
  end

  teardown do
    Rails.configuration.x.hanoi_disks = @previous_size
    Rails.configuration.x.scramble_boards = true
  end

  test "creates and replaces one game per user" do
    start_game(@other, 2)
    post "/api/newGame", headers: @headers, as: :json
    assert_response :created
    assert_equal({ "A" => [3, 2, 1], "B" => [], "C" => [] }, response.parsed_body["rods"])
    game_id = @user.reload.game.id
    @user.game.update!(positions: "BAA", move_count: "1")
    post "/api/newGame", headers: @headers, as: :json
    assert_response :created
    assert_equal game_id, @user.reload.game.id
    assert_equal "0", response.parsed_body["move_count"]
    assert_equal "AA", @other.reload.game.positions
  end

  test "viewing the current board creates a game only when there is none" do
    get "/api/now", headers: @headers
    assert_response :success
    assert_equal({ "A" => [3, 2, 1], "B" => [], "C" => [] }, response.parsed_body["rods"])
    game = @user.reload.game
    game.update!(positions: "BAA", move_count: "1")

    get "/api/now", headers: @headers
    assert_equal "1", response.parsed_body["move_count"]
    assert_equal [game.id], Game.where(user: @user).ids
  end

  test "rejects a user-supplied count without changing the existing game" do
    game = start_game(@user, 3)
    post "/api/newGame", params: { disks: 64 }, headers: @headers, as: :json
    assert_response :unprocessable_entity
    assert_equal game.attributes, game.reload.attributes
  end

  test "the configured count only applies to the first game" do
    start_game(@user, 3)
    Rails.configuration.x.hanoi_disks = 64
    get "/api/now", headers: @headers
    assert_response :success
    assert_equal 3, response.parsed_body["disk_count"]
    post "/api/newGame", headers: @headers, as: :json
    assert_response :created
    assert_equal 3, response.parsed_body["disk_count"]
  end
end
