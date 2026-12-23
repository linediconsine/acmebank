require "test_helper"

class GameProgressionTest < ActiveSupport::TestCase
  setup { @user = create_user(email: "player@example.com") }

  test "a first game is a scrambled board at the starting level with its optimal distance" do
    game = Game.current_for!(@user, 3)

    assert_equal [ 3, "0", 1, nil ], [ game.disk_count, game.move_count, game.round, game.points_awarded ]
    assert_not_includes %w[AAA CCC], game.positions
    assert_equal HanoiSolver.new(game.positions).solve.distance.to_s, game.initial_optimal
  end

  test "an optimal finish awards 110 points once and adds them to the total" do
    finish(start_game(@user, 2), moves: [ [ 1, "B" ], [ 2, "C" ], [ 1, "C" ] ])

    assert_equal 110, @user.game.points_awarded
    assert_equal 110, @user.reload.total_score
  end

  test "extra moves earn fewer points, computed from the starting distance" do
    finish(start_game(@user, 2), moves: [ [ 1, "B" ], [ 1, "A" ], [ 1, "B" ], [ 2, "C" ], [ 1, "A" ], [ 1, "C" ] ])

    assert_equal 55, @user.game.points_awarded
  end

  test "scores are clamped to the minimum and stay exact for huge counts" do
    assert_equal 10, Scoring.points(optimal: 1, moves: 1_000)
    assert_equal 110, Scoring.points(optimal: 2**64 - 1, moves: 2**64 - 1)
    assert_equal 109, Scoring.points(optimal: 2**64 - 2, moves: 2**64 - 1)
  end

  test "a completed board rejects further moves, so it cannot be scored twice" do
    finish(start_game(@user, 2), moves: [ [ 1, "B" ], [ 2, "C" ], [ 1, "C" ] ])

    assert_raises(Game::InvalidMove) { Game.move_for!(@user, 1, "A") }
    assert_equal 110, @user.reload.total_score
  end

  test "a failed score update rolls back the final move" do
    start_game(@user, 1)
    User.define_method(:increment!) { |*| raise ActiveRecord::StatementInvalid, "disk full" }

    assert_raises(ActiveRecord::StatementInvalid) { Game.move_for!(@user, 1, "C") }

    assert_equal [ "A", "0", nil ], @user.game.reload.values_at(:positions, :move_count, :points_awarded)
    assert_equal 0, @user.reload.total_score
  ensure
    User.remove_method(:increment!) if User.instance_methods(false).include?(:increment!)
  end

  test "continuing moves up one level and is safe to repeat" do
    finish(start_game(@user, 2), moves: [ [ 1, "B" ], [ 2, "C" ], [ 1, "C" ] ])

    game = Game.continue_for!(@user, 1)
    assert_equal [ 3, "0", 2, nil ], [ game.disk_count, game.move_count, game.round, game.points_awarded ]

    retried = Game.continue_for!(@user, 1)
    assert_equal game.attributes, retried.attributes
    assert_equal 110, @user.reload.total_score
  end

  test "continuing needs a completed game for the current round" do
    start_game(@user, 2)

    assert_raises(Game::Conflict) { Game.continue_for!(@user, 1) }
    assert_raises(Game::Conflict) { Game.continue_for!(@user, 2) }
  end

  test "the level never goes past 64 disks" do
    start_game(@user, 64).update!(positions: "C" * 64)

    assert_equal 64, Game.continue_for!(@user, 1).disk_count
  end

  test "a move made after asking for a hint counts as five" do
    start_game(@user, 2)
    2.times { Game.hint_for!(@user) }

    assert_raises(Game::InvalidMove) { Game.move_for!(@user, 2, "B") }
    assert_equal "5", Game.move_for!(@user, 1, "B").move_count
    assert_equal "6", Game.move_for!(@user, 2, "C").move_count
  end

  test "solving entirely with hints earns far fewer points" do
    start_game(@user, 2)
    [ [ 1, "B" ], [ 2, "C" ], [ 1, "C" ] ].each do |disk, rod|
      Game.hint_for!(@user)
      Game.move_for!(@user, disk, rod)
    end

    assert_equal [ "15", 22 ], @user.game.reload.values_at(:move_count, :points_awarded)
  end

  test "a new board forgets an unused hint" do
    start_game(@user, 2)
    Game.hint_for!(@user)

    assert_not Game.restart_for!(@user, 2).hint_pending
  end

  test "a game finished before scoring existed earns nothing but can continue" do
    start_game(@user, 3).update!(positions: "CCC")

    game = Game.continue_for!(@user, 1)

    assert_equal [ 4, nil, 0 ], [ game.disk_count, game.points_awarded, @user.reload.total_score ]
  end

  test "restarting keeps the level, earns nothing, and is refused after completion" do
    start_game(@user, 4)
    game = Game.restart_for!(@user, 1)
    assert_equal [ 4, "0", 2 ], [ game.disk_count, game.move_count, game.round ]
    assert_equal 0, @user.reload.total_score

    game.update!(positions: "CCCC")
    assert_raises(Game::Conflict) { Game.restart_for!(@user, 1) }
  end

  private

  def finish(game, moves:)
    moves.each { |disk, rod| Game.move_for!(@user, disk, rod) }
    assert game.reload.complete?
  end
end
