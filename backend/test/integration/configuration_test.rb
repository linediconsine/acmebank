require "test_helper"
require "open3"
require "rbconfig"

class ConfigurationTest < ActiveSupport::TestCase
  test "development and test database configuration does not require DATABASE_URL" do
    %w[development test].each do |environment|
      output, error, status = database_config_with(environment)
      assert status.success?, error
      assert_equal "sqlite3", output.strip.split("|").first
    end
  end

  test "production uses PostgreSQL settings without DATABASE_URL" do
    output, error, status = database_config_with(
      "production", nil,
      "POSTGRES_HOST" => "postgres.internal",
      "POSTGRES_DB" => "acmebank",
      "POSTGRES_USER" => "acmebank",
      "POSTGRES_PASSWORD" => "test-password"
    )
    assert status.success?, error
    assert_equal "postgresql|postgres.internal|acmebank|acmebank", output.strip
  end

  test "production uses the configured PostgreSQL database" do
    output, error, status = database_config_with("production", "postgresql://localhost/hanoi_test")
    assert status.success?, error
    assert_equal "postgresql|localhost|hanoi_test|acmebank", output.strip
  end

  test "disk setting defaults and accepts boundaries" do
    { nil => "3", "1" => "1", "64" => "64" }.each do |value, expected|
      output, error, status = boot_with(value)
      assert status.success?, error
      assert_equal expected, output.strip
    end
  end

  test "invalid disk settings prevent boot" do
    %w[0 65 1.5 invalid].each do |value|
      _output, error, status = boot_with(value)
      assert_not status.success?
      assert_includes error, "HANOI_DISKS must be an integer from 1 to 64"
    end
  end

  test "production requires paired Google OAuth credentials" do
    _output, one_error, one_status = boot_google_oauth(
      "GOOGLE_OAUTH_CLIENT_ID" => "client-id"
    )
    assert_not one_status.success?
    assert_includes one_error, "must be configured together"

    output, error, status = boot_google_oauth(
      "GOOGLE_OAUTH_CLIENT_ID" => "client-id",
      "GOOGLE_OAUTH_CLIENT_SECRET" => "client-secret"
    )
    assert status.success?, error
    assert_equal "true", output.strip
  end

  private

  def database_config_with(environment, url = nil, extra_env = {})
    Open3.capture3(
      { "DATABASE_URL" => url, "RAILS_ENV" => environment, "RACK_ENV" => environment,
        "JWT_SECRET" => "x" * 32, "SECRET_KEY_BASE" => "x" * 64 }.merge(extra_env),
      RbConfig.ruby, Rails.root.join("bin/rails").to_s,
      "runner",
      "config = ActiveRecord::Base.configurations.configs_for(env_name: Rails.env).first.configuration_hash; " \
        "puts [config[:adapter], config[:host], config[:database], config[:username]].compact.join('|')",
      chdir: Rails.root.to_s
    )
  end

  def boot_with(value)
    Open3.capture3({ "HANOI_DISKS" => value, "RAILS_ENV" => "test" },
      RbConfig.ruby, Rails.root.join("bin/rails").to_s,
      "runner", "puts Rails.configuration.x.hanoi_disks", chdir: Rails.root.to_s)
  end

  def boot_google_oauth(extra_env)
    Open3.capture3(
      {
        "RAILS_ENV" => "production",
        "JWT_SECRET" => "x" * 32,
        "SECRET_KEY_BASE" => "x" * 64,
        "POSTGRES_HOST" => "postgres.internal",
        "POSTGRES_PASSWORD" => "password",
        "GOOGLE_OAUTH_CLIENT_ID" => nil,
        "GOOGLE_OAUTH_CLIENT_SECRET" => nil
      }.merge(extra_env),
      RbConfig.ruby,
      Rails.root.join("bin/rails").to_s,
      "runner",
      "puts Rails.configuration.x.google_oauth_enabled",
      chdir: Rails.root.to_s
    )
  end
end
