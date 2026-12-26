# Python Solver Benchmarks

The Python implementation is in [`solver.py`](solver.py). Correctness tests
are in [`test_solver.py`](test_solver.py), and the benchmark runner is in
[`benchmark_solver.py`](benchmark_solver.py).

## Method

The benchmark solves a board on rod A from scratch for every iteration. Each
iteration creates a new solver and empty memo, matching a single independent
solver request. The runner performs 1,000 warmup solves, then records seven
samples of 20,000 solves and reports the median.

Measurements were run on an Apple M3 with Python 3.15.2:

```sh
python benchmark_solver.py
```

## Results

| Disks | One solve |
|---:|---:|
| 5 | 10.237 µs |
| 10 | 20.526 µs |
| 20 | 41.427 µs |
| 50 | 109.902 µs |
| 64 | 143.551 µs |

The time grows approximately linearly with the number of disks. Python
integers support arbitrary precision, so the move-count values remain exact at
50 and 64 disks.

These timings are not directly interchangeable with the Ruby and Go
benchmarks because their runners use different batch and warmup strategies.
All implementations measure one solver request in memory and exclude HTTP and
database work.

## Correctness and repeatability

Run the tests with:

```sh
python -m unittest discover -s . -p 'test_*.py' -v
```

The tests verify the known `CAA` board, completed boards, 50- and 64-disk
boards, repeated solving, and every possible board from one through six disks
against an independent breadth-first shortest-path calculation.
