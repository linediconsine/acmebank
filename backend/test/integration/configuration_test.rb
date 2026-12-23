require "test_helper"
require "open3"
require "rbconfig"

class ConfigurationTest < ActiveSupport::TestCase
  test "development and test database configuration does not require DATABASE_URL" do
    %w[development test].each do |environment|
      output, error, status = database_config_with(environment)
      assert status.success?, error
      assert_equal "sqlite3", output.strip
    end
  end

  test "production database configuration requires DATABASE_URL" do
    _output, error, status = database_config_with("production")
    assert_not status.success?
    assert_includes error, 'key not found: "DATABASE_URL"'
  end

  test "production uses the configured PostgreSQL database" do
    output, error, status = database_config_with("production", "postgresql://localhost/hanoi_test")
    assert status.success?, error
    assert_equal "postgresql", output.strip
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

  private

  def database_config_with(environment, url = nil)
    Open3.capture3(
      { "DATABASE_URL" => url, "RAILS_ENV" => environment, "RACK_ENV" => environment,
        "JWT_SECRET" => "x" * 32, "SECRET_KEY_BASE" => "x" * 64 },
      RbConfig.ruby, Rails.root.join("bin/rails").to_s,
      "runner", "puts ActiveRecord::Base.configurations.configs_for(env_name: Rails.env).first.adapter",
      chdir: Rails.root.to_s
    )
  end

  def boot_with(value)
    Open3.capture3({ "HANOI_DISKS" => value, "RAILS_ENV" => "test" },
      RbConfig.ruby, Rails.root.join("bin/rails").to_s,
      "runner", "puts Rails.configuration.x.hanoi_disks", chdir: Rails.root.to_s)
  end
end
