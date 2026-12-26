package solver

import "math/big"

type Move struct {
	Disk int
	From byte
	To   byte
}

type Result struct {
	Distance *big.Int
	Move     *Move
}

type memoKey struct {
	count  int
	target byte
}

type HanoiSolver struct {
	positions string
	memo      map[memoKey]Result
}

func NewHanoiSolver(positions string) *HanoiSolver {
	return &HanoiSolver{
		positions: positions,
		memo:      make(map[memoKey]Result),
	}
}

func (s *HanoiSolver) Solve() Result {
	return s.solvePrefix(len(s.positions), 'C')
}

func (s *HanoiSolver) solvePrefix(count int, target byte) Result {
	if count == 0 {
		return Result{Distance: new(big.Int)}
	}

	key := memoKey{count: count, target: target}
	if result, found := s.memo[key]; found {
		return cloneResult(result)
	}

	source := s.positions[count-1]
	var result Result
	if source == target {
		result = s.solvePrefix(count-1, target)
	} else {
		result = s.solveMovingLargestDisk(count, source, target)
	}

	s.memo[key] = cloneResult(result)
	return result
}

func (s *HanoiSolver) solveMovingLargestDisk(count int, source, target byte) Result {
	spare := findSpareRod(source, target)
	smallerDiskMoves := moveCount(count - 1)

	directPrefix := s.solvePrefix(count-1, spare)
	directResult := Result{
		Distance: addMoveCounts(directPrefix.Distance, one, smallerDiskMoves),
		Move:     firstMove(directPrefix.Move, count, source, target),
	}

	indirectPrefix := s.solvePrefix(count-1, target)
	indirectResult := Result{
		Distance: addMoveCounts(
			indirectPrefix.Distance,
			two,
			mulByTwo(smallerDiskMoves),
		),
		Move: firstMove(indirectPrefix.Move, count, source, spare),
	}

	if directResult.Distance.Cmp(indirectResult.Distance) <= 0 {
		return directResult
	}
	return indirectResult
}

func findSpareRod(source, target byte) byte {
	for _, rod := range []byte{'A', 'B', 'C'} {
		if rod != source && rod != target {
			return rod
		}
	}
	panic("source and target rods must differ")
}

func firstMove(prefix *Move, disk int, from, to byte) *Move {
	if prefix != nil {
		move := *prefix
		return &move
	}
	return &Move{Disk: disk, From: from, To: to}
}

var (
	one = big.NewInt(1)
	two = big.NewInt(2)
)

func moveCount(disks int) *big.Int {
	return new(big.Int).Sub(new(big.Int).Lsh(big.NewInt(1), uint(disks)), one)
}

func addMoveCounts(values ...*big.Int) *big.Int {
	total := new(big.Int)
	for _, value := range values {
		total.Add(total, value)
	}
	return total
}

func mulByTwo(value *big.Int) *big.Int {
	return new(big.Int).Mul(value, two)
}

func cloneResult(result Result) Result {
	cloned := Result{Distance: new(big.Int).Set(result.Distance)}
	if result.Move != nil {
		move := *result.Move
		cloned.Move = &move
	}
	return cloned
}
