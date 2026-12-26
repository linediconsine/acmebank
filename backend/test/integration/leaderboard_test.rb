require "test_helper"

class LeaderboardTest < ActionDispatch::IntegrationTest
  setup do
    @viewer = create_user(email: "viewer@example.com", nickname: "Viewer")
    @headers = { "Authorization" => "Bearer #{JwtToken.issue(@viewer)}" }
  end

  test "ranks visible players by exact score, breaking ties by account age" do
    create_user(email: "a@example.com", nickname: "Big", total_score: 2**53)
    create_user(email: "b@example.com", nickname: "Bigger", total_score: 2**53 + 1)
    create_user(email: "c@example.com", nickname: "Tied first", total_score: 90)
    create_user(email: "d@example.com", nickname: "Tied second", total_score: 90)
    create_user(email: "e@example.com", nickname: "Hidden", total_score: 10**15, leaderboard_visible: false)

    get "/api/leaderboard", headers: @headers
    assert_response :success
    assert_equal [ 1, 1 ], response.parsed_body.values_at("page", "total_pages")
    assert_equal [
      { "rank" => 1, "nickname" => "Bigger", "total_score" => "9007199254740993" },
      { "rank" => 2, "nickname" => "Big", "total_score" => "9007199254740992" },
      { "rank" => 3, "nickname" => "Tied first", "total_score" => "90" },
      { "rank" => 4, "nickname" => "Tied second", "total_score" => "90" },
      { "rank" => 5, "nickname" => "Viewer", "total_score" => "0" }
    ], response.parsed_body["entries"]
    assert_not_includes response.body, "@example.com"
  end

  test "returns bounded pages that continue the ranking" do
    12.times { |i| create_user(email: "p#{i}@example.com", nickname: "Player #{i}", total_score: 100 - i) }

    get "/api/leaderboard", headers: @headers
    assert_equal 10, response.parsed_body["entries"].size
    assert_equal 2, response.parsed_body["total_pages"]

    get "/api/leaderboard?page=2", headers: @headers
    assert_equal [ 11, 12, 13 ], response.parsed_body["entries"].map { |entry| entry["rank"] }
    get "/api/leaderboard?page=3", headers: @headers
    assert_empty response.parsed_body["entries"]
  end

  test "rejects invalid page numbers" do
    %w[page=0 page=-1 page=abc page=1234567 page[]=1].each do |query|
      get "/api/leaderboard?#{query}", headers: @headers
      assert_response :unprocessable_entity, query
    end
  end

  test "signed-out visitors get no player data" do
    get "/api/leaderboard"
    assert_response :unauthorized
    assert_not_includes response.body, "Viewer"

    get "/leaderboard"
    assert_redirected_to "/login"
  end

  test "the page shell loads the leaderboard view in the chosen language" do
    cookies[:hanoi_token] = JwtToken.issue(@viewer)
    get "/leaderboard", headers: { "Accept-Language" => "es" }
    assert_response :success
    assert_select "h1", "Clasificación"
    assert_select "nav a[aria-current=page]", "Clasificación"
    root = css_select("#leaderboard-root").first
    assert_equal "es", root["data-locale"]
    assert_nil root["data-translations"]
  end
end
