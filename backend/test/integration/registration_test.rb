require "test_helper"

class RegistrationTest < ActionDispatch::IntegrationTest
  test "registers a normalized user with a hashed password" do
    assert_difference "User.count", 1 do
      post "/api/register", params: { email: "  Player@Example.com ", password: "a secure password" }, as: :json
    end
    assert_response :created
    assert_equal "player@example.com", response.parsed_body["email"]
    assert_not response.body.include?("password")
    assert User.last.authenticate("a secure password")
    assert_not_equal "a secure password", User.last.password_digest
  end

  test "rejects duplicate and invalid credentials" do
    User.create!(email: "player@example.com", password: "a secure password")
    assert_no_difference "User.count" do
      post "/api/register", params: { email: "PLAYER@example.com", password: "another password" }, as: :json
      assert_response :unprocessable_entity
      post "/api/register", params: { email: "bad", password: "short" }, as: :json
      assert_response :unprocessable_entity
      post "/api/register", params: { email: [], password: "another password" }, as: :json
      assert_response :unprocessable_entity
    end
  end
end
