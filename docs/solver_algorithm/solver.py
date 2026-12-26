from dataclasses import dataclass
from typing import TypedDict


Move = TypedDict("Move", {"disk": int, "from": str, "to": str})


@dataclass(frozen=True)
class Result:
    distance: int
    move: Move | None


class HanoiSolver:
    RODS = ("A", "B", "C")

    def __init__(self, positions: str) -> None:
        self._positions = positions
        self._memo: dict[tuple[int, str], Result] = {}

    def solve(self) -> Result:
        return self._solve_prefix(len(self._positions), "C")

    def _solve_prefix(self, count: int, target: str) -> Result:
        if count == 0:
            return Result(distance=0, move=None)

        key = (count, target)
        if key in self._memo:
            return self._memo[key]

        source = self._positions[count - 1]
        if source == target:
            result = self._solve_prefix(count - 1, target)
        else:
            result = self._solve_moving_largest_disk(count, source, target)

        self._memo[key] = result
        return result

    def _solve_moving_largest_disk(
        self, count: int, source: str, target: str
    ) -> Result:
        spare = next(rod for rod in self.RODS if rod not in (source, target))
        smaller_disk_moves = 2 ** (count - 1) - 1

        direct_prefix = self._solve_prefix(count - 1, spare)
        direct_result = Result(
            distance=direct_prefix.distance + 1 + smaller_disk_moves,
            move=direct_prefix.move
            or {"disk": count, "from": source, "to": target},
        )

        indirect_prefix = self._solve_prefix(count - 1, target)
        indirect_result = Result(
            distance=indirect_prefix.distance + 2 + 2 * smaller_disk_moves,
            move=indirect_prefix.move
            or {"disk": count, "from": source, "to": spare},
        )

        if direct_result.distance <= indirect_result.distance:
            return direct_result
        return indirect_result
