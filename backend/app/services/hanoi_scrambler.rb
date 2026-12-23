# Builds a starting board by making `disk_count + 2` random legal moves from the
# full stack on rod A. The result is never the full stack on A (not scrambled)
# or on C (already solved).
class HanoiScrambler
  def initialize(disk_count, random: Random.new)
    @disk_count = disk_count
    @random = random
  end

  def positions
    path.last
  end

  # Every board visited, from the full stack to the scrambled result.
  def path
    @path ||= walk([ stack_on("A") ], @disk_count + 2)
  end

  private

  # Random depth-first walk. It only ever has to backtrack with a single disk,
  # where some walks would end on rod A or C.
  def walk(path, moves_left)
    if moves_left.zero?
      return [ stack_on("A"), stack_on("C") ].include?(path.last) ? nil : path
    end

    HanoiRules.legal_moves(path.last).shuffle(random: @random).each do |disk, rod|
      result = walk(path + [ HanoiRules.move(path.last, disk, rod) ], moves_left - 1)
      return result if result
    end
    nil
  end

  def stack_on(rod)
    rod * @disk_count
  end
end
