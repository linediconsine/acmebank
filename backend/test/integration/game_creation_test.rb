require "test_helper"

class GameCreationTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(email: "user@example.com", password: "a secure password")
    @other = User.create!(email: "other@example.com", password: "a secure password")
    @headers = { "Authorization" => "Bearer #{JwtToken.issue(@user)}" }
    @previous_size = Rails.configuration.x.hanoi_disks
    Rails.configuration.x.hanoi_disks = 3
  end

  teardown { Rails.configuration.x.hanoi_disks = @previous_size }

  test "creates and replaces one game per user" do
    Game.start_for!(@other, 2)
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
    game = Game.start_for!(@user, 3)
    post "/api/newGame", params: { disks: 64 }, headers: @headers, as: :json
    assert_response :unprocessable_entity
    assert_equal game.attributes, game.reload.attributes
  end

  test "a setting change does not change a saved game" do
    Game.start_for!(@user, 3)
    Rails.configuration.x.hanoi_disks = 64
    get "/api/now", headers: @headers
    assert_response :success
    assert_equal 3, response.parsed_body["disk_count"]
    post "/api/newGame", headers: @headers, as: :json
    assert_response :created
    assert_equal 64, response.parsed_body["disk_count"]
  end
end
