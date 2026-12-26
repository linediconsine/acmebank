# Benchmarks

These five benchmarks summarize how the Hanoi solver behaves for 5, 10, 20,
and 50 disks. The full methodology and source measurements are documented in
[How the Hanoi solver works, and how it scales](docs/HANOI_SOLVER.md).

## 1. Solver response time

This is the time needed to calculate one optimal next move. It measures only
the Ruby solver, not HTTP, authentication, or database work.

Measurements were taken on an Apple M3 with Ruby 3.4.13 and YJIT, using 100
random boards per size and the fastest of seven runs:

| Disks | Time for one solve |
|---:|---:|
| 5 | 9.6 µs |
| 10 | 24.1 µs |
| 20 | 51.5 µs |
| 50 | 134.7 µs |

The solver scales linearly: every additional disk adds approximately 2–3 µs.
These values are from the latest run after the readability refactor; the
algorithm, memoization bounds, and result format are unchanged.

## 2. API response payload

`/api/solve` does not return the board or every remaining move. It returns only
whether the game is complete and the next optimal move:

```json
{"complete":false,"next_move":{"disk":1,"from":"A","to":"C"}}
```

For this response shape, the compact JSON payload is 61 bytes. A two-digit disk
number increases it by one byte. Consequently, the payload remains constant or
nearly constant for 5, 10, 20, and 50 disks; only the computation and the value
inside `next_move` change.

The endpoint is intentionally small. For comparison, listing every move for a
large board would be impossible: 50 disks require `2^50 - 1` moves.

## 3. Memory used for one solve

This is the average memory allocated while solving one board:

| Disks | Solver memory |
|---:|---:|
| 5 | 6.4 KB |
| 10 | 13.6 KB |
| 20 | 26.8 KB |
| 50 | 69.7 KB |

The solver uses approximately 1.4 KB per disk and retains at most `3 × n`
remembered subproblems.

## 4. Time to finish an entire board

Finding the next move is inexpensive, but finishing the board grows
exponentially:

| Disks | Moves required | Measured or expected time |
|---:|---:|---|
| 5 | 31 | 0.25 ms |
| 10 | 1,023 | 22.81 ms |
| 20 | 1,048,575 | 53.6 s |
| 50 | 1,125,899,906,842,623 | Beyond human timescales |

These measurements run entirely in memory on the benchmark machine. Real web
usage is slower because each move requires an API request to obtain the next
move and another request to apply it.

## 5. What “solving” means at 50 disks

At 50 disks, solving does not mean that the application generates a list
containing all 1,125,899,906,842,623 moves or attempts to play every move. The
solver means:

- calculating the minimum number of moves remaining;
- identifying the next optimal move;
- doing both in linear time and linear space for one request.

The user can request one solution step at a time, but completing a full
50-disk board is outside a practical human timescale. Even if the web API
allowed 60 moves per minute continuously, completing the minimum sequence would
take about 35.7 million years. This explains why a 50-disk board can still
provide a fast next step even though no person can realistically finish it.

## One move: linear growth

This graph shows the time needed to calculate one optimal next move:

```mermaid
%%{init: {"themeVariables": {"xyChart": {"plotColorPalette": "#1f6feb"}}}}%%
xychart-beta
    title "Time for one solver run"
    x-axis "Number of disks" [4, 8, 12, 16, 20, 24, 28, 32, 36, 40, 44, 48, 52, 56, 60, 64]
    y-axis "Microseconds" 0 --> 180
    line [6.7, 18.1, 29.2, 39.9, 50.9, 62.1, 73.6, 84.4, 94.2, 105.7, 116.8, 127.1, 138.7, 149.6, 160.3, 173.1]
```

## Complete solution: exponential growth

This graph shows the total time to make every move and complete a board from 3
to 20 disks. Each extra disk approximately doubles the required work:

```mermaid
%%{init: {"themeVariables": {"xyChart": {"plotColorPalette": "#1f6feb"}}}}%%
xychart-beta
    title "Time to solve a whole board"
    x-axis "Number of disks" [3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20]
    y-axis "Seconds" 0 --> 60
    line [0.00002, 0.00008, 0.00025, 0.00069, 0.00163, 0.00425, 0.00992, 0.02281, 0.05114, 0.11526, 0.25536, 0.55324, 1.2, 2.6, 5.6, 11.9, 24.9, 53.6]
```
