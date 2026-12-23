require "test_helper"

class GameConcurrencyTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  test "simultaneous moves cannot both modify the same initial state" do
    user = User.create!(email: "concurrent@example.com", password: "a secure password")
    Game.start_for!(user, 3)
    ready = Queue.new
    start = Queue.new
    threads = 2.times.map do
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          ready << true
          start.pop
          begin
            Game.move_for!(user, 1, "B")
            :moved
          rescue Game::InvalidMove
            :invalid
          end
        end
      end
    end
    2.times { ready.pop }
    2.times { start << true }
    assert_equal [:invalid, :moved], threads.map(&:value).sort
    assert_equal "1", user.reload.game.move_count
    assert_equal "BAA", user.game.positions
  ensure
    user&.destroy!
  end

  test "simultaneous first views share one new game" do
    user = User.create!(email: "first-view@example.com", password: "a secure password")
    start = Queue.new
    threads = 2.times.map do
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          start.pop
          Game.current_for!(user, 3).id
        end
      end
    end
    2.times { start << true }
    assert_equal 1, threads.map(&:value).uniq.size
  ensure
    user&.destroy!
  end
end
