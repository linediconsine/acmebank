require "test_helper"

class HanoiScramblerTest < ActiveSupport::TestCase
  test "walks disk_count + 2 legal moves to an unfinished, scrambled board" do
    [ 1, 2, 3, 64 ].each do |disks|
      50.times do |seed|
        path = HanoiScrambler.new(disks, random: Random.new(seed)).path

        assert_equal disks + 3, path.size, "#{disks} disks, seed #{seed}"
        assert_equal "A" * disks, path.first
        assert_not_includes [ "A" * disks, "C" * disks ], path.last
        path.each_cons(2) { |before, after| assert_legal_step(before, after) }
      end
    end
  end

  test "the same random source gives the same board" do
    first = HanoiScrambler.new(5, random: Random.new(42)).positions
    assert_equal first, HanoiScrambler.new(5, random: Random.new(42)).positions
  end

  test "produces varied boards" do
    boards = 30.times.map { |seed| HanoiScrambler.new(4, random: Random.new(seed)).positions }
    assert_operator boards.uniq.size, :>, 1
  end

  private

  def assert_legal_step(before, after)
    legal = HanoiRules.legal_moves(before).map { |disk, rod| HanoiRules.move(before, disk, rod) }
    assert_includes legal, after
  end
end
