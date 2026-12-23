require "test_helper"

class GameConcurrencyTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  test "simultaneous moves cannot both modify the same initial state" do
    user = create_user(email: "concurrent@example.com")
    start_game(user)

    results = run_together do
      Game.move_for!(user, 1, "B")
      :moved
    rescue Game::InvalidMove
      :invalid
    end

    assert_equal [ :invalid, :moved ], results.sort
    assert_equal "1", user.reload.game.move_count
    assert_equal "BAA", user.game.positions
  ensure
    user&.destroy!
  end

  test "simultaneous first views share one new game" do
    user = create_user(email: "first-view@example.com")

    ids = run_together { Game.current_for!(user, 3).id }

    assert_equal 1, ids.uniq.size
  ensure
    user&.destroy!
  end

  test "simultaneous final moves award points only once" do
    user = create_user(email: "double-win@example.com")
    start_game(user, 1)

    results = run_together do
      Game.move_for!(user, 1, "C")
      :won
    rescue Game::InvalidMove
      :invalid
    end

    assert_equal [ :invalid, :won ], results.sort
    assert_equal 110, user.reload.total_score
  ensure
    user&.destroy!
  end

  test "simultaneous continue requests move up only one level" do
    user = create_user(email: "double-continue@example.com")
    start_game(user, 2).update!(positions: "CC")

    levels = run_together { Game.continue_for!(user, 1).disk_count }

    assert_equal [ 3, 3 ], levels
    assert_equal 2, user.reload.game.round
  ensure
    user&.destroy!
  end

  private

  # Runs the block on two database connections released at the same moment.
  def run_together
    ready = Queue.new
    start = Queue.new
    threads = 2.times.map do
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          ready << true
          start.pop
          yield
        end
      end
    end
    2.times { ready.pop }
    2.times { start << true }
    threads.map(&:value)
  end
end
