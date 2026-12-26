require "test_helper"

# The other integration tests use paths relative to the app. These check what
# config.ru actually serves.
class UrlPrefixTest < ActiveSupport::TestCase
  setup do
    app = Rack::Builder.parse_file(Rails.root.join("config.ru").to_s)
    @browser = Rack::MockRequest.new(app)
  end

  test "pages, API, health check and files are served under /games" do
    %w[/games/login /games/register /games/health /games/api/health /games/acme-bank-logo.png /games/icon.svg].each do |path|
      assert_equal 200, get(path).status, path
    end
    assert_equal 401, get("/games/api/now").status
  end

  test "nothing is served outside /games" do
    %w[/ /login /register /api/now /api/health /health /acme-bank-logo.png].each do |path|
      assert_equal 404, get(path).status, path
    end
  end

  test "links, redirects and files on a page keep the prefix" do
    redirect = get("/games")
    assert_equal "http://example.org/games/login", redirect["location"]

    page = Nokogiri::HTML(get("/games/login").body)
    urls = page.css("a[href], link[href], img[src], form[action]").map do |element|
      element["href"] || element["src"] || element["action"]
    end
    assert_operator urls.size, :>, 3
    urls.each { |url| assert url.start_with?("/games/"), url }
  end

  private

  def get(path)
    @browser.get(path, "HTTP_HOST" => "example.org", "HTTP_ACCEPT" => "text/html")
  end
end
