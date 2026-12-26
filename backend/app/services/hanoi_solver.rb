class HanoiSolver
  Result = Struct.new(:distance, :move, keyword_init: true)
  RODS = %w[A B C].freeze

  def initialize(positions)
    @positions = positions
    @memo = {}
  end

  def solve
    solve_prefix(@positions.length, "C")
  end

  private

  def solve_prefix(count, target)
    if count.zero?
      return Result.new(distance: 0, move: nil)
    end

    memo_key = [ count, target ]
    if @memo.key?(memo_key)
      return @memo[memo_key]
    end

    source = @positions[count - 1]
    if source == target
      result = solve_prefix(count - 1, target)
    else
      result = solve_moving_largest_disk(count, source, target)
    end

    @memo[memo_key] = result
  end

  def solve_moving_largest_disk(count, source, target)
    spare = (RODS - [ source, target ]).first
    smaller_disk_moves = 2**(count - 1) - 1

    direct_prefix = solve_prefix(count - 1, spare)
    direct_result = Result.new(
      distance: direct_prefix.distance + 1 + smaller_disk_moves,
      move: direct_prefix.move || { disk: count, from: source, to: target }
    )

    indirect_prefix = solve_prefix(count - 1, target)
    indirect_result = Result.new(
      distance: indirect_prefix.distance + 2 + 2 * smaller_disk_moves,
      move: indirect_prefix.move || { disk: count, from: source, to: spare }
    )

    if direct_result.distance <= indirect_result.distance
      direct_result
    else
      indirect_result
    end
  end
end
