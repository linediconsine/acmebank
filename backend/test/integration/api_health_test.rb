require "test_helper"
require "minitest/mock"

class ApiHealthTest < ActionDispatch::IntegrationTest
  setup { Rack::Attack.cache.store.clear }
  teardown { Rack::Attack.cache.store.clear }

  test "anyone can read the health report, with or without a valid token" do
    [ {}, { "Authorization" => "Bearer not-a-token" } ].each do |headers|
      get "/api/health", headers: headers

      assert_response :ok
      assert_equal "no-store", response.headers["Cache-Control"]
      report = response.parsed_body
      assert_kind_of Integer, report["uptime_seconds"]
      assert_operator report["uptime_seconds"], :>=, 0
      assert_equal(
        { "status" => "ok", "environment" => "test", "version" => Backend::VERSION, "checks" => { "database" => "ok" } },
        report.except("uptime_seconds")
      )
    end
  end

  test "a database failure returns 503 without its details" do
    failure = ->(*) { raise ActiveRecord::ConnectionNotEstablished, "no route to secret-db-host" }

    ActiveRecord::Base.stub(:with_connection, failure) { get "/api/health" }

    assert_response :service_unavailable
    assert_equal "error", response.parsed_body["status"]
    assert_equal({ "database" => "error" }, response.parsed_body["checks"])
    assert_equal Backend::VERSION, response.parsed_body["version"]
    assert_not_includes response.body, "secret-db-host"
  end
end
