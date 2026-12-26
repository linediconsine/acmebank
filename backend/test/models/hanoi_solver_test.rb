require "test_helper"

class HanoiSolverTest < ActiveSupport::TestCase
  RODS = %w[A B C].freeze

  test "returns a completed result for empty and solved boards" do
    ["", "C", "CCC", "C" * 64].each do |positions|
      result = HanoiSolver.new(positions).solve
      assert_equal 0, result.distance, positions
      assert_nil result.move, positions
    end
  end

  test "returns the optimal distance and first move for a known board" do
    result = HanoiSolver.new("CAA").solve

    assert_equal 6, result.distance
    assert_equal({ disk: 2, from: "A", to: "B" }, result.move)
  end

  test "does not mutate positions and can be solved repeatedly" do
    positions = "ABCABCB"
    original = positions.dup
    solver = HanoiSolver.new(positions)

    first = solver.solve
    second = solver.solve

    assert_equal original, positions
    assert_equal first, second
  end

  test "matches breadth-first shortest paths for every state up to six disks" do
    (1..6).each do |count|
      distances = distances_from_goal(count)
      assert_equal 3**count, distances.length
      distances.each do |positions, distance|
        result = HanoiSolver.new(positions).solve
        assert_equal distance, result.distance, positions
        if distance.zero?
          assert_nil result.move
        else
          next_position = apply_move(positions, result.move)
          assert_includes neighbors(positions), next_position, positions
          assert_equal distance - 1, distances.fetch(next_position), positions
        end
      end
    end
  end

  test "handles 50 and 64 disks without expanding the solution" do
    [50, 64].each do |count|
      result = HanoiSolver.new("A" * count).solve
      assert_equal (1 << count) - 1, result.distance
      assert_equal({ disk: 1, from: "A", to: "B" }, result.move)
    end
  end

  test "a large-board recommendation is legal and reduces the distance" do
    positions = Array.new(64) { RODS[_1 % RODS.length] }.join
    result = HanoiSolver.new(positions).solve

    assert_includes neighbors(positions), apply_move(positions, result.move), positions
    next_result = HanoiSolver.new(apply_move(positions, result.move)).solve
    assert_equal result.distance - 1, next_result.distance
  end

  # Counted instead of timed, so the result does not depend on the machine.
  class CountingSolver < HanoiSolver
    attr_reader :calls

    private

    def solve_prefix(count, target)
      @calls = @calls.to_i + 1
      super
    end
  end

  test "work grows linearly with the number of disks" do
    random = Random.new(1)
    [ 3, 10, 20, 64 ].each do |count|
      boards = Array.new(50) { Array.new(count) { RODS.sample(random: random) }.join }
      [ "A" * count, "B" * count, *boards ].each do |positions|
        solver = CountingSolver.new(positions)
        solver.solve
        # At most one memo entry per disk and target rod, each making two calls.
        assert_operator solver.calls, :<=, 6 * count + 1, positions
      end
    end
  end

  private

  def distances_from_goal(count)
    goal = "C" * count
    distances = { goal => 0 }
    queue = [goal]
    cursor = 0
    while cursor < queue.length
      state = queue[cursor]
      neighbors(state).each do |neighbor|
        next if distances.key?(neighbor)

        distances[neighbor] = distances[state] + 1
        queue << neighbor
      end
      cursor += 1
    end
    distances
  end

  def neighbors(positions)
    RODS.flat_map do |source|
      disk_index = positions.index(source)
      next [] unless disk_index

      RODS.filter_map do |target|
        next if source == target
        target_index = positions.index(target)
        next if target_index && target_index < disk_index

        state = positions.dup
        state[disk_index] = target
        state
      end
    end
  end

  def apply_move(positions, move)
    assert_equal positions[move[:disk] - 1], move[:from]
    state = positions.dup
    state[move[:disk] - 1] = move[:to]
    state
  end
end
