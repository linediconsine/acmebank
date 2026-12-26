from statistics import median
from time import perf_counter_ns

from solver import HanoiSolver


DISK_COUNTS = (5, 10, 20, 50, 64)
WARMUP_RUNS = 1_000
MEASURED_RUNS = 20_000


def solve_board(disks: int) -> None:
    HanoiSolver("A" * disks).solve()


def microseconds_per_solve(disks: int) -> float:
    for _ in range(WARMUP_RUNS):
        solve_board(disks)

    samples = []
    for _ in range(7):
        started = perf_counter_ns()
        for _ in range(MEASURED_RUNS):
            solve_board(disks)
        elapsed = perf_counter_ns() - started
        samples.append(elapsed / MEASURED_RUNS / 1_000)

    return median(samples)


def main() -> None:
    print(
        "| Disks | One solve (µs) | Warmup runs | Measured runs "
        "per sample |"
    )
    print("|---:|---:|---:|---:|")
    for disks in DISK_COUNTS:
        duration = microseconds_per_solve(disks)
        print(f"| {disks} | {duration:.3f} | {WARMUP_RUNS:,} | {MEASURED_RUNS:,} |")


if __name__ == "__main__":
    main()
