# Core Algorithm Tests

## Where the core algorithm is

The Tower of Hanoi solver is implemented in
[`backend/app/services/hanoi_solver.rb`](backend/app/services/hanoi_solver.rb).
Its `solve` method returns:

- the minimum number of moves remaining;
- the next legal move toward the solved board;
- `nil` as the next move when every disk is already on rod C.

The legal-move rules are implemented separately in
[`backend/app/services/hanoi_rules.rb`](backend/app/services/hanoi_rules.rb).

### Example solver call

```ruby
result = HanoiSolver.new("CAA").solve
```

The board is represented by one rod letter for each disk, from the smallest to
the largest:

| Disk 1 (smallest) | Disk 2 | Disk 3 (largest) |
|:---:|:---:|:---:|
| C | A | A |

The call creates a solver for that board and returns:

```ruby
result.distance # 6
result.move     # { disk: 2, from: "A", to: "B" }
```

This means the board can be completed in six moves, and the first optimal move
is disk 2 from rod A to rod B. The solver calculates the distance and that
single next move without generating or playing all six moves.

## Unit tests

The core algorithm unit tests are in
[`backend/test/models/hanoi_solver_test.rb`](backend/test/models/hanoi_solver_test.rb).

They verify:

- Every board state with one through six disks matches an independent
  breadth-first shortest-path calculation.
- Every returned move is legal.
- Every returned move reduces the remaining distance by exactly one.
- Solved and empty boards return zero remaining moves and no next move.
- The documented `CAA` example returns six moves and starts by moving disk 2
  from A to B.
- The solver does not modify its input board and returns the same answer when
  called repeatedly.
- Fifty- and 64-disk starting boards are solved without generating the
  exponentially large sequence of moves.
- A 64-disk non-trivial board receives a legal move that reduces the shortest
  remaining distance by one.
- Solver work grows linearly with the disk count. This is checked by counting
  recursive calls rather than measuring machine-dependent execution time.

## Running the tests

From the `backend` directory:

```sh
bin/rails test test/models/hanoi_solver_test.rb
```

The exhaustive tests use at most 729 states for six disks (`3^6`). They provide
strong correctness evidence without adding an impractical test for all states
of a large board.
