import unittest
from collections import deque

from solver import HanoiSolver


RODS = "ABC"


def legal_moves(positions: str) -> list[tuple[int, str]]:
    moves = []
    for source in RODS:
        disk_index = positions.find(source)
        if disk_index == -1:
            continue

        for target in RODS:
            if source == target:
                continue
            target_index = positions.find(target)
            if target_index == -1 or target_index > disk_index:
                moves.append((disk_index + 1, target))
    return moves


def apply_move(positions: str, disk: int, target: str) -> str:
    changed = list(positions)
    changed[disk - 1] = target
    return "".join(changed)


def distances_from_goal(disks: int) -> dict[str, int]:
    goal = "C" * disks
    distances = {goal: 0}
    queue = deque([goal])

    while queue:
        positions = queue.popleft()
        for disk, target in legal_moves(positions):
            neighbor = apply_move(positions, disk, target)
            if neighbor not in distances:
                distances[neighbor] = distances[positions] + 1
                queue.append(neighbor)

    return distances


class HanoiSolverTests(unittest.TestCase):
    def test_known_board_returns_minimum_distance_and_first_move(self) -> None:
        result = HanoiSolver("CAA").solve()

        self.assertEqual(result.distance, 6)
        self.assertEqual(result.move, {"disk": 2, "from": "A", "to": "B"})

    def test_empty_and_completed_boards_need_no_move(self) -> None:
        for positions in ("", "C", "CCC", "C" * 64):
            with self.subTest(positions=positions):
                result = HanoiSolver(positions).solve()
                self.assertEqual(result.distance, 0)
                self.assertIsNone(result.move)

    def test_large_starting_board_is_not_expanded_into_move_list(self) -> None:
        for disks in (50, 64):
            with self.subTest(disks=disks):
                result = HanoiSolver("A" * disks).solve()
                self.assertEqual(result.distance, (1 << disks) - 1)
                self.assertEqual(
                    result.move,
                    {"disk": 1, "from": "A", "to": "B"},
                )

    def test_solver_does_not_mutate_input_and_repeated_calls_match(self) -> None:
        positions = "ABCABCB"
        original = positions
        solver = HanoiSolver(positions)

        first = solver.solve()
        second = solver.solve()

        self.assertEqual(positions, original)
        self.assertEqual(first, second)

    def test_matches_shortest_paths_for_every_state_up_to_six_disks(self) -> None:
        for disks in range(1, 7):
            distances = distances_from_goal(disks)
            self.assertEqual(len(distances), 3**disks)

            for positions, distance in distances.items():
                with self.subTest(disks=disks, positions=positions):
                    result = HanoiSolver(positions).solve()
                    self.assertEqual(result.distance, distance)

                    if distance == 0:
                        self.assertIsNone(result.move)
                        continue

                    self.assertIsNotNone(result.move)
                    move = result.move
                    assert move is not None
                    self.assertIn(
                        (move["disk"], move["to"]),
                        legal_moves(positions),
                    )
                    self.assertEqual(positions[move["disk"] - 1], move["from"])

                    next_positions = apply_move(
                        positions, move["disk"], move["to"]
                    )
                    self.assertEqual(distances[next_positions], distance - 1)


if __name__ == "__main__":
    unittest.main()
