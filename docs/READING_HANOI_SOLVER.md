# Reading `HanoiSolver` for Python and JavaScript Developers

The source file is
[`backend/app/services/hanoi_solver.rb`](../backend/app/services/hanoi_solver.rb).
This guide explains it line by line and connects Ruby concepts to Python and
JavaScript.

## Ruby concepts used here

| Ruby concept | Python equivalent | JavaScript equivalent |
|---|---|---|
| `class HanoiSolver` | `class HanoiSolver:` | `class HanoiSolver {}` |
| `def initialize(...)` | `def __init__(self, ...):` | `constructor(...) {}` |
| `def solve` | Instance method with `self` | Class instance method |
| `@positions` | `self.positions` | `this.positions` |
| `private` | Naming convention (`_method`) or `__` name mangling | `#method` for a truly private field/method |
| `nil` | `None` | `null` |
| `false` | `False` | `false` |
| `{}` | `{}` (a dictionary) | `{}` (an object) |
| Array | `list` | `Array` |
| Symbol, such as `:move` | Usually a string such as `"move"` | String such as `"move"` |
| `Struct` | `namedtuple` or `dataclass` | A class or a plain object |

Ruby uses the result of the last expression in a method as the return value.
Explicit `return` is only needed when returning early, as in the base case here.
Python and JavaScript require `return` more often.

## Line-by-line

The line numbers refer to the current solver source.

### 1. Define the class

```ruby
class HanoiSolver
```

This starts a class definition. It is equivalent to `class HanoiSolver:` in
Python or `class HanoiSolver {` in JavaScript. Ruby stores the class in a
constant named `HanoiSolver`; in Ruby, names beginning with an uppercase letter
are constants.

### 2. Define the result object

```ruby
Result = Struct.new(:distance, :move, keyword_init: true)
```

`Struct.new` creates a small result class with `distance` and `move`
attributes. `keyword_init: true` means it is constructed with named values:

```ruby
Result.new(distance: 6, move: { disk: 2, from: "A", to: "B" })
```

This is similar to a Python `dataclass`:

```python
@dataclass
class Result:
    distance: int
    move: dict | None
```

In JavaScript, a plain object is close in everyday use:

```javascript
{ distance: 6, move: { disk: 2, from: "A", to: "B" } }
```

`:distance` and `:move` are Ruby symbols. A symbol is an immutable identifier
commonly used for property names, options, and hash keys.

### 3. Define the rod names

```ruby
RODS = %w[A B C].freeze
```

`%w[...]` is Ruby shorthand for an array of strings. Therefore:

```ruby
RODS == ["A", "B", "C"]
```

The name is uppercase because it is a constant. `.freeze` prevents this array
from being modified. Python's closest equivalent is a tuple, while JavaScript
would use a frozen array:

```javascript
const RODS = Object.freeze(["A", "B", "C"]);
```

### 4–8. Initialize an instance

```ruby
def initialize(positions)
  @positions = positions
  @memo = {}
end
```

Ruby calls `initialize` automatically when `HanoiSolver.new(...)` is used. It
is equivalent to Python's `__init__` or JavaScript's `constructor`.

`@positions` is an instance variable. Every solver object receives its own
`@positions` and `@memo`.

`positions` contains one rod letter per disk, smallest disk first. For example,
`"CAA"` means:

| Disk 1 (smallest) | Disk 2 | Disk 3 (largest) |
|:---:|:---:|:---:|
| C | A | A |

`@memo = {}` creates an empty hash used for memoization, meaning previously
calculated subproblems are remembered. It is like a Python `dict` or
JavaScript `Map`, although this code uses Ruby's ordinary hash.

### 10–12. Expose the public `solve` method

```ruby
def solve
  solve_prefix(@positions.length, "C")
end
```

`solve` calls the recursive helper with the complete disk count and target rod
`"C"`.

Ruby strings have a `.length` property-like method, written as
`@positions.length`. Python uses `len(positions)`, while JavaScript uses
`positions.length`.

Because `solve_prefix(...)` is the final expression in this method, its result
is automatically returned.

### 14. Make the remaining methods private

```ruby
private
```

Methods declared after `private` are internal implementation details and can be
called by the object without an explicit receiver. Calling
`solver.solve_prefix(...)` from outside the class is not allowed.

Python has no equivalent by default; `_solve_prefix` is only a convention,
and `__solve_prefix` applies name mangling. JavaScript can use a private
`#solvePrefix` method.

### 16. Define the recursive helper

```ruby
def solve_prefix(count, target)
```

This method solves the first `count` disks with the supplied target rod. Each
recursive call handles one fewer disk.

Unlike Python and JavaScript, Ruby does not require parentheses in a method
call when the arguments are unambiguous:

```ruby
solve_prefix(3, "C")
solve_prefix 3, "C" # also valid Ruby
```

### 17–19. Handle the base case

```ruby
if count.zero?
  return Result.new(distance: 0, move: nil)
end
```

If no disks remain, the problem is already complete: zero moves and no next
move. The explicit `if` makes the stopping condition easy to see. Ruby's `nil`
corresponds to Python's `None` and JavaScript's `null`.

### 21–24. Look up a previously calculated result

```ruby
memo_key = [ count, target ]
if @memo.key?(memo_key)
  return @memo[memo_key]
end
```

`[count, target]` is an array containing the subproblem's identity. It is used
as a hash key, similar to a tuple key in Python. JavaScript objects do not
accept array values as structurally equal keys, so a `Map` with a string key or
a nested map would be used.

The explicit `key?` check has this JavaScript equivalent:

```javascript
if (memo.has(key)) {
  return memo.get(key);
}
```

This avoids recalculating the same subproblem.

### 26–31. Choose the route for the largest disk

```ruby
source = @positions[count - 1]
if source == target
  result = solve_prefix(count - 1, target)
else
  result = solve_moving_largest_disk(count, source, target)
end
```

Ruby and JavaScript both use `array[index]`; `count - 1` works because the
disk count is one greater than the string's zero-based index. If the largest
disk is already on the target rod, only the smaller disks need solving.
Otherwise, a separate method keeps the more complex moving-disk logic readable.

### 33–34. Save and return the result

```ruby
@memo[memo_key] = result
```

This is the final expression in `solve_prefix`, so the stored result is also
returned.

### 36–38. Find the spare rod and count the smaller-disk moves

```ruby
def solve_moving_largest_disk(count, source, target)
  spare = (RODS - [ source, target ]).first
  smaller_disk_moves = 2**(count - 1) - 1
```

`RODS - [ source, target ]` performs array subtraction. It removes the source and
target, leaving the third rod. `.first` retrieves that remaining value. The
second expression calculates the minimum `2^(count - 1) - 1` moves needed to
transfer the smaller tower.

Python conceptually uses a set difference:

```python
spare = next(iter(set(RODS) - {source, target}))
```

JavaScript could use:

```javascript
const spare = RODS.filter(rod => rod !== source && rod !== target)[0];
```

### 40–50. Build direct and indirect results

```ruby
direct_prefix = solve_prefix(count - 1, spare)
direct_result = Result.new(
  distance: direct_prefix.distance + 1 + smaller_disk_moves,
  move: direct_prefix.move || { disk: count, from: source, to: target }
)

indirect_prefix = solve_prefix(count - 1, target)
indirect_result = Result.new(
  distance: indirect_prefix.distance + 2 + 2 * smaller_disk_moves,
  move: indirect_prefix.move || { disk: count, from: source, to: spare }
)
```

The direct strategy first gathers the smaller disks on the spare rod. The
indirect strategy first gathers them on the target and may move the largest
disk twice. Each result records both its total distance and its first move.

`a || b` means “use `a` unless it is `false` or `nil`; otherwise use `b`.”
Therefore, an existing smaller-disk move comes first, or the largest-disk move
is used when the smaller prefix is already complete.

### 52–57. Return the shorter route

```ruby
if direct_result.distance <= indirect_result.distance
  direct_result
else
  indirect_result
end
```

This explicit branch states the decision in the same form as Python or a
JavaScript `if` statement. Ruby returns the selected value automatically.

Ruby uses `end` instead of indentation or braces to close these blocks.
Indentation remains important for human readability, while `end` is what Ruby
uses syntactically.

The final `end` on line 59 closes the `HanoiSolver` class.

## How a call flows

For this call:

```ruby
result = HanoiSolver.new("CAA").solve
```

Ruby performs the equivalent of:

```text
new object
  -> initialize("@positions = CAA", "@memo = {}")
  -> solve
  -> solve_prefix(3, "C")
  -> recursively solve and memoize smaller subproblems
  -> return Result(distance: 6, move: { disk: 2, from: "A", to: "B" })
```

## Important JavaScript and Python differences

1. Ruby returns the final expression automatically; JavaScript and Python
   normally require an explicit `return`.
2. Ruby has instance variables prefixed with `@`, not `self.` or `this.`.
3. Ruby hashes, symbols, and arrays are distinct concepts. Python and
   JavaScript commonly represent the same data with dictionaries/objects and
   string keys.
4. Ruby blocks and `end` replace the braces used by JavaScript or significant
   indentation used by Python.
5. Methods declared after `private` become private in Ruby. Access from outside
   the class is enforced by the language.
6. Ruby's explicit `@memo.key?` lookup makes the cache behavior readable.
   JavaScript would normally express the equivalent with `Map.has`.
7. The solver itself is language-independent in concept: recursion,
   memoization, a base case, and comparing two strategies.
