require "test_helper"
require "open3"
require "rbconfig"

class ConfigurationTest < ActiveSupport::TestCase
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

  def boot_with(value)
    Open3.capture3({ "HANOI_DISKS" => value, "RAILS_ENV" => "test" },
      RbConfig.ruby, Rails.root.join("bin/rails").to_s,
      "runner", "puts Rails.configuration.x.hanoi_disks", chdir: Rails.root.to_s)
  end
end
