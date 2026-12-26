# How the Hanoi solver works, and how it scales

**In short:** finding the next move stays fast (about 0.15 ms at 64 disks),
because the time grows *linearly* with the number of disks. The number of moves
needed to finish the puzzle grows *exponentially*, and that is what makes big
boards impossible to complete.

The code is [`HanoiSolver`](../backend/app/services/hanoi_solver.rb). It is
used by `/api/solve` (the **Solve** button) and, when a board is dealt, to
record the fewest moves it needs.

## What it computes

For any board, it returns two things:

- `distance`: the fewest moves needed to get every disk onto rod C.
- `move`: the first of those moves.

It does **not** build the list of moves. At 64 disks that list would have about
18 quintillion entries.

A board is a string with one rod letter per disk, smallest disk first. `CAA`
means disk 1 is on C, and disks 2 and 3 are on A.

## The idea

Look only at the **largest disk**.

- **It is already on the target:** leave it, and solve the smaller disks.
- **It is not:** it has to move there. For that, every smaller disk must first
  be on the third (spare) rod. After the large disk moves, the smaller tower
  moves on top of it.

With `n` disks, the second case costs:

```
distance = (moves to gather the smaller disks on the spare rod)
         + 1                  (move disk n)
         + 2^(n-1) - 1        (move the finished tower on top of it)
```

The first part is the same problem with one disk fewer, so the solver calls
itself. The last part is a known formula, so it is not computed move by move.
The first move is the first move of the gathering step, or disk `n` itself if
the smaller disks are already on the spare rod.

### Example: `CAA` (the target is C)

| Step | Question | Result |
|---|---|---|
| 1 | Disk 3 is on A, not C. Disks 1 and 2 must go to B. | |
| 2 | Disk 2 is on A, not B. Disk 1 must go to C. | |
| 3 | Disk 1 is already on C. | 0 moves |
| 4 | So gathering disks 1–2 on B takes 0 + 1 + 1 | 2 moves; first: disk 2, A → B |
| 5 | So solving the board takes 2 + 1 + 3 | **6 moves**; first: disk 2, A → B |

### Memoisation

Each answer is remembered by *(number of disks, target rod)*. There are only 3
target rods, so there are at most `3 × n` different subproblems. Without this
memory, the same subproblems would be solved again and again, roughly `2^n`
times in total.

## A branch that never wins

The solver also checks an "indirect" route, where the largest disk moves twice
(source → spare → target). That can be the shortest way between two arbitrary
boards, but not when the goal is a complete tower:

- The direct route costs at most `(2^(n-1) - 1) + 1 + (2^(n-1) - 1) = 2^n - 1`.
- The indirect route costs at least `2 + 2 × (2^(n-1) - 1) = 2^n`.

The direct route is therefore always shorter. Computing the indirect one is what
makes the solver need up to `3n` subproblems. Without it, a single chain of at
most `n` steps is enough and no memo is needed. The benchmark below compares
both and finds identical answers on every board up to 8 disks, and on 1,000
random 64-disk boards.

Removing the branch would make the solver about 10 times faster. **The code has
not been changed:** at well under a millisecond, the gain would be hard to
notice.

## Performance

Measured on an Apple M3 with Ruby 3.4.13 and YJIT, using 100 random boards per
size and the fastest of 7 runs. Times are per board and cover only the Ruby
code, not HTTP or the database. Your numbers will differ.

| Disks | Solver calls (avg) | Solve (µs) | Without indirect branch (µs) | Deal a new board (µs) |
|---:|---:|---:|---:|---:|
| 3 | 10 | 4.3 | 1.0 | 22 |
| 5 | 18 | 9.0 | 1.4 | 30 |
| 10 | 44 | 22.0 | 2.6 | 49 |
| 15 | 68 | 32.8 | 3.7 | 66 |
| 20 | 94 | 44.1 | 4.8 | 86 |
| 30 | 143 | 67.1 | 7.1 | 121 |
| 40 | 193 | 90.7 | 9.7 | 160 |
| 50 | 244 | 116.3 | 11.3 | 197 |
| 64 | 313 | 146.3 | 14.9 | 247 |

1 µs is a millionth of a second. "Deal a new board" scrambles a board and then
solves it.

- Every extra disk adds about **5 solver calls** and **2–3 µs**.
- Going from 3 to 64 disks makes solving about 34 times slower, but it is still
  only 0.15 ms.

### Algorithmic complexity

`n` is the number of disks.

| Operation | Time | Space |
|---|---|---|
| **Solve** | O(n) | O(n) |
| Solve without the indirect branch | O(n) | O(n) |
| Deal a new board | O(n²) | O(n²) |
| Brute-force search | O(n × 3ⁿ) | O(n × 3ⁿ) |
| Listing every move (the solver never does this) | O(2ⁿ) | O(2ⁿ) |

For **Solve**:

- **Time, O(n):** at most `6n + 1` calls, each doing a fixed amount of work.
- **Space, O(n):** at most `3n` remembered answers, and the calls are at most
  `n + 1` deep.
- Without the memo, time would be O(2ⁿ).

The trimmed version has the same O(n) growth with a smaller constant: one call
per disk and no memo.

**Deal a new board** makes `n + 2` random moves and keeps a copy of the board,
`n` letters long, after each one. That is the O(n²) part. Up to 64 disks it is
small, so the measured times still look almost linear.

These figures treat arithmetic on a move count as one step, which holds up to
64 disks because the number fits in 64 bits.

### Space used per disk count

Average memory allocated for one board. It is released afterwards.

| Disks | Memo entries (avg) | Solve (KB) | Without indirect branch (KB) | Deal a new board (KB) |
|---:|---:|---:|---:|---:|
| 3 | 5 | 3.8 | 1.3 | 11.0 |
| 5 | 10 | 6.4 | 1.7 | 15.6 |
| 10 | 26 | 13.6 | 2.8 | 27.3 |
| 15 | 40 | 20.5 | 3.9 | 38.2 |
| 20 | 56 | 26.8 | 4.9 | 52.1 |
| 30 | 85 | 40.7 | 7.2 | 77.1 |
| 40 | 116 | 53.3 | 9.6 | 105.3 |
| 50 | 146 | 69.7 | 11.6 | 133.3 |
| 64 | 187 | 87.4 | 15.0 | 181.1 |

**Solve** uses about 1.4 KB per disk, or under 0.1 MB at 64 disks.

### Compared with brute force

The obvious alternative is to search through all boards until the answer is
found. There are `3^n` of them:

| Disks | Boards | Search time (ms) |
|---:|---:|---:|
| 3 | 27 | 0.04 |
| 5 | 243 | 0.40 |
| 7 | 2,187 | 5.03 |
| 9 | 19,683 | 45.83 |
| 11 | 177,147 | 496.83 |
| 12 | 531,441 | 1,884.20 |

Each extra disk triples the boards. At the same speed per board, 20 disks would
take over 3 hours (an estimate, ignoring memory), and 64 disks has about
3.4 × 10³⁰ boards.

### Summary

**Algorithmic complexity** (`n` is the number of disks):

| Operation | Time | Space |
|---|---|---|
| **Solve** | O(n) | O(n) |
| Solve without the indirect branch | O(n), but faster in practice | O(n), but uses less memory |
| Deal a new board | O(n²) | O(n²) |
| Brute-force search | O(n × 3ⁿ) | O(n × 3ⁿ) |

**Memory used per disk count** (measured):

| Disks | Solve | Without indirect branch | Deal a new board |
|---:|---:|---:|---:|
| 3 | 3.8 KB | 1.3 KB | 11 KB |
| 20 | 26.8 KB | 4.9 KB | 52 KB |
| 64 | 87.4 KB | 15.0 KB | 181 KB |

**Solve** uses about 1.4 KB per disk, so even at 64 disks it stays under 0.1 MB.

## What really gets worse: the number of moves

A full tower of `n` disks needs `2^n - 1` moves, so **each extra disk doubles
the total time**.

### Time to solve a whole board

Measured on the same Mac: the solver is asked before every move, from a full
tower until the board is solved. It runs in memory, with no HTTP or database.

| Disks | Moves | Time |
|---:|---:|---:|
| 3 | 7 | 0.03 ms |
| 4 | 15 | 0.11 ms |
| 5 | 31 | 0.23 ms |
| 6 | 63 | 0.65 ms |
| 7 | 127 | 1.55 ms |
| 8 | 255 | 4.16 ms |
| 9 | 511 | 9.08 ms |
| 10 | 1,023 | 20 ms |
| 11 | 2,047 | 46 ms |
| 12 | 4,095 | 101 ms |
| 13 | 8,191 | 222 ms |
| 14 | 16,383 | 479 ms |
| 15 | 32,767 | 1.1 s |
| 16 | 65,535 | 2.3 s |
| 17 | 131,071 | 4.8 s |
| 18 | 262,143 | 10.2 s |
| 19 | 524,287 | 21.7 s |
| 20 | 1,048,575 | 45.7 s |
| 64 | 18,446,744,073,709,551,615 | about 77 million years (estimate) |

#### Graph: time to solve a whole board

3 to 20 disks. The curve roughly **doubles** with each disk (exponential). 64
disks is left out because it would be far off the chart.

```mermaid
%%{init: {"themeVariables": {"xyChart": {"plotColorPalette": "#1f6feb"}}}}%%
xychart-beta
    title "Time to solve a whole board"
    x-axis "Number of disks" [3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20]
    y-axis "Seconds" 0 --> 50
    line [0.00003, 0.00011, 0.00023, 0.00065, 0.00155, 0.00416, 0.00908, 0.020, 0.046, 0.101, 0.222, 0.479, 1.1, 2.3, 4.8, 10.2, 21.7, 45.7]
```

#### Graph: time for one solver run

4 to 64 disks, in steps of 4, measured like the Performance table. The line is
**straight** (linear): each disk adds about 2.3 µs.

| Disks | µs | Disks | µs |
|---:|---:|---:|---:|
| 4 | 6.6 | 36 | 80.8 |
| 8 | 16.2 | 40 | 89.5 |
| 12 | 25.6 | 44 | 99.5 |
| 16 | 34.5 | 48 | 109.1 |
| 20 | 44.4 | 52 | 118.0 |
| 24 | 53.3 | 56 | 130.3 |
| 28 | 63.0 | 60 | 136.3 |
| 32 | 71.4 | 64 | 146.1 |

```mermaid
%%{init: {"themeVariables": {"xyChart": {"plotColorPalette": "#1f6feb"}}}}%%
xychart-beta
    title "Time for one solver run"
    x-axis "Number of disks" [4, 8, 12, 16, 20, 24, 28, 32, 36, 40, 44, 48, 52, 56, 60, 64]
    y-axis "Microseconds" 0 --> 160
    line [6.6, 16.2, 25.6, 34.5, 44.4, 53.3, 63.0, 71.4, 80.8, 89.5, 99.5, 109.1, 118.0, 130.3, 136.3, 146.1]
```

### 64 disks

**One solver run took 3.73 ms.** This was a single call on a full 64-disk tower
in a fresh Ruby process. It returned the number of moves left
(18,446,744,073,709,551,615) and the first move (disk 1, A → B). It is slower
than the 0.15 ms in the Performance table because Ruby had not warmed up yet.

**Solving the whole board would take about 77 million years** on this Mac. This
is an estimate: the first 200,000 moves took 132 µs each, scaled up to all the
moves.

### How much the timings vary

A second run of the benchmark on the same Mac gave close results, so read these
times as approximate:

| Measurement | First run | Second run |
|---|---:|---:|
| Solve a whole 20-disk board | 45.7 s | 46.7 s |
| Time per move on 64 disks | 132 µs | 135 µs |
| Estimate for the whole 64-disk board | 77 million years | 79 million years |

More CPU cores would not help the game itself, because each move depends on the
one before. Even at a billion moves a second it would take about 585 years.

Through the web API it is far slower. The default limit is 120 requests a minute
per address and a move takes two (`/api/solve`, then `/api/move`), so 60 moves
a minute: 12 days for 20 disks. The **Solve** button plays one move per click.

A newly dealt board is not noticeably easier: it is only `n + 2` random moves
away from a full tower, so it needs at least `2^n - 1 - (n + 2)` moves.

Because these numbers outgrow 64-bit database integers, move counts are stored
as text and calculated with Ruby's unlimited-size integers.

## Run the tests and the benchmark

From `backend/`:

```sh
bin/rails test test/models/hanoi_solver_test.rb
bin/rails runner script/hanoi_benchmark.rb
```

The [tests](../backend/test/models/hanoi_solver_test.rb) check that:

- for every board up to 6 disks, the answer matches a brute-force search;
- 50 and 64 disks are solved without listing the moves;
- the number of solver calls stays linear in the number of disks. They count
  calls rather than measure time, so they give the same result on any machine.

The [benchmark](../backend/script/hanoi_benchmark.rb) produces the figures
above. It takes about two minutes, mostly on the large boards.
