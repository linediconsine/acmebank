# The rules of the puzzle. A board is written as one rod letter per disk,
# smallest disk first, so "AAA" is three disks stacked on rod A.
module HanoiRules
  RODS = %w[A B C].freeze

  # Only the top disk of a rod can move, and never onto a smaller disk.
  def self.legal_move?(positions, disk, destination)
    index = disk - 1
    source = positions[index]
    destination_top = positions.index(destination)
    source != destination && positions.index(source) == index && (destination_top.nil? || destination_top > index)
  end

  # Every legal [disk, destination] pair.
  def self.legal_moves(positions)
    top_disks = RODS.filter_map { |rod| positions.index(rod)&.succ }
    top_disks.product(RODS).select { |disk, rod| legal_move?(positions, disk, rod) }
  end

  def self.move(positions, disk, destination)
    positions.dup.tap { |moved| moved[disk - 1] = destination }
  end
end
