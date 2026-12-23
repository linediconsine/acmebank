# Points for finishing a board: full marks for an optimal solution, fewer for
# each extra move, never below the minimum.
module Scoring
  MAX_POINTS = 110
  MIN_POINTS = 10

  # Exact integer arithmetic, since 64-disk move counts exceed floating point precision.
  def self.points(optimal:, moves:)
    (MAX_POINTS * optimal / moves).clamp(MIN_POINTS, MAX_POINTS)
  end
end
