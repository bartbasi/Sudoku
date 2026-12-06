class_name CustomCheck
extends RefCounted
## What CustomPuzzle.check() found out about typed in givens.

## One of CustomPuzzle.OK, BAD_INPUT, TOO_FEW, CONFLICT, NO_SOLUTION,
## MANY_SOLUTIONS or TOO_LONG.
var status: int = CustomPuzzle.BAD_INPUT
## For CONFLICT: every cell that shares a row, column or box with an equal
## digit, ascending. Empty for any other status.
var conflict_cells: PackedInt32Array = PackedInt32Array()
## For OK: the puzzle, ready to play. Null for any other status.
var puzzle: Puzzle = null
