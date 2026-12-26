# Measures how the solver's cost grows with the number of disks.
# Run from backend/:  bin/rails runner script/hanoi_benchmark.rb
# Results are explained in docs/HANOI_SOLVER.md.

require "objspace"

# Counts the subproblems visited and remembered.
class CountingSolver < HanoiSolver
  attr_reader :calls

  def memo_size
    @memo.size
  end

  private

  def solve_prefix(count, target)
    @calls = @calls.to_i + 1
    super
  end
end

# HanoiSolver without its "indirect" branch, to measure what that branch costs.
class DirectOnlySolver < HanoiSolver
  private

  def solve_prefix(count, target)
    return Result.new(distance: 0, move: nil) if count.zero?

    source = @positions[count - 1]
    return solve_prefix(count - 1, target) if source == target

    prefix = solve_prefix(count - 1, (RODS - [ source, target ]).first)
    Result.new(
      distance: prefix.distance + (1 << (count - 1)),
      move: prefix.move || { disk: count, from: source, to: target }
    )
  end
end

def seconds
  start = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  yield
  Process.clock_gettime(Process::CLOCK_MONOTONIC) - start
end

# Microseconds per board; the fastest batch has the least noise.
def microseconds(boards, batches: 7, rounds: 20)
  best = Array.new(batches) { seconds { rounds.times { boards.each { |board| yield board } } } }.min
  best * 1_000_000 / (rounds * boards.size)
end

# Kilobytes allocated per board, counted with the garbage collector off.
def kilobytes(boards)
  GC.start
  GC.disable
  before = ObjectSpace.memsize_of_all
  boards.each { |board| yield board }
  (ObjectSpace.memsize_of_all - before) / 1024.0 / boards.size
ensure
  GC.enable
end

def random_boards(disks, how_many = 100)
  random = Random.new(disks)
  Array.new(how_many) { Array.new(disks) { HanoiRules::RODS.sample(random: random) }.join }
end

# Breadth-first search outward from the solved board until every board is seen.
def brute_force(disks)
  distances = { "C" * disks => 0 }
  queue = distances.keys
  queue.each do |board|
    HanoiRules.legal_moves(board).each do |disk, rod|
      neighbor = HanoiRules.move(board, disk, rod)
      next if distances.key?(neighbor)

      distances[neighbor] = distances[board] + 1
      queue << neighbor
    end
  end
  distances
end

# Plays from a full tower, asking the solver before every move, until the board
# is solved or `limit` moves have been made.
def play(disks, limit: Float::INFINITY)
  positions = "A" * disks
  moves = 0
  while moves < limit && (move = HanoiSolver.new(positions).solve.move)
    positions = HanoiRules.move(positions, move[:disk], move[:to])
    moves += 1
  end
  abort "#{disks} disks stopped after #{moves} moves" unless moves == [ limit, (1 << disks) - 1 ].min
  moves
end

def duration(total)
  return format("%.2f ms", total * 1000) if total < 1
  return format("%.1f s", total) if total < 60

  days, rest = total.round.divmod(86_400)
  hours, rest = rest.divmod(3600)
  minutes, secs = rest.divmod(60)
  { "d" => days, "h" => hours, "m" => minutes, "s" => secs }
    .reject { |_, value| value.zero? }.map { |unit, value| "#{value}#{unit}" }.join(" ")
end

# Both solvers must agree with each other and with brute force.
(1..8).each do |disks|
  brute_force(disks).each do |board, distance|
    full = HanoiSolver.new(board).solve
    direct = DirectOnlySolver.new(board).solve
    abort "Mismatch on #{board}" unless full.distance == distance && full.to_h == direct.to_h
  end
end
random_boards(64, 1_000).each do |board|
  abort "Mismatch on #{board}" unless HanoiSolver.new(board).solve.to_h == DirectOnlySolver.new(board).solve.to_h
end

sizes = [ 3, 5, 10, 15, 20, 30, 40, 50, 64 ]
sizes.each { |disks| random_boards(disks).each { |board| 20.times { HanoiSolver.new(board).solve } } } # warm up YJIT

puts "#{RUBY_DESCRIPTION}\n\n"
puts "| Disks | Solver calls (avg) | Solve (µs) | Without indirect branch (µs) | Deal a new board (µs) |"
puts "|---:|---:|---:|---:|---:|"
sizes.each do |disks|
  boards = random_boards(disks)
  calls = boards.sum { |board| CountingSolver.new(board).tap(&:solve).calls }.fdiv(boards.size)
  full = microseconds(boards) { |board| HanoiSolver.new(board).solve }
  direct = microseconds(boards) { |board| DirectOnlySolver.new(board).solve }
  deal = microseconds(boards) { HanoiSolver.new(HanoiScrambler.new(disks).positions).solve }
  puts format("| %d | %.0f | %.1f | %.1f | %.0f |", disks, calls, full, direct, deal)
end

puts "\n| Disks | Memo entries (avg) | Solve (KB) | Without indirect branch (KB) | Deal a new board (KB) |"
puts "|---:|---:|---:|---:|---:|"
sizes.each do |disks|
  boards = random_boards(disks)
  entries = boards.sum { |board| CountingSolver.new(board).tap(&:solve).memo_size }.fdiv(boards.size)
  full = kilobytes(boards) { |board| HanoiSolver.new(board).solve }
  direct = kilobytes(boards) { |board| DirectOnlySolver.new(board).solve }
  deal = kilobytes(boards) { HanoiSolver.new(HanoiScrambler.new(disks).positions).solve }
  puts format("| %d | %.0f | %.1f | %.1f | %.1f |", disks, entries, full, direct, deal)
end

puts "\n| Disks | Moves | Time to solve the whole board |"
puts "|---:|---:|---:|"
play(12) # warm up YJIT
(3..20).each do |disks|
  moves = nil
  # Short games are repeated, keeping the fastest run, to reduce noise.
  time = Array.new(disks <= 12 ? 5 : 1) { seconds { moves = play(disks) } }.min
  puts "| #{disks} | #{moves} | #{duration(time)} |"
end

# 64 disks cannot be finished, so time the first moves and scale up.
sample = 200_000
per_move = seconds { play(64, limit: sample) } / sample
years = per_move * ((1 << 64) - 1) / (365.25 * 86_400)
puts format("\n64 disks: %.0f µs per move, about %.0f million years in total", per_move * 1_000_000, years / 1_000_000)

puts "\n| Disks | One solver run (µs) |"
puts "|---:|---:|"
4.step(64, 4) do |disks| # evenly spaced, for the graph
  boards = random_boards(disks)
  puts format("| %d | %.1f |", disks, microseconds(boards) { |board| HanoiSolver.new(board).solve })
end

puts "\n| Disks | Boards (3^n) | Brute-force search (ms) |"
puts "|---:|---:|---:|"
[ 3, 5, 7, 9, 11, 12 ].each do |disks|
  time = Array.new(3) { seconds { brute_force(disks) } }.min
  puts "| #{disks} | #{3**disks} | #{format('%.2f', time * 1000)} |"
end
