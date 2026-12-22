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
    return Result.new(distance: 0, move: nil) if count.zero?

    @memo[[count, target]] ||= begin
      source = @positions[count - 1]
      if source == target
        solve_prefix(count - 1, target)
      else
        spare = (RODS - [source, target]).first
        remaining = (1 << (count - 1)) - 1
        direct_prefix = solve_prefix(count - 1, spare)
        indirect_prefix = solve_prefix(count - 1, target)
        direct = Result.new(
          distance: direct_prefix.distance + 1 + remaining,
          move: direct_prefix.move || { disk: count, from: source, to: target }
        )
        indirect = Result.new(
          distance: indirect_prefix.distance + 2 + 2 * remaining,
          move: indirect_prefix.move || { disk: count, from: source, to: spare }
        )
        direct.distance <= indirect.distance ? direct : indirect
      end
    end
  end
end
