class_name CellEffect extends RefCounted
## One running board animation (docs/DESIGN_SYSTEM.md section 6). The caller
## drives progress with a Motion tween and asks BoardPainter.draw_effects to
## draw it on a layer above the board.

## GROUP is a cell of a group that a placement just completed (DESIGN_SYSTEM.md
## 11.8). The painter draws it from progress alone; the caller delays its start
## by step.
enum Kind { PLACE, ERASE, CROSS, RESTORE, COMPLETE, GROUP }

var cell: int
var digit: int
var kind: int
var progress: float                     # 0 to 1, driven by the caller with Motion timings
var step: int = 0                       # GROUP only: the cell's distance from the placed cell along its group, 0 to 8
