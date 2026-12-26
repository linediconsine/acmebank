package solver

import (
	"fmt"
	"math"
	"testing"
)

func TestKnownBoard(t *testing.T) {
	result := NewHanoiSolver("CAA").Solve()
	if result.Distance.String() != "6" {
		t.Fatalf("distance = %s, want 6", result.Distance)
	}
	want := Move{Disk: 2, From: 'A', To: 'B'}
	if result.Move == nil || *result.Move != want {
		t.Fatalf("move = %+v, want %+v", result.Move, want)
	}
}

func TestCompletedBoards(t *testing.T) {
	for _, positions := range []string{"", "C", "CCC", repeat('C', 64)} {
		result := NewHanoiSolver(positions).Solve()
		if result.Distance.Sign() != 0 || result.Move != nil {
			t.Errorf("Solve(%q) = %+v, want completed result", positions, result)
		}
	}
}

func TestLargeStartingBoards(t *testing.T) {
	for _, disks := range []int{50, 64} {
		result := NewHanoiSolver(repeat('A', disks)).Solve()
		if result.Distance.Cmp(moveCount(disks)) != 0 {
			t.Errorf("%d disks: distance = %s", disks, result.Distance)
		}
		want := Move{Disk: 1, From: 'A', To: 'B'}
		if result.Move == nil || *result.Move != want {
			t.Errorf("%d disks: move = %+v, want %+v", disks, result.Move, want)
		}
	}
}

func TestSolverMatchesShortestPathForEverySmallState(t *testing.T) {
	for disks := 1; disks <= 6; disks++ {
		distances := distancesFromGoal(disks)
		if len(distances) != int(math.Pow(3, float64(disks))) {
			t.Fatalf("%d disks: got %d states", disks, len(distances))
		}

		for positions, distance := range distances {
			result := NewHanoiSolver(positions).Solve()
			if result.Distance.Int64() != int64(distance) {
				t.Errorf("%q: distance = %s, want %d", positions, result.Distance, distance)
				continue
			}

			if distance == 0 {
				if result.Move != nil {
					t.Errorf("%q: completed board returned move %+v", positions, result.Move)
				}
				continue
			}
			if result.Move == nil {
				t.Errorf("%q: missing move", positions)
				continue
			}

			next := applyMove(positions, *result.Move)
			if positions[result.Move.Disk-1] != result.Move.From {
				t.Errorf("%q: move source does not match board: %+v", positions, result.Move)
			}
			if distances[next] != distance-1 {
				t.Errorf("%q: move %+v does not reduce distance", positions, result.Move)
			}
		}
	}
}

func TestResultMutationDoesNotChangeMemo(t *testing.T) {
	solver := NewHanoiSolver("AAAA")
	first := solver.Solve()
	first.Distance.SetInt64(0)
	first.Move.Disk = 64

	second := solver.Solve()
	if second.Distance.String() != "15" || second.Move.Disk != 1 {
		t.Fatalf("mutated result leaked into memo: %+v", second)
	}
}

func BenchmarkSolve(b *testing.B) {
	for _, disks := range []int{5, 10, 20, 50, 64} {
		positions := repeat('A', disks)
		b.Run(fmt.Sprintf("%d_disks", disks), func(b *testing.B) {
			b.ReportAllocs()
			for b.Loop() {
				_ = NewHanoiSolver(positions).Solve()
			}
		})
	}
}

func repeat(value byte, count int) string {
	bytes := make([]byte, count)
	for index := range bytes {
		bytes[index] = value
	}
	return string(bytes)
}

func distancesFromGoal(disks int) map[string]int {
	goal := repeat('C', disks)
	distances := map[string]int{goal: 0}
	queue := []string{goal}

	for cursor := 0; cursor < len(queue); cursor++ {
		positions := queue[cursor]
		for _, move := range legalMoves(positions) {
			neighbor := applyMove(positions, move)
			if _, seen := distances[neighbor]; seen {
				continue
			}
			distances[neighbor] = distances[positions] + 1
			queue = append(queue, neighbor)
		}
	}
	return distances
}

func legalMoves(positions string) []Move {
	moves := []Move{}
	for _, source := range []byte{'A', 'B', 'C'} {
		diskIndex := indexByte(positions, source)
		if diskIndex == -1 {
			continue
		}
		for _, target := range []byte{'A', 'B', 'C'} {
			if source == target {
				continue
			}
			targetIndex := indexByte(positions, target)
			if targetIndex == -1 || targetIndex > diskIndex {
				moves = append(moves, Move{
					Disk: diskIndex + 1,
					From: source,
					To:   target,
				})
			}
		}
	}
	return moves
}

func applyMove(positions string, move Move) string {
	changed := []byte(positions)
	changed[move.Disk-1] = move.To
	return string(changed)
}

func indexByte(value string, target byte) int {
	for index := 0; index < len(value); index++ {
		if value[index] == target {
			return index
		}
	}
	return -1
}
