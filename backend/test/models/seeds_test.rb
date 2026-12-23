require "test_helper"
require "minitest/mock"

class SeedsTest < ActiveSupport::TestCase
  test "creates nothing outside development" do
    assert_no_difference "User.count" do
      load_seeds
    end
  end

  test "resets the development test accounts to their scenarios" do
    in_development do
      load_seeds
      User.find_by!(email: "test_20@tester.com").update!(total_score: 500)
      load_seeds
    end

    { "test_initial" => Rails.configuration.x.hanoi_disks, "test_20" => 20, "test_60" => 63 }.each do |name, disks|
      user = User.authenticate_by(email: "#{name}@tester.com", password: "tester")
      assert user, name
      assert_equal [ disks, "0", 0 ], [ user.game.disk_count, user.game.move_count, user.total_score ], name
    end
  end

  private

  def in_development(&block)
    Rails.stub(:env, ActiveSupport::EnvironmentInquirer.new("development"), &block)
  end

  def load_seeds
    capture_io { load Rails.root.join("db/seeds.rb") }
  end
end
