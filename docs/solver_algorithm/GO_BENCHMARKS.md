# Go Solver Benchmarks

The Go implementation is in [`solver.go`](solver.go), with correctness tests
and benchmarks in [`solver_test.go`](solver_test.go).

## Method

The benchmark solves a board on rod A from scratch for every iteration. Each
iteration creates a new solver and empty memo, matching a single independent
solver request. It reports both execution time and memory allocations.

Measurements were run three times on an Apple M3 with Go 1.27.1:

```sh
go test -run '^$' -bench '^BenchmarkSolve$' -benchmem -count=3
```

## Results

The displayed values are the median of the three Go benchmark runs:

| Disks | One solve | Bytes per solve | Allocations per solve |
|---:|---:|---:|---:|
| 5 | 1.956 µs | 4,312 B | 154 |
| 10 | 4.348 µs | 10,056 B | 336 |
| 20 | 9.354 µs | 21,512 B | 698 |
| 50 | 23.738 µs | 53,768 B | 1,780 |
| 64 | 33.437 µs | 76,040 B | 2,286 |

The time and memory both grow approximately linearly with the number of disks.
The Go version uses `math/big.Int` for the remaining-distance values, so move
counts remain correct beyond fixed-width integer limits.

These timings are not directly interchangeable with the Ruby benchmark:

- The Go benchmark uses the median of three complete runs.
- The Ruby benchmark uses the fastest of seven batches after warming YJIT.
- Both measure one solver request in memory and exclude HTTP and database
  work.

## Correctness checks

Run the Go tests with:

```sh
go test -v ./...
```

The tests verify the known `CAA` board, completed boards, 50- and 64-disk
boards, memo isolation, and every possible board from one through six disks
against an independent breadth-first shortest-path calculation.
