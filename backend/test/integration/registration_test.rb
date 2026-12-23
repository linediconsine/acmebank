require "test_helper"

class RegistrationTest < ActionDispatch::IntegrationTest
  test "registers a normalized user with a hashed password, visible by default" do
    assert_difference "User.count", 1 do
      post "/api/register", as: :json,
        params: { email: "  Player@Example.com ", password: "a secure password", nickname: " Ana " }
    end
    assert_response :created
    assert_equal({ "id" => User.last.id, "email" => "player@example.com", "nickname" => "Ana", "leaderboard_visible" => true },
      response.parsed_body)
    assert_not response.body.include?("password")
    assert User.last.authenticate("a secure password")
    assert_not_equal "a secure password", User.last.password_digest
  end

  test "players can opt out of the leaderboard while registering" do
    post "/api/register", as: :json,
      params: { email: "quiet@example.com", password: "a secure password", nickname: "Quiet", leaderboard_visible: false }
    assert_response :created
    assert_not User.last.leaderboard_visible
  end

  test "rejects duplicate and invalid credentials and nicknames" do
    create_user(email: "player@example.com", nickname: "Ana")
    valid = { email: "new@example.com", password: "another password", nickname: "New player" }
    invalid = [
      { email: "PLAYER@example.com" }, { nickname: "ana" }, { nickname: "a@b.com" }, { nickname: "" },
      { nickname: nil }, { email: "bad", password: "short" }, { email: [] }, { leaderboard_visible: "no" }
    ]

    assert_no_difference "User.count" do
      invalid.each do |change|
        post "/api/register", params: valid.merge(change), as: :json
        assert_response :unprocessable_entity, change.inspect
      end
    end
  end
end
