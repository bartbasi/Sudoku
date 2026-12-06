class_name ActionResult
extends RefCounted
## What one press_digit, erase, undo or redo did.

## False means nothing happens (GDD Terms): no change, no sound, no undo step.
var applied: bool = false
## True for place, replace, cross and restore (GDD 3.4).
var click: bool = false
## The cell acted on and every cell whose marks changed, ascending.
var changed_cells: PackedInt32Array = PackedInt32Array()
var completed: bool = false
var full_board_conflict: bool = false
var hint_closed: bool = false
## Sudoku.group_cells indices (0 to 26), ascending, that this place or replace
## completed: nine different digits now, not so before. Empty for every other
## action. Filled for lesson sessions too.
var completed_groups: PackedInt32Array = PackedInt32Array()
## The cell the action acted on; the step's cell for undo and redo. -1 when
## nothing applied.
var cell: int = -1
## This place or replace was counted as a mistake (strict, GDD 25.2).
var mistake: bool = false
## And it was the third, so the puzzle is over (GDD 25.4).
var puzzle_over: bool = false
