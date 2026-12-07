# Sudoku: Architecture

Owner: Development Manager. Status: Phase 3, 2026-10-12, updated for Bart's Hard Stop 2 answers. Every area builds against this contract in Phase 3. If you need it changed, ask the Development Manager; never change another area's code to fit.

Read with docs/GDD.md (the rules), docs/DESIGN_SYSTEM.md (the look, and the skin token table), docs/LESSONS.md (lesson content) and CLAUDE.md (ownership and standing rules).

## 1. Shape of the game

```
           ui (App autoload, screens, save)            lessons (player, list)
                 |            \                            /       |
                 |             board (PlayArea: BoardView, NumberPad, BoardController)
                 |            /         |                          |
              design (Theme, Icons, Motion)   skins (GameSkin, Skins autoload, BoardPainter)
                 |                              |
                 +----------- core (rules, no Nodes) -------------+
                                    |
                               puzzles (solvers, generator; uses core Hint only)
              audio (Audio autoload): called by board and ui, depends on nothing
```

Dependency rules:

- core depends on nothing in src/.
- puzzles depends only on core (`Board`, `Hint` and `Sudoku`, from Phase 3).
- skins depends on core (read only: `Board` mark values, `GameSession.Mode`).
- design depends on skins (`GameSkin`).
- board depends on core, skins, design and audio.
- lessons depends on core, puzzles (tests only), board and design.
- ui depends on everything above. Nothing depends on ui except through the `App` autoload's public API (section 11).
- audio depends on nothing.

## 2. Conventions

- Godot 4.7.2, GDScript, statically typed. Untyped declarations are compile errors.
- Every public class has a `class_name`. Never reuse a Godot class name: the skin class is `GameSkin` because Godot already has `Skin`.
- core and puzzles classes extend `RefCounted`, never touch Nodes, the SceneTree, files or singletons, and hold no shared mutable state. They are safe to call from a worker thread.
- Cells are indexed 0 to 80 in code: `cell = row * 9 + col`, rows and columns 0 to 8, top left is 0. Boxes are 0 to 8 in reading order. Docs and lesson data use the GDD's 1-based `rXcY` names; only the lesson loader converts them.
- Digits are 1 to 9. 0 means empty.
- A grid is a `PackedInt32Array` of 81 ints, 0 to 9.
- Candidate marks are a `PackedByteArray` of 729 bytes, `index = cell * 9 + digit - 1`.
- Levels are ints: 0 Beginner, 1 Easy, 2 Medium, 3 Hard, 4 Expert (`Levels` constants).
- Technique ids are StringNames from GDD 11.3: `last_empty_cell`, `hidden_single`, `naked_single`, `pointing`, `claiming`, `naked_pair`, `hidden_pair`, `naked_triple`, `hidden_triple`, `x_wing`, `y_wing`, `swordfish`, `xyz_wing`, plus `wrong_digit` and `fallback` for hints.
- Signals use past tense or `_pressed` names and always list typed arguments, as below.
- Data that goes to disk uses `to_dict() -> Dictionary` and `static func from_dict(data: Variant) -> <Class>` that validates every field (section 12).
- Units: one canvas unit is one dp on every device. Every size in DESIGN_SYSTEM.md (dp) is used as written, and fonts are sized in the same units. `ScreenMetrics.apply_dp_scale` sets this up at startup and on every window resize (section 8). Nothing else scales the UI.

## 3. Autoloads

Registered in project.godot by the Development Manager, in this order:

| Name | Script | Owner | Purpose |
| --- | --- | --- | --- |
| `Skins` | res://src/skins/skin_service.gd | grid-cell-artist | Current skin and the list of built-in skins |
| `Audio` | res://src/audio/audio_service.gd | audio-dev | The click |
| `App` | res://src/ui/app.gd | ui-systems-dev | Settings, stats, lesson progress, the puzzle in progress, saving, navigation, Android lifecycle |

No other autoloads. core and puzzles never reference an autoload.

## 4. core (src/core, core-logic-dev)

### Sudoku (static helpers)

```gdscript
class_name Sudoku extends RefCounted
const CELLS := 81
static func row(cell: int) -> int
static func col(cell: int) -> int
static func box(cell: int) -> int
static func cell_at(row: int, col: int) -> int
static func peers(cell: int) -> PackedInt32Array          # the 20 peers, ascending, cached
static func group_cells(group: int) -> PackedInt32Array   # 0 to 8 boxes, 9 to 17 rows, 18 to 26 columns: the GDD 11.1 search order
static func is_grid(grid: PackedInt32Array) -> bool       # 81 values, each 0 to 9
static func is_complete_solution(grid: PackedInt32Array) -> bool
```

### Levels and Scoring

```gdscript
class_name Levels extends RefCounted
const BEGINNER := 0
const EASY := 1
const MEDIUM := 2
const HARD := 3
const EXPERT := 4
const COUNT := 5
static func name_of(level: int) -> String                # "Beginner" ... "Expert"
static func is_valid(level: int) -> bool

class_name Scoring extends RefCounted                     # GDD 9 and 10.3
static func points(level: int) -> int                     # 100, 200, 400, 700, 1000
static func par_seconds(level: int) -> int                # 480, 720, 1200, 1800, 2700
static func hint_cost(level: int) -> int                  # points / 5
static func live_score(level: int, hints_bought: int) -> int
static func time_bonus(level: int, seconds: int) -> int
static func final_score(level: int, hints_bought: int, seconds: int) -> int
```

### Board

```gdscript
class_name Board extends RefCounted
enum Mark { OPEN = 0, CROSSED_HAND = 1, RESTORED_HAND = 2, CROSSED_AUTO = 3 }
var givens: PackedInt32Array      # 81, 0 where not given
var digits: PackedInt32Array      # 81, givens and placed digits, 0 where empty
var marks: PackedByteArray        # 729, Mark values; kept for every non-given cell, also under a placed digit
static func create(givens: PackedInt32Array) -> Board
func is_given(cell: int) -> bool
func digit(cell: int) -> int
func mark(cell: int, digit: int) -> int
func is_crossed(cell: int, digit: int) -> bool            # CROSSED_HAND or CROSSED_AUTO
func is_ruled_out(cell: int, digit: int) -> bool          # a peer holds digit (GDD Terms)
func conflict_cells() -> PackedInt32Array                 # every cell, givens included, that clashes (GDD 6.1)
func is_conflict(cell: int) -> bool
func is_full() -> bool
func is_solved() -> bool                                  # full and no conflict
func duplicate_board() -> Board
func to_dict() -> Dictionary
static func from_dict(data: Variant) -> Board             # null if invalid
```

`Board` has no rules about undo or Auto Cross. Only `GameSession` changes a board during play; lessons may set up a starting position directly (section 10).

### Hint (data only)

```gdscript
class_name Hint extends RefCounted
var technique: StringName
var technique_name: String          # shown to the player, for example "Hidden single"
var text: String                    # one or two sentences, GDD 10.2
var lesson_title: String            # "Lesson: Hidden single", or "" when none
var targets: PackedInt32Array       # cells
var reasons: PackedInt32Array       # cells
var placement_cell: int = -1        # for a placement step
var placement_digit: int = 0
var eliminations: PackedInt32Array  # mark indices (cell * 9 + digit - 1) the step crosses
func to_dict() -> Dictionary
static func from_dict(data: Variant) -> Hint
```

### UndoStep and ActionResult

```gdscript
class_name UndoStep extends RefCounted
enum Kind { PLACE, REPLACE, ERASE, CROSS, RESTORE }
var kind: int
var cell: int
var old_digit: int
var new_digit: int
var mark_changes: PackedInt32Array  # triples: mark index, old Mark, new Mark (player and Auto Cross changes)
func to_dict() -> Dictionary
static func from_dict(data: Variant) -> UndoStep

class_name ActionResult extends RefCounted
var applied: bool = false           # false means "nothing happens" (GDD Terms)
var click: bool = false             # true for place, replace, cross, restore (GDD 3.4)
var changed_cells: PackedInt32Array
var completed: bool = false
var full_board_conflict: bool = false
var hint_closed: bool = false

class_name CompletionResult extends RefCounted   # what the completion screen shows (GDD 12)
var level: int
var seconds: int
var points_after_hints: int
var time_bonus: int
var final_score: int
var hints_used: int
var new_best: int                                # Stats.NEW_BEST_* bits
```

### GameSession

The whole state of one puzzle or one lesson board, and every rule that changes it: GDD sections 2 to 10 and 12.

```gdscript
class_name GameSession extends RefCounted
enum Mode { PLACE = 0, CROSS_OUT = 1 }

signal board_changed(cells: PackedInt32Array)
signal selection_changed(cell: int)
signal mode_changed(mode: int)
signal score_changed(score: int)
signal hint_changed(hint: Hint)              # null when the hint closes
signal undo_available_changed(available: bool)
signal full_board_conflict()
signal completed(final_seconds: int, final_score: int)

var puzzle_id: String                         # "" for a lesson
var level: int                                # -1 for a lesson (no score, no hints)
var solution: PackedInt32Array                # empty for a lesson
var board: Board
var mode: int
var selected: int                             # -1 when no cell is selected
var auto_cross: bool
var elapsed: float                            # seconds
var hints_bought: int
var hint: Hint                                # null when none on screen
var is_completed: bool

static func create(puzzle_id: String, level: int, givens: PackedInt32Array, solution: PackedInt32Array, auto_cross: bool) -> GameSession
static func for_lesson(board: Board, mode: int, selected: int) -> GameSession   # Auto Cross off, no score, no hints

func select(cell: int) -> void
func set_mode(mode: int) -> void
func toggle_mode() -> void
func press_digit(digit: int) -> ActionResult  # Place or Cross Out per mode (GDD 3.2)
func erase() -> ActionResult
func undo() -> ActionResult
func can_undo() -> bool
func set_auto_cross(on: bool) -> void         # GDD 5; not an undo step
func add_time(seconds: float) -> void         # ignored after completion
func elapsed_seconds() -> int
func score() -> int                           # live score, GDD 9.2
func hint_cost() -> int
func can_buy_hint() -> bool                   # GDD 10.4
func buy_hint(new_hint: Hint) -> bool         # charges and shows it; false if not allowed
func close_hint() -> void
func time_bonus() -> int                      # after completion
func final_score() -> int                     # after completion
func peer_cells() -> PackedInt32Array         # of the selected cell
func same_digit_cells() -> PackedInt32Array   # GDD 2.3, empty unless the selected cell holds a digit
func to_dict() -> Dictionary                  # everything in GDD 14, including undo history and the hint on screen
static func from_dict(data: Variant) -> GameSession   # null if anything is invalid
func save_snapshot() -> Dictionary            # to_dict() with "undo" holding a shallow copy of the steps; cheap, main thread
static func snapshot_to_dict(snapshot: Dictionary) -> Dictionary   # equals to_dict() at snapshot time; safe on a worker
                                              # thread, because recorded undo steps are never changed
```

Signal order: an action that changes the board emits `board_changed` first, then `completed` or `full_board_conflict`. `set_auto_cross` emits `board_changed` with every cell whose marks it changed, so the board redraws at once (GDD 5.1). `hints_bought` stays between 0 and 5, so the score can never go below zero.

Rules the session owns, all from the GDD: Place, replace, erase, cross and restore; taps that do nothing; Auto Cross rules 1 to 3 including rings under placed digits; undo steps that include Auto Cross changes, and Auto Cross running again after an undo; conflicts; completion the moment a placement leaves a full board with no conflict; the full board message; the hint closing on place, replace, erase and undo; score never below zero. The session never reads the solution except to store it for hints.

### Settings, Stats, LessonProgress

```gdscript
class_name Settings extends RefCounted
var sound: bool = true
var skin_id: StringName = &"pop_light"
var auto_cross: bool = false
var first_launch_answered: bool = false
var last_level: int = Levels.EASY                    # the level of the last puzzle started; PLAY starts here (Bart 2026-10-14)
var show_candidates: bool = true                      # false hides the ring on the play screen (Bart 2026-10-14, GDD Show candidates)
func to_dict() -> Dictionary
static func from_dict(data: Variant) -> Settings     # an invalid field takes its default; never null
                                                     # (last_level must be an int, or a float with no fraction, inside Levels.is_valid)

class_name Stats extends RefCounted                   # GDD 13
const NEW_BEST_TIME := 1
const NEW_BEST_SCORE := 2
func started(level: int) -> int
func completed_count(level: int) -> int
func best_time(level: int) -> int                    # -1 until the first completion
func average_time(level: int) -> int                 # -1 until the first completion, rounded half up
func best_score(level: int) -> int                   # -1 until the first completion
func record_start(level: int) -> void
func record_completion(level: int, seconds: int, score: int, puzzle_id: String = "") -> int
                                                                      # bitmask of NEW_BEST_* per GDD 12.1, computed from
                                                                      # the bests before this completion; ties and a level's
                                                                      # first completion give no bit
func has_completed(puzzle_id: String) -> bool       # true if it is the last completed id counted; a repeat of that id
func last_completed_id() -> String                   # is not counted again (saved as "last_completed"; reset keeps it)
func reset(in_progress_level: int) -> void           # -1 when no puzzle is in progress
func to_dict() -> Dictionary
static func from_dict(data: Variant) -> Stats        # defaults if invalid; never null

class_name LessonProgress extends RefCounted
func is_finished(lesson_id: String) -> bool
func mark_finished(lesson_id: String) -> bool        # true the first time
func finished_count() -> int
func to_dict() -> Dictionary
static func from_dict(data: Variant) -> LessonProgress   # keeps only ids matching ^lesson_[0-9]{2}$
```

## 5. puzzles (src/puzzles, puzzle-engine-dev)

Fixed in the Phase 2 task brief and built in Phase 2:

```gdscript
class_name Puzzle extends RefCounted
var id: String
var level: int
var seed: int
var givens: PackedInt32Array
var solution: PackedInt32Array
var hardest: StringName

class_name PuzzleId extends RefCounted
static func make(level: int, seed: int) -> String     # "<version>.<level>.<seed>", version 1
static func parse(id: String) -> Dictionary           # {"version", "level", "seed"} or {} if malformed

class_name SeededRng extends RefCounted               # our own PRNG, same output on every platform

class_name Solver extends RefCounted
static func count_solutions(grid: PackedInt32Array, limit: int = 2) -> int
static func solve(grid: PackedInt32Array) -> PackedInt32Array   # empty if none

class_name GradeResult extends RefCounted
var solved: bool
var level: int                 # -1 if stuck
var hardest: StringName
var step_count: int
var technique_counts: Dictionary

class_name TechniqueSolver extends RefCounted
static func grade(givens: PackedInt32Array) -> GradeResult

class_name PuzzleGenerator extends RefCounted
static func generate(level: int, seed: int) -> Puzzle   # deterministic, one solution, grades at level
static func generate_with_stats(level: int, seed: int) -> Dictionary   # {"puzzle", "attempts"}, for the timing tool
```

Built in Phase 2 beyond the fixed list, and part of the contract from now on:

- Seeds run from 0 to 4294967295 (`PuzzleId.MAX_SEED`). `generate` uses the low 32 bits of the seed and clamps the level to 0 to 4, so every returned id parses. `PuzzleId.VERSION` is 1. `parse` accepts only the exact form `make` writes (version 1, ASCII digits, no leading zeros, signs or spaces).
- `GradeResult`: a full valid grid gives solved, level 0 and an empty `hardest`; `technique_counts` lists only techniques used; when stuck, `hardest` is the hardest technique used before getting stuck.
- `TechniqueSolver` also has an instance API for the hint finder: `load_givens`, `load_state(cells, candidates)`, `run(max_level)`, `solves(max_level)`, `find_step(max_level)`, `apply_step`, `step_technique`, `step_cell`, `step_digit`, `step_eliminations`, `get_cells`, `get_candidates`, `result`, `technique_count`, `hardest_technique`, `is_solved`, static `technique_id`, and the constants `TECHNIQUES`, `TECHNIQUE_LEVELS`, `NO_STEP`, `MAX_LEVEL`.
- Inside X-Wing and Swordfish the search goes digit by digit, rows before columns for each digit, as documented in technique_solver.gd (a refinement GDD 11.1 allows).
- `SeededRng`: `set_seed`, `next_u32`, `next_int`, `shuffle`. `src/puzzles/grid_tables.gd` holds constant lookup tables (no class_name).
- Fixed copies of puzzles 1.0.1 and 1.4.1 in tests/puzzles catch any generator change that would break old ids. Changing the generator's output for a seed requires a new `PuzzleId.VERSION`.

Added in Phase 3:

```gdscript
class_name NextStep extends RefCounted                 # GDD 10.1 and 10.2
static func find(solution: PackedInt32Array, board: Board) -> Hint
# 1. a placed digit that differs from the solution (first in reading order): technique wrong_digit
# 2. otherwise the technique solver's next step not already done on the ring
# 3. otherwise the fallback
# Fills technique_name, text, lesson_title, targets, reasons, placement or eliminations.

static func placements_by(grid: PackedInt32Array, technique: StringName) -> Array[Vector2i]
# Every placement (x = cell, y = digit) that this one technique finds on this grid
# with candidates computed from the digits only. Used by the lesson data test.

class_name PuzzleSource extends RefCounted
const EXPERT_BANK_SIZE := 1000
static func pick_seed(level: int, random_u32: int) -> int
# Beginner to Hard: random_u32 itself (0 to PuzzleId.MAX_SEED). Expert: 1 + random_u32 % EXPERT_BANK_SIZE.
# App passes randi(); the function holds no state.
static func get_puzzle(level: int, seed: int) -> Puzzle
# Beginner to Hard: PuzzleGenerator.generate(level, seed).
# Expert with a seed from 1 to EXPERT_BANK_SIZE: the givens come from the bank, the solution from Solver.solve.
# Any other Expert seed, or a bank line that fails validation: PuzzleGenerator.generate(4, seed). Never crashes.
# Safe on a worker thread. Same level and seed always give the same puzzle.
```

Expert bank (Bart, Hard Stop 2). `src/puzzles/expert_bank.gd` (no class_name, preloaded by path) holds one constant: line k is the 81 givens, as the digits 0 to 9, of `PuzzleGenerator.generate(4, k)` for k from 1 to `EXPERT_BANK_SIZE`. It is code, not a data file, so nothing is read from disk. It is written only by `tools/puzzles/build_expert_bank.gd` (puzzle-engine-dev) and never edited by hand. A bank line is used only if it is exactly 81 ASCII digits and `Solver.count_solutions` gives exactly 1. The puzzle it gives has the normal id `"1.4.<k>"` and `hardest` from `TechniqueSolver.grade`. Tests check a sample of lines against the generator and check that every line is valid.

Givens floor (Bart, Hard Stop 2). Beginner and Easy puzzles keep at least the number of givens GDD section 11 sets for them; the generator stops removing givens there. There are no symmetric givens in v1. This changes the output of version 1 for Beginner and Easy seeds. Nothing has shipped and no save exists, so `PuzzleId.VERSION` stays 1 and the fixed copy of 1.0.1 in tests/puzzles is replaced once, in this change. The output for Medium, Hard and Expert must not change (the 1.4.1 fixed copy and the bank prove it).

`find` should be fast enough for the main thread on an Expert board (target under 50 ms on a phone). If it is not, the play screen runs it on a worker thread like this: pass a copy of the board (`duplicate_board`), keep Hint disabled while it runs, and when it returns, if the session's board changed in the meantime, throw the result away and look again before calling `buy_hint`. The player pays once, for a hint that matches the board.

## 6. skins (src/skins, grid-cell-artist; skin data by senior-graphic-designer)

### GameSkin and the skin files

```gdscript
class_name GameSkin extends Resource
@export var id: StringName
@export var display_name: String
@export var is_dark: bool
# Then one @export per row of the "Skin tokens" table in docs/DESIGN_SYSTEM.md,
# with exactly that name and type (Color or float). No other properties.
```

- `src/skins/game_skin.gd`: the class, owned by grid-cell-artist. It is generated by hand from the DESIGN_SYSTEM.md table. A test checks that every table row is a property and that both skin files set every property.
- `src/skins/pop_light.tres` and `src/skins/pop_dark.tres`: the values, owned by senior-graphic-designer. Ids `pop_light` (the default) and `pop_dark`.
- The contrast checker in tools/design/ reads these two files from Phase 3 on.

### Skins autoload

```gdscript
# res://src/skins/skin_service.gd, autoload "Skins"
signal skin_changed(skin: GameSkin)
const DEFAULT_ID := &"pop_light"
var current: GameSkin
func all() -> Array[GameSkin]                        # in display order: pop_light, pop_dark
func get_skin(id: StringName) -> GameSkin            # null if unknown
func apply(id: StringName) -> void                   # unknown ids fall back to DEFAULT_ID; emits skin_changed
```

### BoardPainter

The board drawing code. It draws a state; it holds no rules and handles no input.

```gdscript
class_name BoardDrawState extends RefCounted
var digits: PackedInt32Array
var givens: PackedInt32Array
var marks: PackedByteArray
var selected: int = -1
var mode: int = 0                       # GameSession.Mode
var peers: PackedInt32Array
var same_digit: PackedInt32Array
var conflicts: PackedInt32Array
var hint_targets: PackedInt32Array
var hint_reasons: PackedInt32Array
var hint_crosses: PackedInt32Array      # mark indices (cell * 9 + digit - 1) the hint says to cross (Hint.eliminations)
var lesson_marks: PackedInt32Array      # cells a lesson screen points at
var locked: bool = false                # completed board
var show_ring: bool = true              # false: draw no candidate and no X, except each candidate in hint_crosses that shows open (open or restored by hand),
                                        # drawn in its hint look; digits, highlights and conflicts are unchanged

class_name CellEffect extends RefCounted
enum Kind { PLACE, ERASE, CROSS, RESTORE, COMPLETE }
var cell: int
var digit: int
var kind: int
var progress: float                     # 0 to 1, driven by the caller with Motion timings

class_name BoardPainter extends RefCounted
static func board_square(rect: Rect2) -> Rect2                          # largest centered square
static func cell_rect(square: Rect2, cell: int, skin: GameSkin) -> Rect2
static func cell_at(square: Rect2, point: Vector2, skin: GameSkin) -> int   # -1 outside the cells
func draw_board(canvas: CanvasItem, square: Rect2, state: BoardDrawState, skin: GameSkin) -> void
func draw_effects(canvas: CanvasItem, square: Rect2, effects: Array[CellEffect], skin: GameSkin) -> void
```

The painter highlights each candidate in `hint_crosses` that is still shown open in its cell, in the look DESIGN_SYSTEM.md gives it (Bart, Hard Stop 2). A candidate already crossed is drawn as usual.

Ring layout A (reading rows) is the only layout. The hand X, the knockout outline and the Auto Cross mark follow DESIGN_SYSTEM.md. Performance target: a full redraw of a busy board under 8 ms on this laptop, redraws only when something changes, never one node per cell or candidate.

## 7. design (src/design, ui-motion-artist)

```gdscript
class_name ThemeFactory extends RefCounted
static func build(skin: GameSkin) -> Theme
# Built-in font only. Type variation names are constants here, one per style in DESIGN_SYSTEM.md,
# for example ThemeFactory.PAD_KEY, ThemeFactory.HINT_BUTTON, ThemeFactory.TITLE.
# Screens set theme_type_variation to these constants and never set colors, sizes or fonts themselves.

class_name Icons extends RefCounted
static func draw(canvas: CanvasItem, icon: StringName, rect: Rect2, color: Color) -> void
# icons: undo, erase, mode_place, mode_cross_out, hint, pause, play, settings, back, close, check, lock, coffee

class_name IconView extends Control
@export var icon: StringName
# draws Icons.draw with the theme's font color for its type variation; redraws on theme change

class_name Layout extends RefCounted
# The layout constants of DESIGN_SYSTEM.md section 4.6 (header height, band height, gaps, pad sizes, margins),
# in dp, as constants. PlayArea, the ui screens and the lesson player all read these; nobody repeats a number.
# Window shapes (DESIGN_SYSTEM.md 4.11, Bart Phase 6: split screen allowed, foldables lay out well):
enum Arrangement { STACKED, SIDE, TOO_SMALL }
static func stacked_board(content: Rect2, skin: GameSkin) -> float   # board side when stacked, 0 if it cannot stack
static func side_board(content: Rect2, skin: GameSkin) -> float      # board side with the side column, 0 if it cannot
static func arrangement(content: Rect2, skin: GameSkin) -> int       # content = safe rect minus page_margin on every side
# These must give the same answers as tools/design/layout_model.gd on every window it checks.

class_name Motion extends RefCounted
# durations and easing from DESIGN_SYSTEM.md as constants, plus helpers that return the Tween they start
static func press(node: CanvasItem) -> Tween
static func appear(node: CanvasItem) -> Tween
static func disappear(node: CanvasItem) -> Tween
static func effect_tween(owner: Node, effect: CellEffect, on_step: Callable) -> Tween

# res://src/design/app_icon.gd (no class_name; preloaded by path)
static func draw_full(canvas: CanvasItem, rect: Rect2) -> void
static func draw_background(canvas: CanvasItem, rect: Rect2) -> void
static func draw_foreground(canvas: CanvasItem, rect: Rect2) -> void
static func draw_monochrome(canvas: CanvasItem, rect: Rect2) -> void
static func foreground_outline(rect: Rect2) -> PackedVector2Array
```

How the look reaches the screen: at startup and on every `Skins.skin_changed`, `App` sets `get_tree().root.theme = ThemeFactory.build(Skins.current)`. Board drawing reads `Skins.current` directly and redraws on `skin_changed`. Skins switch live.

## 8. board (src/board and scenes/board, board-input-dev)

```gdscript
class_name BoardAction extends RefCounted
enum Kind { CELL, PAD, MODE, ERASE, UNDO }
var kind: int
var cell: int = -1
var digit: int = 0

class_name BoardView extends Control            # scenes/board/board_view.tscn
signal cell_pressed(cell: int)
var session: GameSession                        # set by the owner; the view listens to its signals
var show_ring: bool = true                      # copied into BoardDrawState.show_ring; setting it redraws
var lesson_marks: PackedInt32Array
func cell_rect_global(cell: int) -> Rect2       # for hint panel placement and lesson pointers
func play_effect(kind: int, cell: int, digit: int) -> void

class_name NumberPad extends Control            # scenes/board/number_pad.tscn: mode toggle, digits 1 to 9, Erase, Undo
signal digit_pressed(digit: int)
signal mode_pressed()
signal erase_pressed()
signal undo_pressed()
func set_mode(mode: int) -> void
func set_undo_enabled(enabled: bool) -> void
func set_locked(locked: bool) -> void           # after completion
func set_mode_visible(visible: bool) -> void    # false hides the mode toggle (Show candidates off); layout per DESIGN_SYSTEM.md
func control_rect_global(control: StringName) -> Rect2   # &"mode", &"erase", &"undo", &"pad:<d>", for lesson pointers

class_name BoardController extends Node
signal action_applied(action: BoardAction, result: ActionResult)
signal action_rejected(action: BoardAction)     # only when a gate refuses it
var gate: Callable                              # optional: func(action: BoardAction) -> bool; lessons set it
func setup(session: GameSession, view: BoardView, pad: NumberPad) -> void
# Maps input to the session: cell -> select, pad -> press_digit, mode -> toggle_mode,
# erase -> erase, undo -> undo. Plays Audio.play_click() when result.click.
# Starts the matching CellEffect. Keeps the pad's mode and Undo state in step with the session.

class_name PlayArea extends Control             # scenes/board/play_area.tscn: BoardView + NumberPad + BoardController
var view: BoardView
var pad: NumberPad
var controller: BoardController
func setup(session: GameSession) -> void
func set_show_candidates(on: bool) -> void      # view.show_ring = on and pad.set_mode_visible(on); lessons never call it
func band_rect_global() -> Rect2                # the band above the board (DESIGN_SYSTEM.md 4.6): the play screen puts the
                                                # level sticker there, and lessons put their lesson card there. The hint
                                                # panel covers the screen's header row and the band together (DESIGN_SYSTEM.md 7.6)
func set_band_height(height: float) -> void     # the lesson player sizes the band to its card (DESIGN_SYSTEM.md 4.8);
                                                # the play screen leaves the Layout default
var header_height: float                       # play screen: Layout.HEADER_ROW; lessons: 0
func arrangement() -> int                       # Layout.Arrangement for the current rect
func header_rect_global() -> Rect2              # where the play screen puts its header row (HUD)
func info_zone_rect_global() -> Rect2           # header row plus band, minus space_s at the bottom: the hint panel
                                                # and the full board message cover exactly this
# PlayArea receives the whole safe rect and applies page_margin on all four sides (DESIGN_SYSTEM.md 4.11).
# STACKED: header row, band, board, gap, pad. SIDE: board on the left, a side column (header row, band, pad)
# on the right. TOO_SMALL: laid out stacked with sizes clamped at zero; the App shows the too small layer.
# Lays out the board and pad inside its own rect per DESIGN_SYSTEM.md: touch targets of 48 dp or more,
# fits and works at 320 by 568 dp, readability judged at 360 dp wide (Bart, Hard Stop 1; GDD AT-66).

class_name ScreenMetrics extends RefCounted
static func apply_dp_scale(window: Window) -> void   # called by App at startup and on size_changed: sets
                                                     # window.content_scale_size to the window size in dp, so one unit is one dp.
                                                     # Density: DisplayServer.screen_get_dpi() / 160 on Android; 1.0 on desktop,
                                                     # where the default window is 411 by 914 px (a typical phone in dp)
static func safe_rect(viewport: Viewport) -> Rect2   # the device safe area, in units (dp)
static func px_per_unit() -> float                   # device pixels per unit, for snapping lines to whole pixels
```

Input works with touch and mouse. Direct tapping on ring slots is not in v1. The board never decides a rule: it asks the session and draws what the session says.

## 9. audio (src/audio, audio-dev)

```gdscript
# res://src/audio/audio_service.gd, autoload "Audio"
var enabled: bool = true          # App sets it from Settings.sound
func play_click() -> void         # no-op when disabled

class_name ClickSynth extends RefCounted
static func build(mix_rate: int = 44100) -> AudioStreamWAV   # 50 to 90 ms, soft attack, quick decay, peak below full scale
```

## 10. lessons (src/lessons and scenes/lessons, lessons-dev; data by lesson-designer)

### Lesson data format

One JSON file per lesson: `src/lessons/data/lesson_01.json` to `lesson_05.json`, UTF-8. Loaded only with `FileAccess` and `JSON.parse_string`, validated field by field; nothing in the data can create an object or run code.

```json
{
  "format": 1,
  "id": "lesson_02",
  "number": 2,
  "title": "The ring and Cross Out",
  "subtitle": "Cross out what a cell cannot be",
  "solution": "314752698968431257...",
  "screens": [
    {
      "board": "3..7...9...8..12...",
      "start": {
        "selected": "r5c5",
        "mode": "cross_out",
        "placed": { "r2c3": 4 },
        "crossed": { "r5c5": [3, 9] }
      },
      "marked_cells": ["r4c5", "r7c5"],
      "marked_controls": ["mode"],
      "text": "A column can have each digit only once, too. This column has a 4 and a 6. Cross out 4 and 6.",
      "goal": {
        "order": "any",
        "steps": [ { "action": "pad", "digit": 4 }, { "action": "pad", "digit": 6 } ],
        "technique": ""
      },
      "next": { "start": "Cross out 4 and 6.", "after": { "pad:4": "Now cross out 6.", "pad:6": "Now cross out 4." } },
      "praise": "Nice work. The column is done.",
      "wrong": [
        { "match": { "action": "pad", "digits": [3, 9], "crossed": true }, "text": "{d} already has an X. Tapping it again would bring it back. {next}" },
        { "match": { "action": "pad", "digits": [2] }, "text": "Yes, this box has a 2. We will get to the box next. {next}" },
        { "match": { "action": "cell", "cells": ["r4c5"] }, "text": "That is the 4 in the column. Use the number pad to cross out digits. {next}" },
        { "match": { "action": "cell", "cells": "other" }, "text": "Keep this cell selected. {next}" },
        { "match": { "action": "mode" }, "text": "Stay in Cross Out mode for now. {next}" }
      ],
      "fallback": "{next}"
    }
  ]
}
```

Field rules:

- `board`: 81 characters, `1` to `9` for givens and `.` for empty, row by row. `solution`: 81 digits, one full solution consistent with every screen's board (lesson boards need not have a unique solution).
- Cells are `rXcY` strings, 1-based, as in LESSONS.md.
- `start.selected`: a cell (a given is allowed) or `null`. `start.mode`: `place` or `cross_out`. `placed`: digits placed by the player before the screen; they count as digits everywhere, including the data test. `crossed`: candidates already crossed by hand; they need not be ruled out (lesson 2 presets a wrong cross on purpose). All optional except `mode`.
- `marked_controls`: any of `mode`, `erase`, `undo`, `pad`, `pad:1` to `pad:9`.
- `goal.order`: `any` or `sequence`. `goal.steps`: each is `{ "action": "cell", "cell": "r5c5" }`, `{ "action": "pad", "digit": 9 }`, `{ "action": "mode" }`, `{ "action": "erase" }` or `{ "action": "undo" }`. A pad step means what it means in the current mode (cross or restore in Cross Out, place in Place) on the selected cell. Each step counts once.
- `goal.technique`: for a step that places a digit, the technique from GDD 11.3 that proves it (`last_empty_cell`, `hidden_single`, `naked_single`); otherwise empty.
- `next` (optional): fills `{next}`. If the most recent step done has an entry in `after` (keyed `pad:<d>`, `cell:rXcY`, `mode`, `erase` or `undo`), that text is used; otherwise `start` is used, which covers the moment before any step and any stage the data does not name.
- The gate checks each tap against the goal first: a tap that completes a step not yet done is right. Each step counts once, so repeating a step already done (for example tapping the already selected goal cell again) is a wrong tap. Only then is the `wrong` list checked.
- `wrong`: checked in order, first match wins. A match names an `action` and optionally `digits`, `cells` (a list, or `"other"` for any cell not named in an earlier entry or in the goal) and `crossed` (true or false: whether that digit is crossed in the selected cell at the moment of the tap). `{d}` is the tapped digit. No match uses `fallback`.
- Any tap that is not part of the step's answer is wrong and changes nothing: board, ring, selection and mode stay as they were (GDD 15.4, LESSONS.md section 8).
- Once a screen's answer is complete, the praise line and Next show, and every other tap on the board, the pad and the controls is ignored, with no text, until the player taps Next.

### Classes

```gdscript
class_name LessonScreen extends RefCounted     # one validated screen, cells already converted to indices
class_name Lesson extends RefCounted
var id: String
var number: int
var title: String
var subtitle: String
var solution: PackedInt32Array
var screens: Array[LessonScreen]

class_name LessonLibrary extends RefCounted
static func load_all() -> Array[Lesson]        # every file in src/lessons/data/, sorted by number; invalid files skipped with push_error
static func parse(json_text: String) -> Lesson # null if invalid; used by load_all and the tests

class_name LessonPlayer extends Control        # scenes/lessons/lesson_player.tscn, uses PlayArea with a gate
signal finished(lesson_id: String)             # the last step's answer is done (GDD 15.4)
signal closed()
func start(lesson: Lesson) -> void

class_name LessonsScreen extends Control       # scenes/lessons/lessons_screen.tscn: the list, with finished marks
```

Each screen builds its board with `Board.create`, applies `placed` and `crossed` directly, and wraps it with `GameSession.for_lesson`. The gate compares each `BoardAction` with the goal and the `wrong` list.

The lesson data test (tests/lessons) checks every file. Each screen's position is its `board` plus its `placed` digits. The test checks: the file parses; every position is legal and solvable and consistent with `solution`; preset `crossed` digits are not checked against the rules; every cell and control name is valid; every cross step crosses a digit that is ruled out in that cell at that moment and every restore step restores one that is not; every placement step's cell and digit appear in `NextStep.placements_by(grid, technique)` for the named technique.

## 11. ui (src/ui and scenes/ui, ui-systems-dev)

### App autoload

```gdscript
# res://src/ui/app.gd, autoload "App"
signal settings_changed()
signal stats_changed()
signal session_changed(session: GameSession)        # null when no puzzle is in progress
signal generation_started(level: int)
signal generation_finished(session: GameSession)

var settings: Settings
var stats: Stats
var lessons: LessonProgress
var session: GameSession                            # null when none

func has_puzzle_in_progress() -> bool
func start_new_puzzle(level: int) -> void           # picks seed = PuzzleSource.pick_seed(level, randi()), runs PuzzleSource.get_puzzle on a worker thread,
                                                    # creates the session, records Started, saves, emits generation_finished
func abandon_puzzle() -> void                       # deletes the saved puzzle and its undo history, sets session to null,
                                                    # emits session_changed(null); stats unchanged (GDD 13.2)
func on_puzzle_completed() -> CompletionResult      # GDD 12 order: records stats (new best bits first), deletes the saved
                                                    # puzzle, sets session to null, emits session_changed(null), and returns
                                                    # what the completion screen shows
func set_sound(on: bool) -> void
func set_skin(id: StringName) -> void
func set_auto_cross(on: bool) -> void               # also applies to the session in progress
func reset_stats() -> void
func record_lesson_finished(lesson_id: String) -> void
func answer_first_launch() -> void
func set_show_candidates(on: bool) -> void          # saves settings, emits settings_changed; turning it off with a session in
                                                    # Cross out calls session.set_mode(PLACE) and saves the session.
                                                    # The play screen applies settings.show_candidates to its PlayArea on open
                                                    # and on settings_changed
func save_session() -> void
func goto(screen: StringName, payload: Variant = null) -> void
func go_back() -> void
func play_now() -> void                             # PLAY on the title screen (GDD 15.0): first launch offer if not yet
                                                    # answered; else the puzzle in progress (goto PLAY); else
                                                    # start_new_puzzle(settings.last_level). Ignored while generating.

const TITLE: StringName = &"title"                  # scenes/ui/title_screen.tscn, a root screen; attach_host opens it
const INFO: StringName = &"info"                    # scenes/ui/info_screen.tscn, pushed over the title screen
const ABOUT: StringName = &"about"                  # scenes/ui/about_screen.tscn, pushed over the title screen, main menu, pause menu or Settings
```

`start_new_puzzle(level)` sets `settings.last_level = level` and saves the settings when it starts generating. Back on the main menu when it is the only screen opens the title screen (`goto(TITLE)`); Back on the title screen saves and quits. The first launch offer's Skip calls `answer_first_launch()` and then `play_now()`. The first launch offer is no longer a root screen: `play_now()` pushes it over the title screen, so Back on it returns to the title screen without answering (GDD 15.3).

The About screen reads the version from `ProjectSettings` `application/config/version` and the open source notices from `Engine.get_license_text()`, `Engine.get_copyright_info()` and `Engine.get_license_info()` at run time; no notice text is copied into the repo.

The About screen also reads res://NOTICE and res://COPYING (the game's GPL notice and license, shipped through the export include_filter) with FileAccess and shows them before the engine notices; a missing file is skipped.

The Buy me a coffee button (`UiKit.coffee_button()` on the title screen, main menu, pause menu, Settings, completion screen and About card, and the coffee cup icon button under Pause on the play screen, which calls `show_pause()` first) calls `App.open_support_page()`, which calls `link_opener.call(SUPPORT_URL)`. `SUPPORT_URL` is `"https://buymeacoffee.com/playinc"`, the only copy of that address; `link_opener` is `Callable(OS, &"shell_open")` and tests replace it with a recorder. On Android this starts a view intent for the browser, which needs no permission. This is the only thing in the game that opens anything outside it; the game has no network code.

Screens (scenes/ui, one scene and script each): title (PLAY, MENU, INFO, ABOUT, Buy me a coffee; MENU calls goto(MAIN_MENU)), info, about (Back returns to the screen it was opened from: title, main menu, pause menu or Settings), main menu (Continue, New puzzle, Lessons | Stats, Settings | About, Buy me a coffee), level select, play (HUD, PlayArea, coffee cup under Pause, pause menu with Resume, Settings, Menu, About and Buy me a coffee, hint panel, full board message, new puzzle confirm), completion (Play again, Menu, Buy me a coffee), stats, settings (sound, Show candidates, Auto Cross, skin picker, Reset Stats with confirmation, About, Buy me a coffee), first launch offer. The lessons list and lesson player are lessons-dev's scenes, opened through `App.goto(&"lessons")` and `App.goto(&"lesson", lesson)`.

The play screen drives the timer: it calls `session.add_time(delta)` in `_process` while the puzzle screen is showing and neither the pause menu nor another screen covers it. The hint panel and the full board message do not stop the timer (GDD 8). The Hint button calls `NextStep.find(session.solution, session.board)` and then `session.buy_hint(hint)` (section 5 if `find` runs on a worker thread).

Saving the puzzle in progress (GDD 14). `App.save_session()` writes `puzzle.json`, and runs:
- on the session's `board_changed` (every board change and undo), `mode_changed` and `hint_changed` (a hint bought or closed);
- after `set_auto_cross`;
- when the play screen is left, and on every lifecycle event below.
`save_session` never writes a session whose `is_completed` is true, and does nothing when `session` is null, so a finished puzzle can never come back as Continue (GDD 12, AT-51).

Auto Cross has one source of truth: `settings.auto_cross`. On resume and whenever the setting changes, App calls `session.set_auto_cross(settings.auto_cross)`, so the session's copy can never differ from the setting.

New puzzle (GDD 15.2): with a puzzle in progress, Start new in the confirm dialog calls `abandon_puzzle()` and then `start_new_puzzle(level)`. Keep playing changes nothing.

Android lifecycle in `App._notification`: on `NOTIFICATION_APPLICATION_PAUSED`, `NOTIFICATION_APPLICATION_FOCUS_OUT` and `NOTIFICATION_WM_CLOSE_REQUEST`, save everything and open the pause menu if a puzzle is showing. On `NOTIFICATION_WM_GO_BACK_REQUEST`, go back one screen; on the play screen Back opens the pause menu, and in the pause menu Back resumes (GDD 8).

Window shapes (GDD 2.4 and 8.1, DESIGN_SYSTEM.md 4.11). App re-checks `Layout.arrangement` on every `size_changed`. Entering TOO_SMALL shows the too small layer above every screen, and on the play screen opens the pause menu (timer stops) and calls `save_session()`. While the layer shows, Back in the pause menu does nothing; elsewhere Back does what the screen underneath does. A puzzle that finishes generating while too small opens paused. Leaving TOO_SMALL removes the layer and shows the screen underneath as it was left. App exposes `check_window()`, `apply_window(safe: Rect2)`, `is_too_small()` and `too_small_layer()`; `SaveWriter.queue(path, data, max_bytes, convert := Callable())` runs `convert` (here `GameSession.snapshot_to_dict` on `session.save_snapshot()`) on the worker. project.godot sets `application/config/quit_on_go_back=false`.

The first launch answer is stored in `settings.json` (`Settings.first_launch_answered`). If that file is unreadable the lesson 1 offer shows once more, which is harmless.

## 12. save (src/save, ui-systems-dev)

Four files in `user://`, each its own part, so damage to one never loses the others (GDD 14):

| File | Contents | Class |
| --- | --- | --- |
| user://settings.json | `Settings.to_dict()` | Settings |
| user://stats.json | `Stats.to_dict()` | Stats |
| user://lessons.json | `LessonProgress.to_dict()` | LessonProgress |
| user://puzzle.json | `GameSession.to_dict()`, absent when no puzzle is in progress | GameSession |

Every file is `{"format": 1, "data": {...}}`.

```gdscript
class_name SaveStore extends RefCounted
const MAX_BYTES_PUZZLE := 2097152                # 2 MiB since 1.2 (was 16 MiB): read and write; 20,000 undo steps are about 761 KB
const MAX_BYTES_OTHER := 262144                  # 256 KiB for settings, stats and lessons
static func read(path: String, max_bytes: int) -> Variant   # the "data" value, or null when missing, too large, not JSON, or the wrong format
static func write(path: String, data: Dictionary, max_bytes: int = MAX_BYTES_PUZZLE) -> bool
# atomic: write path + ".tmp", flush, close, then rename over path. Refuses data over max_bytes (UTF-8 bytes),
# so the last valid file stays. App writes through SaveWriter (src/save/save_writer.gd), which serializes and
# writes on a worker thread, at most once per frame; lifecycle events and leaving the play screen write at once.
static func remove(path: String) -> void
```

Rules (security, checked by the security reviewer):

- JSON only, through Godot's `JSON` class. Never `str_to_var`, `bytes_to_var`, `ResourceLoader`, `load()` or anything that can create objects from file data.
- `from_dict` validates every field: type, range, array length, allowed values, and cross checks (a session's digits agree with its givens; its solution is a complete valid grid that agrees with its givens; undo steps reference valid cells and marks; `hints_bought` is 0 to 5; a saved hint has cells 0 to 80, mark indices 0 to 728 and a technique id from section 2). Invalid data falls back to defaults, or to no puzzle in progress, and never crashes.
- Undo steps are stored compactly (flat int arrays, not one dictionary per mark change). A test saves and loads a session with a 20,000 step undo history and checks it stays under `MAX_BYTES_PUZZLE`.
- `user://` only. No other paths.

## 13. Platform (platform-dev)

- Name Sudoku. Android package `io.github.bartbasi.sudoku`. Portrait only. Compatibility renderer.
- Stretch mode `canvas_items`, aspect `expand`, base size 411 by 914 with no window override, so the desktop window is a typical phone in dp. `ScreenMetrics.apply_dp_scale` makes one unit one dp on every device.
- Export only game files: exclude `tests/*`, `tools/*`, `docs/*`, `build/*`. The lesson data is JSON, not a Godot resource, so the export preset must include `src/lessons/data/*.json` explicitly (and the bank file, if Bart picks one).
- No Android permissions in debug or release.
- Launcher icons are rendered at build time from `src/design/app_icon.gd` into build/ and never committed.
- Two export presets: "Android" (prebuilt template; the debug APK and the signed release APK) and "Android AAB" (Gradle build, the Play bundle). Both carry the same options. The Gradle template is unpacked into `android/`, which git and Godot ignore. Release signing reads the upload key from outside the repo (docs/release.md).
- No boot splash image; a plain background color from Pop.

## 14. Main flows

- **Place a digit:** NumberPad `digit_pressed` -> BoardController (gate if any) -> `session.press_digit` -> session emits `board_changed`, then maybe `completed` -> BoardView redraws and plays the effect -> controller plays the click -> App saves on `board_changed` (never a completed session).
- **New puzzle:** level select -> confirm dialog if one is in progress (Start new calls `App.abandon_puzzle`) -> `App.start_new_puzzle` -> worker thread `PuzzleSource.get_puzzle` -> `GameSession.create` with `settings.auto_cross` -> `Stats.record_start` -> save -> play screen.
- **Hint:** Hint button (enabled only when `can_buy_hint`) -> `NextStep.find` -> `session.buy_hint` -> `hint_changed` -> BoardView marks targets and reasons and highlights the candidates to cross (`hint.eliminations`), the hint panel shows the text.
- **Completion:** `session.completed` -> `App.on_puzzle_completed` (stats, delete the save, session null) -> completion screen shows the returned `CompletionResult`: level, time, score parts, hints used and any New best label.
- **Resume:** App startup -> `SaveStore.read` -> `GameSession.from_dict` -> `session.set_auto_cross(settings.auto_cross)` -> title screen; PLAY (or Continue on the main menu) opens it.
- **PLAY:** title screen -> `App.play_now` -> first launch offer once, else the play screen with the puzzle in progress, else `start_new_puzzle(settings.last_level)`.
- **Skin change:** settings -> `App.set_skin` -> `Skins.apply` -> `skin_changed` -> App rebuilds the theme, boards redraw.
- **Lesson step:** NumberPad or BoardView -> BoardController -> gate (LessonPlayer) -> right taps apply to the lesson session; wrong taps show text and change nothing.

## 15. Tests

`tests/<area>/test_*.gd`, one folder per area, owned by that area's developer, run with `timeout 900 godot --headless --path . --script res://tests/run_tests.gd`. After a fresh clone run `godot --headless --path . --import` once so class names resolve. Phase 3 requires: core covers every GDD rule and every pure-logic acceptance test; puzzles covers the generator, grading, every technique, the givens floor, the next-step finder and the Expert bank; lessons covers every lesson file; save covers corrupt, truncated, wrong-typed and out-of-range data; skins covers the token table against GameSkin and both skin files.

## 16. Ownership notes added by this contract

- src/skins/: the scripts belong to grid-cell-artist; `pop_light.tres` and `pop_dark.tres` belong to senior-graphic-designer.
- scenes/lessons/ holds the lessons list and the lesson player (lessons-dev).
- docs/GENERATION_TIMING.md belongs to puzzle-engine-dev.
- `ScreenMetrics` (src/board) is used by every screen.

## 17. Version 1.1 (2026-12-02, the overnight update)

Added by the Development Manager under Bart's go ahead of 2026-12-02 (CLAUDE.md). Everything in sections 1 to 16 stays true unless a line here says otherwise. Rules for the player are in GDD sections 17 to 21, the look is in DESIGN_SYSTEM.md section 11. Where this section names an older class, the lines here are added to it; nothing is removed.

### 17.1 The features, in one place

| Feature | Rule in short | Areas |
| --- | --- | --- |
| Scoreboard | The ten best final scores per level, the ten best overall, and the total of every final score. Each entry keeps score, level, time, hints, date and whether it was a daily puzzle. Order: higher score, then shorter time, then the older entry. Reset stats clears it. | core, ui, save |
| Daily puzzles | Five puzzles per date, one per level, from `DailyPuzzle`. Playable for any date from 2026-01-01 to today. A date is done when at least one of its five is solved. A date counts for the streak only if its first solve happened on that date. | core, puzzles, ui, save |
| Trophies | Twenty, listed in 17.4. Earned once, kept for good, Reset stats keeps them. | core, design, ui, save |
| Digit counts | Each digit key shows how many of that digit are missing from the board (9 minus the cells holding it, never under 0). At 0 the key looks done and still works. Play screen only, not lessons. | board, design |
| Group flash | A place or replace that leaves a row, column or box holding nine different digits, when it did not before, flashes those cells and plays the group chime. Never reads the solution. Works in lessons too. | core, skins, board, design, audio |
| Fanfare and confetti | The placement that solves a puzzle plays the click and then the win fanfare, with no group flash or chime, and the completion screen throws confetti once. | audio, board, design, ui |
| Light candidates | A Settings switch, off by default, that draws the candidate ring in light grey (17.10; Bart, 2026-12-02). | core, skins, board, ui |
| Skins | Five built in: `pop_light` (default), `pop_dark`, `pop_mint`, `pop_grape`, `pop_ocean`. | core, skins, design, ui |
| Navigation | Main menu: Continue; New puzzle and Daily; Lessons and Scores; Settings and About; coffee. Scores opens the records screen (tabs Top 10, Stats, Trophies). | ui |

### 17.2 core additions (core-logic-dev)

```gdscript
class_name CalDate extends RefCounted                  # calendar dates as "YYYY-MM-DD" strings; pure integer math, no engine clock
const MIN_YEAR := 2000
const MAX_YEAR := 2199
static func is_valid(date: Variant) -> bool            # a String of exactly that form naming a real day in MIN_YEAR to MAX_YEAR
static func make(year: int, month: int, day: int) -> String   # "" when it is not a real day in range
static func year_of(date: String) -> int               # 0 when invalid; month_of and day_of the same
static func month_of(date: String) -> int
static func day_of(date: String) -> int
static func day_number(date: String) -> int            # days since 2000-01-01, which is 0; -1 when invalid
static func from_day_number(number: int) -> String     # "" when out of range
static func add_days(date: String, days: int) -> String   # "" when the input is invalid or the result leaves the range
static func weekday(date: String) -> int               # 0 Monday to 6 Sunday; -1 when invalid (2000-01-01 was a Saturday, 5)
static func days_in_month(year: int, month: int) -> int   # 0 when the month is not 1 to 12
static func month_name(month: int) -> String           # "January" to "December", "" otherwise
static func short_month_name(month: int) -> String     # "Jan" to "Dec"
static func label(date: String) -> String              # "2 Dec 2026"; "" when invalid
# Valid dates compare correctly as plain strings (a < b).

class_name ScoreEntry extends RefCounted
var score: int = 0
var level: int = 0
var seconds: int = 0
var hints: int = 0
var date: String = ""                                  # CalDate string, or "" when the clock gave none
var daily: bool = false
func to_dict() -> Dictionary
static func from_dict(data: Variant) -> ScoreEntry     # null if invalid (level 0 to 4, score 0 to twice the level's points,
                                                       # seconds 0 to 1e9, hints 0 to 5, date "" or valid)

class_name Scoreboard extends RefCounted
const PER_LEVEL := 10
const OVERALL := 10
func add(entry: ScoreEntry) -> int                     # adds to the total; returns its place 1 to 10 in its level's list, 0 if it did not make it
func top(level: int) -> Array[ScoreEntry]              # best first; empty for a level outside 0 to 4
func top_overall() -> Array[ScoreEntry]                # the OVERALL best across the five lists, same order rule
func total_score() -> int                              # sum of every score ever added, capped at DataCheck.MAX_EXACT
func entry_count() -> int
func reset() -> void                                   # clears the lists and the total
func to_dict() -> Dictionary
static func from_dict(data: Variant) -> Scoreboard     # never null; an invalid entry is dropped, lists are re-sorted and cut to PER_LEVEL,
                                                       # a total below the sum of the kept entries is raised to it

class_name DailyLog extends RefCounted                 # which daily puzzles were solved (GDD 18)
const MAX_DAYS := 4000
func record(date: String, level: int, seconds: int, score: int, today: String) -> bool
        # Keeps the better result for that date and level (higher score, then shorter time). The date becomes "on time"
        # only if this is its first solve and date == today. Returns true when this is the date's first solve.
        # Ignored (false) for an invalid date or level, or once MAX_DAYS other dates are stored.
func is_done(date: String) -> bool                     # at least one level solved
func is_on_time(date: String) -> bool
func is_level_done(date: String, level: int) -> bool
func levels_done(date: String) -> int                  # 0 to 5
func best_score(date: String, level: int) -> int       # -1 when not solved
func best_seconds(date: String, level: int) -> int     # -1 when not solved
func days_done() -> int
func days_done_in_month(year: int, month: int) -> int
func is_month_full(year: int, month: int) -> bool      # every day of that month done
func has_full_month() -> bool
func current_streak(today: String) -> int              # on time days in a row ending today, or ending yesterday when today is not done yet
func best_streak() -> int                              # the longest run of on time days ever stored
func to_dict() -> Dictionary
static func from_dict(data: Variant) -> DailyLog       # never null; invalid days are dropped

class_name Trophies extends RefCounted                 # GDD 19
const IDS: Array[StringName]                           # the twenty ids of 17.4, in display order
static func title_of(id: StringName) -> String
static func description_of(id: StringName) -> String
func is_earned(id: StringName) -> bool
func earned_date(id: StringName) -> String             # "" when not earned or earned without a date
func earned_count() -> int
func award(id: StringName, date: String) -> bool       # true the first time; false for an unknown id or one already earned
func to_dict() -> Dictionary
static func from_dict(data: Variant) -> Trophies       # never null; unknown ids and invalid dates are dropped

class_name TrophyRules extends RefCounted
static func earned_now(stats: Stats, daily: DailyLog, lessons_finished: int, lesson_count: int, last: CompletionResult) -> Array[StringName]
        # Every trophy whose condition (17.4) holds right now, in IDS order. last is the puzzle just completed, or null
        # (after a lesson is finished). The caller awards the ones not yet earned. Checked at completion, after a lesson, and once when the saves are loaded at startup (`last` null: the quiet award of GDD 19.3, with nothing announced).
```

Added to existing core classes:

```gdscript
# Settings
const SKIN_IDS: Array[StringName] = [&"pop_light", &"pop_dark", &"pop_mint", &"pop_grape", &"pop_ocean"]

# GameSession
var daily_date: String = ""          # the date of a daily puzzle, "" for any other puzzle. Set by App right after create().
                                     # Saved as "daily" in to_dict(), save_snapshot() and snapshot_to_dict(); from_dict() takes a
                                     # missing key as "" (older saves) and rejects anything that is not "" or a valid CalDate.

# ActionResult
var completed_groups: PackedInt32Array   # Sudoku.group_cells indices (0 to 26), ascending, that this place or replace
                                         # completed: nine different digits now, not so before. Empty for every other action.
                                         # Filled for lesson sessions too.

# Board
func digit_counts() -> PackedInt32Array  # 10 ints: index d is the number of cells holding digit d (index 0 is the empty cells)
func is_group_complete(group: int) -> bool   # nine different digits

# CompletionResult
var rank: int = 0                        # place 1 to 10 on its level's scoreboard list, 0 when it did not make it
var total_score: int = 0                 # Scoreboard.total_score() after this puzzle
var daily_date: String = ""              # set for a daily puzzle
var streak: int = 0                      # DailyLog.current_streak(today) after this puzzle, for a daily puzzle
var first_solve_of_day: bool = false     # for a daily puzzle: the date was not done before
var new_trophies: Array[StringName] = [] # earned by this completion, in Trophies.IDS order

# Stats
func total_completed() -> int            # sum over the five levels
# record_start() also forgets the last completed id. The guard is only for a finished puzzle that comes back after a kill between
# the stats write and the delete of its save; that puzzle is resumed, never started. A puzzle that is started again on purpose
# (a daily puzzle replayed, GDD 18.6) has the same id and must count.
```

core stays free of Nodes, files, singletons and the engine clock: App passes today's date in.

### 17.3 puzzles addition (puzzle-engine-dev)

```gdscript
class_name DailyPuzzle extends RefCounted              # GDD 18
const FIRST_DATE := "2026-01-01"
static func seed_for(date: String, level: int) -> int
        # Beginner to Hard: a SeededRng seeded from the day number and the level gives next_u32(). Expert:
        # 1 + (day_number mod PuzzleSource.EXPERT_BANK_SIZE), so it always comes from the bank. -1 for an invalid date or level.
        # The same on every device, for good: a fixed copy of a few dates in tests/puzzles catches any change.
static func puzzle_id_for(date: String, level: int) -> String   # PuzzleId.make(level, seed_for(date, level)); "" when invalid
static func is_playable(date: String, today: String) -> bool    # both valid and FIRST_DATE <= date <= today
```

A daily puzzle is an ordinary puzzle: `PuzzleSource.get_puzzle(level, DailyPuzzle.seed_for(date, level))`, with the ordinary id. Only `GameSession.daily_date` marks it as a daily.

### 17.4 The trophies

Ids in display order (four rows of five). Conditions use the stats as they stand after the completion was recorded.

| Id | Title | Earned when |
| --- | --- | --- |
| `first_solve` | First solve | One puzzle solved, any level |
| `solve_beginner` | Beginner | A Beginner puzzle solved |
| `solve_easy` | Easy | An Easy puzzle solved |
| `solve_medium` | Medium | A Medium puzzle solved |
| `solve_hard` | Hard | A Hard puzzle solved |
| `solve_expert` | Expert | An Expert puzzle solved |
| `all_levels` | Full set | A puzzle solved at each of the five levels |
| `no_hints` | On my own | The puzzle just solved used no hint |
| `expert_no_hints` | Sharp mind | The puzzle just solved is Expert and used no hint |
| `speedy` | Speedy | The puzzle just solved took half its level's par time or less |
| `high_score` | Four digits | The puzzle just solved scored 1000 or more |
| `solved_10` | Ten down | 10 puzzles solved in all |
| `solved_50` | Fifty club | 50 puzzles solved in all |
| `solved_100` | Century | 100 puzzles solved in all |
| `daily_first` | Daily player | One daily date done |
| `streak_3` | Three in a row | Best streak of 3 or more |
| `streak_7` | Full week | Best streak of 7 or more |
| `streak_30` | Thirty days | Best streak of 30 or more |
| `full_month` | Whole month | Every day of one calendar month done |
| `graduate` | Graduate | Every lesson finished |

"Solved in all" and the per level counts come from `Stats`, so after Reset stats they count from zero again, but a trophy already earned stays. The lead game designer may reword titles and writes the descriptions; ids and conditions change only through this table.

### 17.5 skins and design additions

- `CellEffect.Kind` gains `GROUP` (a cell of a group that just became complete; `digit` is the cell's digit). `BoardPainter.draw_effects` draws it; the look and timing are in DESIGN_SYSTEM.md section 11 (`Motion.GROUP_FLASH`, `Motion.GROUP_STAGGER`).
- `CellEffect` gains `var step: int = 0`: for `GROUP`, the cell's distance from the placed cell along its group, 0 to 8 (for a box, the distance in reading order). `BoardView.play_effect` takes it as an optional fourth argument `step: int = 0`. `Motion.effect_tween` holds that cell's flash at progress 0 for `Motion.PLACE + step * Motion.GROUP_STAGGER` after the input, so the whole flash ends inside 400 ms and no caller adds a delay of its own. The painter draws from `progress` alone. Other kinds ignore `step`.
- `Skins.all()` returns the five skins in the order of `Settings.SKIN_IDS`. `GameSkin` gains the tokens DESIGN_SYSTEM.md section 1 adds for 1.1 (medals, calendar and pad count), and all five skin files set every token.
- `Icons` gains `trophy`, `calendar`, `flame`, `star`, `medal` and `next` (DESIGN_SYSTEM.md 11.11).
- New in src/design (ui-motion-artist):

```gdscript
class_name Badges extends RefCounted
static func draw(canvas: CanvasItem, id: StringName, rect: Rect2, skin: GameSkin, earned: bool) -> void
        # One trophy badge, drawn in code, for every id in Trophies.IDS. Not earned: the locked look. Unknown id: draws nothing.
static func draw_medal(canvas: CanvasItem, place: int, rect: Rect2, skin: GameSkin) -> void
        # The Top 10 medal for place 1, 2 or 3 (gold, silver, bronze, with the number on it). Any other place draws nothing.

class_name BadgeView extends Control       # draws Badges.draw for its id; redraws on theme change
var trophy_id: StringName
var earned: bool

class_name Confetti extends Control        # full rect, mouse filter ignore; pieces drawn in code from the skin's palette
func burst() -> void                       # throws the pieces once and stops processing when the last one is gone
func is_running() -> bool
```

- `ThemeFactory` gains the role `ROLE_PAD_COUNT` and the variations DESIGN_SYSTEM.md section 5 and 11 name: `CELEBRATE_STICKER_LABEL`, `CALENDAR_CARD`, `TAB_BUTTON`, `BUTTON_HALF`, `BUTTON_HALF_PRIMARY`, `DAY_BUTTON`, `DAY_BUTTON_DONE`, `DAY_BUTTON_ALL`, `BADGE_BUTTON`, `PAD_KEY_PLACE_DONE`, `PAD_KEY_CROSS_DONE`.
- `Motion` gains `GROUP_FLASH`, `GROUP_STAGGER`, `TROPHY_IN`, `TROPHY_STAGGER` and `CONFETTI` (DESIGN_SYSTEM.md section 6). `Motion.effect_delay(effect: CellEffect) -> float` gives the start delay of an effect (GROUP and COMPLETE have one) and `Motion.effect_duration(kind: int) -> float` its length. A GROUP flash has its own slot per cell, so it does not cut the placed cell's PLACE effect short; any later effect of another kind on that cell ends both.
- The trophies grid shows the ids in `Trophies.IDS` order, four columns in a narrow window and five from 380 dp wide (DESIGN_SYSTEM.md 11.3). "Four rows of five" in 17.4 is the order only.

### 17.6 board additions (board-input-dev)

```gdscript
# NumberPad
func set_remaining(counts: PackedInt32Array) -> void   # 9 ints (index d - 1 is what digit d still needs, 0 to 9) shows the counts;
                                                       # an empty array hides them (the default, and what lessons keep)
func remaining(digit: int) -> int                      # -1 while the counts are hidden

# BoardController
var show_counts: bool = false          # true: keeps the pad's counts in step with session.board on setup and on every board_changed

# PlayArea
func set_show_counts(on: bool) -> void # the play screen calls it with true; lessons never call it
```

BoardController, after an applied place or replace: when `result.completed` it plays `CellEffect.Kind.COMPLETE` on every cell as before and calls `Audio.play_win()`; otherwise, when `result.completed_groups` is not empty, it plays `CellEffect.Kind.GROUP` on each cell of those groups (after the cell's own PLACE effect) and calls `Audio.play_group()`. The click still plays for the placement itself.

### 17.7 audio additions (audio-dev)

```gdscript
# Audio autoload
func play_group() -> void              # the group chime; no-op when disabled
func play_win() -> void                # the win fanfare; no-op when disabled

class_name ChimeSynth extends RefCounted
static func build_group(mix_rate: int = 44100) -> AudioStreamWAV   # 150 to 260 ms, two soft rising notes
static func build_win(mix_rate: int = 44100) -> AudioStreamWAV     # 600 to 1100 ms, a short rising run of notes that rings out
```

Both are built once in code, peak below full scale, start and end at silence, and share nothing with the click. No audio files.

### 17.8 ui and save additions (ui-systems-dev)

```gdscript
# App autoload
signal records_changed()                       # the scoreboard, the daily log or the trophies changed

var scoreboard: Scoreboard
var daily: DailyLog
var trophies: Trophies
var date_source: Callable                      # returns today's "YYYY-MM-DD" from the device clock (Time.get_date_dict_from_system);
                                               # tests replace it. No network, no permission.
func today() -> String                         # date_source's answer when CalDate.is_valid, else ""
func start_daily(date: String, level: int) -> void
        # Like start_new_puzzle, but the seed is DailyPuzzle.seed_for(date, level), the new session gets daily_date = date,
        # and settings.last_level does not change. Ignored unless DailyPuzzle.is_playable(date, today()) and the level is valid.
func is_daily_in_progress(date: String, level: int) -> bool

const RECORDS: StringName = &"records"         # scenes/ui/records_screen.tscn; payload &"scores" (default), &"stats" or &"trophies"
const DAILY: StringName = &"daily"             # scenes/ui/daily_screen.tscn
# AppService.STATS stays and opens the records screen on its Stats tab.
```

`on_puzzle_completed()` now, in order: stats as before (`record_completion`); if that counted the puzzle (not a repeat of the last completed id), it adds a `ScoreEntry` to the scoreboard and sets `rank` and `total_score`; for a daily puzzle it calls `daily.record(...)` and sets `daily_date`, `streak` and `first_solve_of_day`; it awards every trophy `TrophyRules.earned_now` gives that is not yet earned and lists them in `new_trophies`; it writes the changed files, deletes the saved puzzle, and emits `stats_changed` and `records_changed`. `record_lesson_finished` also checks the trophies. `reset_stats()` also calls `scoreboard.reset()`; the daily log and the trophies stay.

Three more save files, same rules as section 12 (JSON only, every field validated, atomic writes, `MAX_BYTES_OTHER`):

| File | Contents | Class |
| --- | --- | --- |
| user://scores.json | `Scoreboard.to_dict()` | Scoreboard |
| user://daily.json | `DailyLog.to_dict()` | DailyLog |
| user://trophies.json | `Trophies.to_dict()` | Trophies |

Screens:

- **Records** (`records_screen.gd`): a title row, a row of three tab buttons (Top 10, Stats, Trophies), and one body per tab, only one showing. Top 10 has a level stepper (All levels, then the five levels) over the list, and the total score. Stats is the old stats screen's content, unchanged. Trophies is the grid of twenty `BadgeView`s with titles; tapping one shows its description.
- **Daily** (`daily_screen.gd`): a title row and one scrolling column: the streak card, the month calendar with previous and next month buttons (never before January 2026, never after this month), and the day card for the selected date with five level rows. A row shows the level and, when solved, its best score and time. Tapping a row starts that puzzle, or resumes it when it is the one in progress; with another puzzle in progress it asks first, like New puzzle (GDD 15.2). Future days cannot be selected.
- **Completion**: the receipt gains a scoreboard line when `rank` is 1 to 10, a daily line and a streak line for a daily puzzle, and a sticker per new trophy; `Confetti.burst()` runs once when the screen opens.
- **Play**: `play_area.set_show_counts(true)`; the level sticker of a daily puzzle shows that it is one.
- **Main menu**, **Settings** (five skins) and **Info** follow GDD 15 and 21 and DESIGN_SYSTEM.md section 11.

### 17.9 Platform

Version 1.1, Android version code 2. Still no permissions, no network code, nothing third party, no files that are not code.

### 17.10 Light candidates (Bart, 2026-12-02)

A Settings switch, "Light candidates", off by default. On, the play screen draws the candidate ring in a light grey, so the givens and placed digits stand out and the ring gets in the way less. It only changes how the ring is drawn: marks, Auto Cross, hints, undo, score and saving are untouched. A hint's candidates to cross keep their full hint look. Lessons always draw the ring at full strength. With Show candidates off there is no ring to lighten; the switch stays usable and applies when the ring shows again.

```gdscript
# Settings (core)
var faint_candidates: bool = false          # saved as "faint_candidates"; a missing or invalid value is false

# GameSkin (skins): the tokens DESIGN_SYSTEM.md section 1 adds for the light ring (open digit, crossed digit, hand X, Auto Cross slash)

# BoardDrawState (skins)
var faint_ring: bool = false                # true: draw open candidates, crossed candidates and their marks with the light ring tokens;
                                            # hint_crosses chips, digits, highlights and conflicts are unchanged

# BoardView (board)
var faint_ring: bool = false                # copied into BoardDrawState.faint_ring; setting it redraws

# PlayArea (board)
func set_faint_candidates(on: bool) -> void # view.faint_ring = on; lessons never call it

# App (ui)
func set_faint_candidates(on: bool) -> void # saves settings, emits settings_changed; the play screen applies
                                            # settings.faint_candidates to its PlayArea on open and on settings_changed
```

The Settings rows are, top to bottom: Sound, Show candidates, Light candidates, Auto Cross, Skin, Reset stats.

### 17.11 Added after the QA and design reviews

- `SaveTransaction` (src/save/save_transaction.gd, ui-systems-dev): `static func run(dir: String, files: Dictionary, max_bytes: int, stop_after: int = -1) -> int` and `static func recover(dir: String) -> void`. A completion writes the stats and every changed records file under `pending_` names, commits them with one marker file (`completion.json`) and renames them over the real files. `recover` runs at startup before any save file is read: with a valid marker it finishes the renames, without one it deletes the staged files. So a kill at any moment leaves a completion recorded in all four files or in none. Only stats.json, scores.json, daily.json and trophies.json may be in a transaction; the marker is checked against that list. The files are read by the normal loaders afterwards, with every check they always had.
- `App`: `signal app_resumed()`, emitted when the app returns to the front or regains focus. The Daily screen refreshes on it, so the date and the streak are right after midnight.
- `App.load_all()` awards quietly the trophies the saved data already meets (`TrophyRules.earned_now` with `last` null), dated today, with nothing announced (GDD 19.3). The trophies that need one completion's details (`no_hints`, `expert_no_hints`, `speedy`, `high_score`) are never earned this way.
- scores.json, daily.json and trophies.json are written only when their content changed since they were last written or loaded.
- The Daily screen has two arrangements of its own (`DailyLayout`, src/ui/daily_layout.gd): one column, and from a content box 652 dp wide two columns, the streak card and the month at the left and the day's five puzzles at the right (DESIGN_SYSTEM.md 11.5). It switches live with the window.
- The completion screen shows the new trophy stickers before the receipt (DESIGN_SYSTEM.md 11.6): every name for four trophies or fewer, three names and "And N more" for five or more.
- `CalDate.from_day_number` is constant time. `CalDate.LAST_DAY_NUMBER` is the last valid day number.
- tests/ui/window_check_v11.gd checks the Scores and Daily screens in every supported window and runs from tests/ui/test_window_layout_v11.gd. It takes about three minutes, so the whole suite needs `timeout 1500`.

## 18. Version 1.2 (2026-12-05)

Added by the Development Manager under Bart's go ahead of 2026-12-05 (CLAUDE.md). Everything in sections 1 to 17 stays true unless a line here says otherwise; 18.10 lists every older line that changes. Rules for the player are in GDD sections 22 to 32, the look is in DESIGN_SYSTEM.md section 12. Where this section names an older class, the lines here are added to it; nothing is removed. Every "Test:" line names the file that proves the item (owned by the owner of the area, CLAUDE.md).

### 18.1 The features, in one place

| Feature | Rule in short | Areas |
| --- | --- | --- |
| Lessons 6 to 8 and Practice | Pointing, Claiming, Naked pair; Practice starts an ordinary Medium puzzle that needs the technique (GDD 22) | lessons, puzzles, ui |
| Digit first input | A pad digit with no cell selected is held; taps on cells then act with it. Tapping the selected cell unselects it (GDD 23, 2.2) | core, board, skins, design |
| Redo | Puts back what Undo took; any new step clears it; not saved (GDD 24) | core, board, design |
| Strict mode | A placed digit that differs from the solution is a mistake; the third ends the puzzle (GDD 25) | core, skins, board, ui, save |
| Show timer | A Settings switch, on by default (GDD 26) | core, ui |
| Your own puzzle | Typed in, checked, graded, timed, earns nothing (GDD 27) | puzzles, core, board, ui, save |
| Codes | Eight characters name any ordinary puzzle; Enter a code, Copy (GDD 28) | puzzles, ui |
| Stars and rank | 1 to 3 stars per solve, lifetime points and stars, ten ranks (GDD 29) | core, design, ui, save |
| Progress chart | The last 20 solved times per level (GDD 30) | core, design, ui, save |
| Streak saver | One missed day does not break a streak (GDD 31) | core, ui |
| Screens and words | GDD 32 | ui, design |

No new network code, permission, third party item or file that is not code. The only new things that leave the game are the text Copy puts on the clipboard (a call to `DisplayServer.clipboard_set`, which needs no permission and sends nothing) and what the system keyboard does with the code field.

### 18.2 core additions (core-logic-dev)

#### Settings, Levels, DataCheck, Hint

```gdscript
# Settings
var strict_mode: bool = false                  # saved as "strict_mode"; a missing or invalid value is false (GDD 25.1)
var show_timer: bool = true                    # saved as "show_timer"; a missing or invalid value is true (GDD 26)

# Levels
const BEYOND := 5                              # the grade of an own puzzle the technique solver cannot finish. NOT a level:
                                               # COUNT stays 5 and is_valid(5) stays false.
static func is_grade(grade: int) -> bool       # 0 to 5
static func grade_name(grade: int) -> String   # "Beginner" to "Expert", "Beyond Expert" for 5, "" otherwise
static func grade_tag(grade: int) -> String    # name_of(grade), but "Beyond" for 5 (the sticker "Own Beyond")

# DataCheck
static func is_custom_id(value: Variant) -> bool    # a String of exactly "c" and 81 ASCII digits (shape only; CustomPuzzle checks the puzzle)

# Hint
# TECHNIQUE_IDS gains "none": the hint of GDD 27.5 for an own puzzle with no step. It has no cells, no placement and no eliminations,
# so Hint.from_dict keeps accepting it with the rest of the checks unchanged.
```

Test: tests/core/test_settings_v12.gd (defaults, round trip, a 1.1 file, wrong types), tests/core/test_levels_grades.gd.

The one rule that keeps grade 5 away from every table: `Levels.is_valid(5)` is false, and `Scoring`, `Stats`, `ScoreEntry`, `DailyLog`, `Scoreboard`, `Settings` and `TrophyRules` already answer 0, -1 or "ignored" for an invalid level, so 5 is inert in them. The real danger is an own puzzle of grade 0 to 4, which is a valid level. So the guard that every caller uses is `GameSession.counts_for_records()` (below), never the level number.

#### Stars (GDD 29.1)

```gdscript
class_name Stars extends RefCounted
static func limit_seconds(level: int) -> int                 # Scoring.par_seconds(level) * 3 / 4 (360, 540, 900, 1350, 2025); 0 for an invalid level
static func for_result(level: int, seconds: int, hints: int) -> int
        # 0 for an invalid level. Else: hints >= 3 gives 1; hints == 0 and seconds <= limit_seconds gives 3; otherwise 2.
        # A negative time counts as 0, hints are held to 0 to 5.
static func hints_from_score(level: int, seconds: int, score: int) -> int
        # n = (points + time_bonus(level, seconds) - score) / hint_cost, or -1 when that is not a whole number from 0 to 5
static func for_daily(level: int, seconds: int, score: int) -> int
        # for_result with hints_from_score; 1 when hints_from_score is -1 (GDD 29.1)
```

Test: tests/core/test_stars.gd (every row of the GDD 29.1 table, both daily examples, an unrecoverable score, the second either side of each limit).

#### Career (GDD 29.3 to 29.7)

```gdscript
class_name Career extends RefCounted
const RANK_COUNT := 10
const RANK_FROM: PackedInt32Array = [0, 500, 2000, 5000, 10000, 20000, 40000, 80000, 150000, 300000]
const STAR_POINTS := 50
const MAX_POINTS := 1000000000000              # caps; sums stop at them, never wrap
const MAX_STARS := 1000000000
func lifetime_points() -> int
func lifetime_stars() -> int
func add(score: int, stars: int) -> void       # score held to 0 to 2000, stars to 0 to 3, then added with the caps
func rank_points() -> int                      # points + STAR_POINTS * stars
func rank() -> int                             # 0 to 9
func points_to_next() -> int                   # RANK_FROM[rank + 1] - rank_points(); 0 at rank 9
static func rank_of(rank_points: int) -> int   # the highest rank whose RANK_FROM is at most rank_points; 0 for a negative number
static func rank_title(rank: int) -> String    # "Rookie" to "Grandmaster" (GDD 32.9); "" outside 0 to 9
static func rank_from(rank: int) -> int        # RANK_FROM[rank]; -1 outside 0 to 9
func to_dict() -> Dictionary                   # {"points": int, "stars": int}
static func from_dict(data: Variant, fallback_total: int = 0) -> Career
        # Never null. Not a Dictionary, a missing key, a non whole number or a negative number: the whole file is rejected and the result is
        # from_total(fallback_total). A number above its cap is held to the cap.
static func from_total(total_score: int) -> Career   # points = total_score held to 0 to MAX_POINTS, stars 0 (GDD 29.6)
```

Saved as `career.json`, `{"points": n, "stars": n}`, at most a few dozen bytes. Reset stats keeps it. `from_dict` takes the 1.1 fallback total, so "missing or damaged" is one call (`Career.from_dict(SaveStore.read(...), scoreboard.total_score())`, and `read` gives null for a missing file). Test: tests/core/test_career.gd (every rank edge, 29.3 and 29.4 examples, caps, damaged data, no wrap).

#### SolveHistory (GDD 30)

```gdscript
class_name SolveHistory extends RefCounted
const PER_LEVEL := 20
func add(level: int, seconds: int) -> void             # appended as newest; the oldest goes when there are 21; ignored for an invalid level;
                                                       # seconds held to 0 to ScoreEntry.MAX_SECONDS
func times(level: int) -> PackedInt32Array             # oldest first, a copy; empty for an invalid level
func clear() -> void
func to_dict() -> Dictionary                           # {"levels": [[t, ...], x5]}
static func from_dict(data: Variant) -> SolveHistory   # never null; needs "levels" with five lists, else empty. A value that is not a whole number
                                                       # 0 to MAX_SECONDS is dropped; a list is cut to its last PER_LEVEL
```

Saved as `history.json`, at most about 1 KB. Cleared by Reset stats. Test: tests/core/test_solve_history.gd.

#### DailyLog: the streak saver (GDD 31)

The 1.1 streak math is replaced by one walk. No new saved data: the saver is worked out from the log and today each time.

```gdscript
# DailyLog (existing members keep their signatures)
const SAVER_READY := 0
const SAVER_WAITING := 1                       # a day was saved and today is still open
const SAVER_RECHARGING := 2
const SAVER_RECHARGE_DAYS := 6
func current_streak(today: String) -> int      # s after the walk of GDD 31.2 (0 for an invalid today)
func best_streak() -> int                      # best after the walk; the same for any today on or after the last on time date
func is_saved_day(date: String, today: String) -> bool    # a confirmed saved day (GDD 31.2); false for an invalid date or today
func saver_state(today: String) -> int         # SAVER_WAITING when waiting, else SAVER_READY when ready, else SAVER_RECHARGING
func saver_days_left(today: String) -> int     # SAVER_RECHARGE_DAYS - c while recharging, else 0
```

How it stays fast (the 1.1 security review: 4,000 days must stay fast). The walk never steps through calendar days. It sorts the on time day numbers up to today (at most `MAX_DAYS`), then looks at each pair of neighbors and the gap between them: gap 0 changes nothing; gap 1 is a saved day when the saver is ready (then `ready` false, `c` 0) and ends the streak when it is not; a gap of 2 or more ends the streak (the first missed day may be saved, the second kills it, and a day that is not followed by a solve is never marked). After each on time day: `s` plus 1, `best` updated, and while the saver is not ready `c` plus 1 and at 6 it is ready again. The trailing days between the last on time date and today are one more gap of the same kind, except that today itself is open. Saved days go into a `Dictionary` of day numbers. The result is cached on (today, a `_version` that `record` and `from_dict` bump), so the 42 calendar cells cost one walk. Cost is O(k log k) for k on time days, with no string building. A test builds a 4,000 day log and checks the walk time. The same test file holds the literal day by day walk of GDD 31.2 as a reference and compares it with the fast walk on SV-1 to SV-7 and on many random logs.

Test: tests/core/test_daily_streak_saver.gd (AT-156), tests/core/test_daily_log.gd (the 1.1 tests that stay true).

#### TrophyRules, LessonProgress, Trophies

```gdscript
# LessonProgress
func finished_among(first: int, last: int) -> int      # how many of lesson_<first> to lesson_<last> (numbers 1 to 99) are finished

# TrophyRules
const GRADUATE_LESSONS := 5                            # Graduate is lessons 1 to 5 only (GDD 22.1)
# earned_now keeps its signature. The caller passes lessons_finished = lessons.finished_among(1, 5) and lesson_count = GRADUATE_LESSONS.
# The streak trophies read DailyLog.best_streak() (so the saver counts). Nothing in it reads an own puzzle, because
# an own puzzle never reaches it (App never calls it for one).

# Trophies
# the description of graduate reads "Finish lessons 1 to 5." (GDD 32.9)
```

A damaged or hand edited lesson file that lists lessons 6 to 8 only cannot give Graduate. Test: tests/core/test_trophies.gd (updated), tests/core/test_lesson_progress_v12.gd.

#### GameSession

```gdscript
# Constants and signals
const MAX_MISTAKES := 3
const MAX_OWN_HINTS := 999                     # an own puzzle's hints are free and not capped by score; the count stops here
signal redo_available_changed(available: bool)
signal mistakes_changed(count: int)
signal puzzle_over()
# Signal order: board_changed, selection_changed, hint_changed, score_changed, undo_available_changed, redo_available_changed,
# mistakes_changed, then puzzle_over, completed or full_board_conflict last. State is fully updated before the first signal.

# State
var strict: bool = false                       # fixed when the session is made, saved, never changed afterwards (GDD 25.1)
var mistakes: int = 0                          # only ever goes up
func is_own() -> bool                          # DataCheck.is_custom_id(puzzle_id). For an own puzzle `level` holds the grade, 0 to 5 (Levels.is_grade).
func level_label() -> String                   # Levels.name_of(level) for an ordinary puzzle, Levels.grade_name(level) for an own one, "" for a lesson
func counts_for_records() -> bool              # level >= 0 and not is_own(). The ONLY guard for stats, Started, scoreboard, career, history,
                                               # trophies, daily and last level. Every App path that records anything asks it first.
func is_over() -> bool                         # the third mistake was made (strict only)
func is_mistake_cell(cell: int) -> bool        # strict, not a given, holds a digit, and it differs from the solution
func mistake_cells() -> PackedInt32Array       # every cell for which is_mistake_cell holds, ascending (the Mistake look, GDD 25.3)

# Making sessions
static func create(new_puzzle_id: String, new_level: int, givens: PackedInt32Array, new_solution: PackedInt32Array, new_auto_cross: bool, new_strict: bool = false) -> GameSession
static func create_own(custom_id: String, grade: int, givens: PackedInt32Array, new_solution: PackedInt32Array, new_auto_cross: bool, new_strict: bool = false) -> GameSession
        # null unless Levels.is_grade(grade), custom_id is a custom id whose 81 digits equal givens, and the solution fits the givens
func fresh_copy(new_auto_cross: bool) -> GameSession
        # Try again (GDD 25.5): the same puzzle_id, level, solution, givens, strict and daily_date, as a new session: empty ring, no digits typed,
        # mistakes 0, elapsed 0, no hints, an empty undo and redo list, Place mode, nothing selected. Null for a lesson session.

# Input
func clear_selection() -> void                 # selection becomes -1 and selection_changed(-1) is emitted; ignored when nothing is selected
                                               # or the session is locked (completed or over). Lessons never call it.
func press_digit_at(cell: int, d: int) -> ActionResult
        # What press_digit does, on cell instead of the selected cell, without changing the selection. press_digit(d) is press_digit_at(selected, d).
        # Used for a held digit (GDD 23.3). result.cell is the cell acted on.
func can_redo() -> bool                        # an unlocked board with a non empty redo list
func redo() -> ActionResult
        # Takes the newest step off the redo list and puts it back exactly: the digit change and every recorded mark change, Auto Cross changes
        # included, whether Auto Cross is on or not. Then, if Auto Cross is on, _run_auto_cross() runs, as after undo. The step goes back on the undo list.
        # Selects the step's cell, closes a hint, emits board_changed, selection_changed (if it moved), hint_changed, undo_available_changed
        # and redo_available_changed as they apply. No click, no completed_groups, never counts a mistake, never completes the puzzle
        # (a full board with a clash gives result.full_board_conflict and the signal, as a placement does).
```

Rules around these (GDD 24, 25):

- The redo list is `_redo: Array[UndoStep]`, memory only. `undo()` pushes the step it took onto it (and emits `redo_available_changed(true)` when the list was empty). `_finish_step` clears it (and emits false when it was not empty); only a step that applied calls `_finish_step`, so nothing else clears it. `from_dict` and `fresh_copy` give an empty list. `save_snapshot` and `to_dict` never read it, so the worker thread snapshot is unchanged. `UndoStep` is never changed after it is recorded, so sharing one between the two lists is safe.
- `_finish_step`, for a place or replace in a strict session whose new digit differs from `solution[cell]`: `mistakes += 1`, `result.mistake = true`, `mistakes_changed` is emitted, and at `MAX_MISTAKES` the session is over: `result.puzzle_over = true`, and `puzzle_over` is emitted last. Replacing a wrong digit by another wrong digit counts again; a right digit, a given, a cross, a restore, Auto Cross, a hint, undo and redo count nothing. A wrong digit never completes the puzzle, so completion and over cannot both happen.
- A locked session (completed or over) takes no input: `select`, `clear_selection`, `set_mode`, `press_digit_at`, `erase`, `undo`, `redo` and `buy_hint` do nothing, and `add_time` is ignored for an over session as it is for a completed one. `can_undo` and `can_redo` are false.
- The timer, `score()`, `hint_cost()` and `can_buy_hint()` for an own puzzle: `score()` is 0, `hint_cost()` is 0, `time_bonus()` and `final_score()` are 0 even after completion (an own puzzle has no score, GDD 27.5). `can_buy_hint()` is true when the board is not locked, no hint is on screen and `hints_bought < MAX_OWN_HINTS`; it never reads a score. `buy_hint` still counts `hints_bought`, for the completion screen's "hints used". For an ordinary puzzle nothing changes.
- A lesson session (`for_lesson`) is never strict and never over. Its redo list stays empty because lessons never call `undo`, so `can_redo` is false. Lessons never call `clear_selection`: the lesson player turns the rule off in the controller (18.5).

Saved form (the puzzle file, GDD 14, 27.7). Two keys are added; `puzzle_id` and `level` change meaning only for an own puzzle:

| Key | Meaning | Validation in `from_dict` |
| --- | --- | --- |
| `strict` | bool | a missing key is false (a 1.1 save); any other type rejects the save |
| `mistakes` | int | a missing key is 0; 0 to `MAX_MISTAKES - 1`; a value above 0 with `strict` false rejects the save (an over session is never saved) |
| `puzzle_id` | an ordinary id as before, or a custom id | `DataCheck.is_puzzle_id` or `DataCheck.is_custom_id`; for a custom id its 81 digits must equal the board's givens |
| `level` | 0 to 4, or 0 to 5 when the id is a custom id | `Levels.is_grade` for a custom id, `Levels.is_valid` otherwise |
| `hints_bought` | 0 to 5, or 0 to `MAX_OWN_HINTS` for a custom id | as before, with the wider range for a custom id |

Everything else in `from_dict` is unchanged: the solution must fit the givens, the board must not be solved, the undo history must walk back to the givens. A saved own puzzle is loaded by `GameSession.from_dict` with no search; App then proves it (18.7, "Loading an own puzzle"). The held digit and the redo list are not saved.

Test: tests/core/test_redo.gd (R-1 to R-3, signals, clearing rules, Redo after Auto Cross toggled, a lesson session), tests/core/test_strict.gd (AT-138, the count rules, over locking, save round trip, an old save), tests/core/test_own_session.gd (every grade 0 to 5: no score, free hints without a cap by score, save round trip, damaged ids and digit mismatch, `counts_for_records`), tests/core/test_digit_first.gd (`press_digit_at`, `clear_selection`), tests/core/test_save_data.gd and test_save_snapshot.gd (updated).

#### ActionResult and CompletionResult

```gdscript
# ActionResult
var cell: int = -1                    # the cell the action acted on; the step's cell for undo and redo; -1 when nothing applied
var mistake: bool = false             # this place or replace was counted as a mistake
var puzzle_over: bool = false         # and it was the third

# CompletionResult
var stars: int = 0                    # Stars.for_result (0 for an own puzzle)
var rank_before: int = 0              # Career.rank() before this completion was added
var rank_after: int = 0               # and after. "Rank up" shows when rank_after > rank_before (GDD 29.7)
var strict: bool = false
var mistakes: int = 0
var code: String = ""                 # PuzzleCode.encode(puzzle_id); "" for an own puzzle
var own: bool = false                 # set for an own puzzle. Then level is -1 (so nothing can index by it) and own_level is the grade 0 to 5.
var own_level: int = -1
```

Test: tests/core/test_completion_v12.gd.

### 18.3 puzzles additions (puzzle-engine-dev)

Already built, as they are in the code:

```gdscript
class_name PuzzleCode extends RefCounted               # src/puzzles/puzzle_code.gd
static func encode(puzzle_id: String) -> String        # "XXXX-XXXX" for an id PuzzleId.parse accepts, "" otherwise
static func decode(text: String) -> String             # the ordinary id, or "" (see the change below)

class_name CustomPuzzle extends RefCounted             # src/puzzles/custom_puzzle.gd
const OK := 0; BAD_INPUT := 1; TOO_FEW := 2; CONFLICT := 3; NO_SOLUTION := 4; MANY_SOLUTIONS := 5; TOO_LONG := 6
const BEYOND := 5; MIN_GIVENS := 17; MAX_NODES := 200000; ID_PREFIX := "c"; ID_LENGTH := 82
static func check(givens: PackedInt32Array) -> CustomCheck     # order of checks: BAD_INPUT, CONFLICT, TOO_FEW, then the search
static func id_for(givens: PackedInt32Array) -> String        # "c" and 81 digits, "" for anything else
static func is_custom_id(id: String) -> bool                   # length and first character only
static func from_id(id: String) -> Puzzle                      # null unless the id is "c" and 81 digits and check() says OK
class_name CustomCheck extends RefCounted
var status: int; var conflict_cells: PackedInt32Array; var puzzle: Puzzle    # puzzle.level is 0 to 4 or BEYOND; puzzle.seed is 0

class_name PracticePuzzle extends RefCounted           # src/puzzles/practice_puzzle.gd
const LEVEL := 2; const POINTING := &"pointing"; const CLAIMING := &"claiming"; const NAKED_PAIR := &"naked_pair"
static func seed_for(technique: StringName, start: int) -> int     # a Medium seed from a table of 320 per technique, chosen by posmod(start, 320); -1 for another technique
static func seeds_for(technique: StringName) -> PackedInt64Array
# The puzzle is PuzzleSource.get_puzzle(PracticePuzzle.LEVEL, seed), with the ordinary id PuzzleId.make(2, seed).

# Solver
static func count_solutions_capped(grid: PackedInt32Array, limit: int, max_nodes: int) -> int   # -1 when the cap hit before the answer was known
# NextStep.LESSONS holds "Lesson: Pointing", "Lesson: Claiming" and "Lesson: Naked pair" at the techniques' places (GDD 22.1).
```

`CustomPuzzle.check` and `from_id` are pure and safe on a worker thread. The worst measured time of the check is in docs/GENERATION_TIMING.md.

Two small changes still to make:

1. `NextStep.find(solution: PackedInt32Array, board: Board, allow_fallback: bool = true) -> Hint`. With `allow_fallback` false, when the wrong digit check and the technique solver find nothing, it returns a hint with `technique` `&"none"`, `technique_name` "", no targets, no reasons, no placement, no eliminations, and `text` exactly "There is no simple step here. This puzzle needs a technique beyond Expert." (GDD 27.5). With the default, nothing changes. The play screen passes `not session.is_own()`. This is slightly wider than GDD 27.5, which words the rule for Beyond Expert; for a graded own puzzle the solver always has a step from a correct board, so only a Beyond Expert puzzle reaches it in practice. Test: tests/puzzles/test_next_step.gd.
2. `PuzzleCode.decode` returns "" for a level 4 (Expert) code whose seed is not 1 to `PuzzleSource.EXPERT_BANK_SIZE`. The code as built accepts any seed with level 4, and `PuzzleSource.get_puzzle` would then generate that Expert puzzle on the phone, which takes about 5 seconds typically and half a minute at worst (docs/GENERATION_TIMING.md). Every Expert puzzle the game makes has a bank seed (`pick_seed`, `DailyPuzzle`), so no real code is refused. Test: tests/puzzles/test_puzzle_code.gd.

How rare a typing mistake that gives another valid code is, from the check as built: one wrong character is always caught (the weights are odd, so any change of one character changes the sum). Two neighbors swapped inside the seven payload characters pass only when their values differ by exactly 16, which is about 1 swap in 31 of two different characters; swapping the seventh and the check character passes about 1 time in 32. Two unrelated wrong characters pass the check about 1 time in 32, and the result must then also decode to a level, which half of the values (0 to 3) do, and Expert only for a bank seed (change 2), so about 1 time in 64 in all. A code from another `PuzzleId.VERSION` never passes. This is rare enough for GDD 28.5, and the level on the sticker shows which puzzle started. Tests: tests/puzzles/test_puzzle_code.gd, test_custom_puzzle.gd, test_practice_puzzle.gd (all exist).

### 18.4 skins and design additions

skins (grid-cell-artist for the scripts, senior-graphic-designer for the skin data files; every number is in DESIGN_SYSTEM.md section 12):

```gdscript
# BoardDrawState
var mistakes: PackedInt32Array         # cells whose digit shows the Mistake mark (GDD 25.3); empty outside strict puzzles
# "Same digit" for a held digit needs no new field: BoardView puts every cell holding the held digit, givens included, in same_digit and
# leaves selected at -1 and peers empty. The painter must draw the SAME_DIGIT fill with no selected cell (it reads same_digit alone,
# so this already works; a test pins it).
# For the entry screen's board nothing is new: the entry session's board has the typed digits as givens, BoardView.show_ring is false,
# conflicts come from Board.conflict_cells, and no counts or hint state exist.

# GameSkin: the tokens DESIGN_SYSTEM.md section 12 adds for the Mistake mark (a color, and the mark's width and length in the same way as
# conflict_mark, conflict_bar_w, conflict_bar_len, conflict_bar_y). All five skin files set every token.
```

The Mistake mark is a shape drawn over the digit's cell beside the conflict bar, not a fill, so a cell can show the conflict fill and the mistake mark together (GDD 2.3). The painter draws it in the same layer pass as the conflict bar, and `_redraw_conflict_bar` has a twin for it so an effect that covers a cell does not hide it. Test: tests/skins/test_mistake_state.gd, tests/skins/test_game_skin.gd (updated token table).

design (ui-motion-artist, in src/design):

```gdscript
# Icons: new ids, added to ALL and drawn in code (DESIGN_SYSTEM.md section 12)
const REDO := &"redo"                  # the mirror of UNDO
const MISTAKE := &"mistake"            # the empty mark
const MISTAKE_FILLED := &"mistake_filled"   # the filled mark; differs from the empty one by shape, not only by color (GDD 25.3)
const SAVED_DAY := &"saved_day"        # the saved day mark of the calendar (GDD 31.4), told apart from CHECK by shape
const STAR_OUTLINE := &"star_outline"  # next to STAR (filled)

# ThemeFactory
const PAD_KEY_PLACE_HELD := &"PadKeyPlaceHeld"     # the held key look in Place and in Cross Out (GDD 23.5): drawn in, heavier outline;
const PAD_KEY_CROSS_HELD := &"PadKeyCrossHeld"     # told apart from normal, done and disabled keys
# plus the variations and roles the new screens need, named in DESIGN_SYSTEM.md section 12 (rank row, rank strip, chart caption,
# code field, short buttons, mistake marks) and added to ThemeFactory.VARIATIONS

# Motion
const STAR_FILL: float                 # one star's fill time, and
const STAR_STAGGER: float              # the delay between stars; the designer sets both values (DESIGN_SYSTEM.md sections 6 and 12)

class_name StarRow extends Control     # src/design/star_row.gd
var filled: int = 0                    # 0 to 3, set by set_filled
var small: bool = false                # the size for list rows (Top 10, Daily); the normal size is the completion screen's
func set_filled(count: int, animate: bool = false) -> void
        # count held to 0 to 3. animate: fills the stars one after the other with Motion.STAR_FILL and STAR_STAGGER; it never runs
        # again unless called again, so a window shape change or coming back from the browser does not replay it.
signal fill_finished()
        # Draws Icons.STAR for a filled star and Icons.STAR_OUTLINE for an empty one, from the skin's tokens; redraws on theme change.

class_name ProgressChart extends Control    # src/design/progress_chart.gd (GDD 30.3)
func set_times(times: PackedInt32Array) -> void    # oldest first, 0 to 20 values; draws nothing for none, one dot for one
static func heights(times: PackedInt32Array) -> PackedFloat32Array
        # (slowest - t) / (slowest - fastest) for each time, 0 at the slowest, 1 at the fastest; 0.5 for every value when all are equal
static func fastest_index(times: PackedInt32Array) -> int     # the newest of the fastest times; -1 for none
        # Dots joined by a line, the fastest dot marked by shape (not only color). No text: the caption is the ui's.
```

Test: tests/design/test_icons.gd (every new id has drawn pixels, in all five skins), tests/design/test_theme_factory.gd, tests/design/test_star_row.gd, tests/design/test_progress_chart.gd (heights for the AT-155 example, equal times, one and zero values, the fastest mark).

#### Settled with DESIGN_SYSTEM.md section 12 (2026-12-05)

Section 12 of DESIGN_SYSTEM.md was finished after the lines above were written. Where the two differ, these lines rule, and 12.17 of DESIGN_SYSTEM.md is the list by owner:

- `GameSkin` gains three colors, `pad_key_held_bg`, `mistake_mark` and `mistake_mark_ink`, after `faint_cross_mark_auto` and before `line_cell_w`. The Mistake look is a corner triangle (12.3) that appears at once, with no motion.
- `Icons` gains only `REDO` and `SHIELD` (21 icons). `SHIELD` is the saved day mark and the saver line's mark; wherever this section says `Icons.SAVED_DAY`, read `Icons.SHIELD`. There is no `MISTAKE`, `MISTAKE_FILLED`, `SAVED_DAY` or `STAR_OUTLINE` icon: the star is drawn by `StarRow.draw_star`, the mistake marks by `MistakeMarks`.
- `StarRow` (src/design/star_row.gd): `func set_stars(filled: int, large: bool, animate: bool) -> void`, `signal finished()`, `static func draw_star(canvas: CanvasItem, rect: Rect2, filled: bool, skin: GameSkin, large: bool) -> void`. This replaces `set_filled`, `small` and `fill_finished` above.
- `MistakeMarks` is a design control (src/design/mistake_marks.gd), not a ui one: `func set_count(n: int, animate: bool) -> void`, 56 by 16 dp, and a 28 dp size for the Puzzle over screen.
- `CodeLabel` (src/design/code_label.gd): the code in the `code` role with a drawn hyphen; it steps its size down to fit and never wraps. `func set_code(code: String) -> void`.
- `Badges.draw_rank(canvas: CanvasItem, rank_index: int, rect: Rect2, skin: GameSkin) -> void` for ranks 0 to 9; `BadgeView` may show it with a `rank_index` property.
- `ThemeFactory`: the eight variations and `ROLE_CODE` of 12.15 (four held key variations, not two: Place, Cross Out, and each of them done).
- `Motion`: the nine constants of 12.14. The Puzzle over screen opens `Motion.PUZZLE_OVER_WAIT` after the third mistake, not `Motion.PLACE`.
- `Layout`: `ACTION_MIN` 136, `ACTION_FLOOR` 116, `KEY_W_MIN` 48 and the right column rule of 12.2, with the same change in tools/design/layout_model.gd in the same step (tests/design/test_layout.gd compares the two).
- `PlayHud`: `set_time_visible(on: bool)` and `set_score_visible(on: bool)`, both keeping the row's geometry.
- `NumberPad` keeps the names of 18.5 (`set_held`, `held`, `set_redo_enabled`), with the layout of 12.2: the third row is Undo, Redo, Erase, icon only.
- Accepted by the Development Manager, listed for Bart in docs/CHANGES_1.2.md: on the smallest phone only (a 304 to 319 dp column, the 320 dp wide window), Undo, Redo and Erase have touch areas of 42.7 by 48 dp instead of 48 by 48. From 336 dp wide every touch area is at least 48 by 48.

### 18.5 board additions (board-input-dev)

```gdscript
# BoardAction
enum Kind { CELL, PAD, MODE, ERASE, UNDO, REDO }       # REDO is new. A tap with a held digit is not a BoardAction (lessons never hold), see below.

# NumberPad
signal redo_pressed()
const REDO: StringName = &"redo"
func set_redo_enabled(enabled: bool) -> void
func is_redo_enabled() -> bool
func set_held(digit: int) -> void      # 0 for none; 1 to 9 gives that key the held look (PAD_KEY_PLACE_HELD or PAD_KEY_CROSS_HELD by the mode)
func held() -> int
func set_entry_mode(on: bool) -> void  # the entry screen's pad: digits and Erase only; the mode buttons, Undo and Redo are hidden and have no touch area
# Layout (DESIGN_SYSTEM.md section 12 gives the sizes): Redo sits next to Undo. Every touch area stays at least 48 by 48 dp, in the
# 320 by 568 dp window too, with the mode buttons shown or hidden. A tap on a disabled Redo does nothing, as for Undo.

# BoardView
var held_digit: int = 0:               # setting it redraws; draw_state() then fills same_digit with every cell holding it (GDD 23.5)
func refresh() -> void                 # redraws now; the entry screen calls it after it changes the board itself
# draw_state() also fills BoardDrawState.mistakes from session.mistake_cells().

# BoardController
var allow_digit_first: bool = true     # lessons set false: no digit is ever held and tapping the selected cell again keeps it selected (the tap goes
                                       # to the gate as a CELL action, a wrong tap, as in 1.1)
signal held_digit_changed(digit: int)
func held_digit() -> int               # 0 for none
func release_digit() -> void           # lets go (also sets the pad and view)
func redo() -> void                    # as the Redo button
```

The tap table of GDD 23.2 and 23.3 lives only in `BoardController.handle`:

- A cell tap: with a digit held, `session.press_digit_at(cell, held)`, no selection change, the effect, click and celebration of the result as for any placement (the effects use `result.cell`, not `session.selected`, which is now -1). Without a digit held: the cell is selected; if it is the selected cell and `allow_digit_first`, `session.clear_selection()`.
- A pad digit tap: with a cell selected, `session.press_digit(d)` as before and nothing held; with none selected and `allow_digit_first`, the digit is held (or let go when it is the held one, or another digit is held instead). With none selected and not `allow_digit_first`, it reaches the gate and the session as in 1.1 (and does nothing).
- Erase while a digit is held does nothing. Undo and Redo do their step, which selects the step's cell, so they call `release_digit`. A mode tap keeps the hold. Hint, Pause, settings and shape changes never touch it.
- `completed` and `puzzle_over` release it. The hold lives only in the controller, so it is never saved, and a new play screen starts without one.
- `BoardAction.Kind.REDO` goes through the gate like UNDO. In a play session it runs `session.redo()`: no sound, `_start_effect` as for undo (the effect of the reverse action on the redone step's cell).
- The controller keeps `pad.set_redo_enabled(session.can_redo())` in step with `redo_available_changed`, as for Undo, and `pad.set_held` and `view.held_digit` with its own hold. A tap where nothing happens plays nothing.

Entry mode for your own puzzle (GDD 27.2). A small class in src/board, built from the same `BoardView` and `NumberPad`:

```gdscript
class_name EntryController extends Node          # src/board/entry_controller.gd
signal changed()                                  # a digit was typed, replaced or erased
func setup(view: BoardView, pad: NumberPad, start: PackedInt32Array = PackedInt32Array()) -> void
        # Makes the entry board: Board.create of the start digits (81 values 0 to 9, anything else is ignored and the board starts empty), wrapped
        # in GameSession.for_lesson(board, Place, -1) so the view gets selection, peers and same digit from the session. Sets view.show_ring false,
        # view.session, pad.set_entry_mode(true) and no counts. Typed digits are written into both board.givens and board.digits, so the painter
        # draws them as givens, and it asks view.refresh() after every change.
func givens() -> PackedInt32Array                 # a copy of the 81 typed digits
func set_givens(values: PackedInt32Array) -> bool # false and no change unless 81 values of 0 to 9
func digit_count() -> int
func conflict_cells() -> PackedInt32Array         # Board.conflict_cells() of the typed digits, ascending
func selected() -> int
func clear_all() -> void                          # after a puzzle starts from the entry (GDD 27.2)
```

Behaviour (GDD 27.2): a cell tap selects it, and a tap on the selected cell unselects it (`clear_selection`); a digit tap with a cell selected types that digit (the same digit again does nothing) and with none selected does nothing; Erase clears the selected cell; no mode, no hold, no Undo, no Redo, no hint, no sound. `PlayArea` gains `setup_entry(entry: EntryController)` (instead of `setup(session)`) and `footer_height: float` (a bottom strip the layout leaves free for the Start button, like `header_height`; the band holds the instruction line and the check message). Test: tests/board/test_digit_first.gd (DF-1, DF-2, every row of the 23.2 and 23.3 tables, undo and redo release, completion release, lesson mode off), tests/board/test_redo_pad.gd (the pad, the controller, effects), tests/board/test_entry_controller.gd, tests/board/test_number_pad.gd, test_board_view.gd and test_play_area.gd (updated, including the 320 by 568 dp touch areas).

### 18.6 lessons additions (lessons-dev; data by lesson-designer)

- Eight lessons: `lesson_06.json` to `lesson_08.json` follow the format of section 10 (the data is the lesson designer's, being written now). `LessonLibrary.load_all()` sorts all eight; "Lesson N of 8" comes from the library count. `LessonLibrary.TECHNIQUES` is only the list for placement steps and does not change.
- Practice. `Lesson` gains `const PRACTICE: Dictionary[int, StringName] = {6: PracticePuzzle.POINTING, 7: PracticePuzzle.CLAIMING, 8: PracticePuzzle.NAKED_PAIR}` and `func practice_technique() -> StringName` (`&""` for lessons 1 to 5).
  - `LessonPlayer` gains `signal practice_requested(technique: StringName)`, `var practice_button: Button`, and `func press_practice() -> void`. On the last screen of lesson 6, 7 or 8, once the answer is complete, the praise card shows Practice and Next (GDD 22.2); `press_practice()` emits the signal and leaves the player where it is (the lesson already counted as finished at the answer). Next works as before (`closed`). Lessons 1 to 5 show only Next, as now.
  - `LessonsScreen` shows a "Practice" button on the row of a finished lesson 6 to 8 (`practice_button_of(index: int) -> Button`, null for the others), which emits `practice_requested(technique)` too. Rows of unfinished lessons and lessons 1 to 5 have none.
  - App connects both signals to `App.start_practice` (18.7) in `_wire_lesson` and when it opens the lessons screen. A tap while a puzzle is being made does nothing (App ignores it).
- Cell first only (GDD 23.7, 24.5): the player sets `area.controller.allow_digit_first = false`. A pad digit with no cell selected then reaches the gate as a PAD action and is a wrong tap by the screen's own rules (the lesson data); a tap on the selected cell is a CELL action on the selected cell, also judged by the data. The pad's Redo key is always disabled in a lesson (no redo list), so a tap on it is dropped by the pad like a tap on a disabled Undo: `dropped_pad_tap` treats `NumberPad.REDO` exactly as it treats `NumberPad.UNDO` and shows the wrong tap text for `BoardAction.Kind.REDO` (`LessonGoal.judge` returns WRONG for REDO and `wrong_text` takes the screen's fallback line). Lessons never call `set_show_counts`, `set_held` or the strict and mistake paths.
- Counts: `LESSON_COUNT` and "of 5" text in the lesson area become 8 (the player's "Lesson %d of %d" is already from the library).

Test: tests/lessons/test_lesson_data.gd (all eight files, the lesson designer's data checked by lessons-dev's test), tests/lessons/test_lesson_player.gd (Practice and Next on the last screen of 6 to 8, only Next on 1 to 5, the signal, REDO and no-cell pad taps are wrong taps, a tap on the selected cell is wrong), tests/lessons/test_lessons_screen.gd (eight rows, Practice only on finished 6 to 8), tests/lessons/test_lesson_windows.gd (updated).

### 18.7 ui and save additions (ui-systems-dev)

#### App

```gdscript
# AppService (src/ui/app.gd, autoload "App")
const CAREER_FILE := "career.json"
const HISTORY_FILE := "history.json"
const LESSON_COUNT := 8                         # was 5; Graduate uses TrophyRules.GRADUATE_LESSONS
const OWN_ENTRY: StringName = &"own_entry"      # scenes/ui/own_entry_screen.tscn, pushed over level select
const CODE: StringName = &"code"                # scenes/ui/code_screen.tscn, pushed over level select
const PUZZLE_OVER: StringName = &"puzzle_over"  # scenes/ui/puzzle_over_screen.tscn, a root screen like COMPLETION (add to ROOT_SCREENS)

signal own_checked(status: int, conflict_cells: PackedInt32Array)   # the check of start_own() finished; status is a CustomPuzzle status

var career: Career
var history: SolveHistory
var own_entry: PackedInt32Array = PackedInt32Array()    # the half typed entry, kept only while the app runs (GDD 27.2); never saved
var clipboard_setter: Callable                          # default Callable(DisplayServer, &"clipboard_set"); tests replace it

# Settings
func set_strict_mode(on: bool) -> void          # saves, emits settings_changed; affects only puzzles made afterwards (GDD 25.1)
func set_show_timer(on: bool) -> void           # saves, emits settings_changed; the play screen and the pause menu apply it at once

# Starting puzzles. All ignored while is_generating(). All make the session with settings.auto_cross and settings.strict_mode.
func start_new_puzzle(level: int) -> void       # as before
func start_code(text: String) -> void           # ignored unless check_code(text) == CODE_OK. Level and seed from PuzzleId.parse(PuzzleCode.decode(text)),
                                                # then like start_daily without a date: Started counts, settings.last_level does NOT change (GDD 28.5)
static func check_code(text: String) -> int     # CODE_OK, CODE_SHAPE (after removing spaces and hyphens it is not exactly eight ASCII letters or digits)
                                                # or CODE_NO_MATCH (eight of them, but PuzzleCode.decode gives ""); pure, so the screen shows the message
func start_practice(technique: StringName) -> void
        # PracticePuzzle.seed_for(technique, randi()); if that equals the last practice seed, the next table entry (never the same twice in a row,
        # GDD 22.2). An unknown technique is ignored. Sets settings.last_level = Levels.MEDIUM and saves it, like start_new_puzzle (GDD 22.2).
func start_own(givens: PackedInt32Array) -> void
        # Runs CustomPuzzle.check(givens) on the worker thread (the making card shows "Checking your puzzle" after Motion.MAKING_DELAY). Then it
        # emits own_checked(status, conflict_cells). On OK it keeps the Puzzle as _checked_own. It starts nothing itself: the screen asks
        # about a puzzle in progress first (GDD 27.8), then calls start_checked_own().
func start_checked_own() -> void
        # Makes GameSession.create_own from _checked_own (abandons any session first, as _finish_generation does), no Stats.record_start,
        # settings.last_level unchanged, saves the puzzle, clears own_entry, opens the play screen. The grade is puzzle.level (0 to 5).
func retry_puzzle() -> void                     # Try again (GDD 25.5): needs the over session kept by on_puzzle_over; session = over.fresh_copy(settings.auto_cross);
                                                # stats.record_start(level) unless it is own; saves; opens PLAY. No dialog, no last_level change.
func has_over_puzzle() -> bool
func on_puzzle_over() -> void                   # the third mistake: see below
func in_progress_name() -> String               # "own" for an own puzzle in progress, else Levels.name_of(session.level)
func in_progress_text(question: String) -> String
        # "Your %s puzzle is in progress. %s The current one will count as started, not completed." with in_progress_name() and the question.
        # Every confirm dialog uses it: level select (question "Start a new Hard puzzle?"), the daily rows, own ("Start your own puzzle?"),
        # code ("Start the puzzle with code K7Q2-9FXM?") and Practice ("Start a new Medium puzzle?"). GDD 22.2, 27.8, 28.4.
func copy_text(text: String) -> void            # clipboard_setter.call(text); nothing else (no permission, nothing sent)
```

Check messages (GDD 27.3 and 32.9): the entry screen maps `own_checked` statuses to words, in one `const OWN_MESSAGES: Dictionary[int, String]` in `own_entry_screen.gd`: CONFLICT, NO_SOLUTION and MANY_SOLUTIONS to their GDD lines; TOO_FEW to "A puzzle needs at least 17 digits. You have {n}." with the screen's own digit count; TOO_LONG (and BAD_INPUT, which the entry cannot cause) to the fifth message of GDD 27.3. The statuses with a conflict mark the `conflict_cells`, which the board already shows as conflicts.

Opening a dialog that Keep playing, Back or a tap outside closes changes nothing and leaves the player on the screen that asked (level select, the entry with its digits, the code with its text, the lessons list or last lesson screen). This is `ConfirmDialog`'s existing behaviour.

Loading an own puzzle. `load_session_file()` accepts a custom id with `Levels.is_grade(level)` (and still `PuzzleId.parse` and equal level for any other id). Because proving an own puzzle can take as long as `CustomPuzzle.MAX_NODES` allows, `load_all` does it off the main thread: the session is set, `is_generating()` is true, and a worker runs `CustomPuzzle.from_id(session.puzzle_id)`. It keeps the session only when the result is not null and its solution equals the session's solution and its level equals the session's level. Anything else drops the session and deletes the file as a damaged save (GDD 27.7). Meanwhile PLAY, Continue and New puzzle are ignored (the title screen shows; this is normally a few milliseconds). With `use_thread` off (tests) it runs at once. The thread is the same `_thread` slot as puzzle making, joined in `_process`.

The third mistake (GDD 25.4). `session.puzzle_over` makes App call `on_puzzle_over()` at once; the play screen opens the Puzzle over screen a moment later (`Motion.PLACE`, so the wrong digit shows first), as it opens the completion screen after the wave. `on_puzzle_over()`: keeps the session as `_over_session`; `_save_queued = false`; `_writer.remove(path_of(PUZZLE_FILE))`; `_set_session(null)`; emits `session_changed(null)`. It writes nothing to stats, scores, career, history, trophies or the daily log, and the level's Started was already counted. `has_puzzle_in_progress()` also returns false for an over session, so a save queued by the same `board_changed` can never write it back (`save_session` checks it too). `_over_session` is dropped when any other session is set. Back on the Puzzle over screen opens the main menu.

Completion. `on_puzzle_completed()` keeps its order; for a session where `counts_for_records()` holds and the puzzle is not a repeat it also, after the scoreboard and daily steps: `result.stars = Stars.for_result(level, seconds, hints)`, `result.rank_before = career.rank()`, `career.add(final_score, stars)`, `result.rank_after = career.rank()`, `history.add(level, seconds)`, then the trophies as before, with `lessons.finished_among(1, 5)` and `TrophyRules.GRADUATE_LESSONS`. A repeat (the puzzle comes back after a kill, as 17.11) adds nothing and shows `stars` and equal ranks. `result.strict`, `mistakes` and `code` are always set (`code` from `PuzzleCode.encode(puzzle_id)`).

- `SaveTransaction.FILES` gains "career.json" and "history.json", and recovery treats them like the other four, so a completion is recorded in all six files or in none. `_commit_completion` adds both files when their text changed.
- An own puzzle never enters that path: `on_puzzle_completed()` for a session with `is_own()` sets `result.own`, `result.own_level`, `result.level = -1`, `seconds`, `hints_used`, and `strict` and `mistakes`; it calls no `Stats`, `Scoreboard`, `DailyLog`, `Career`, `SolveHistory` or `TrophyRules` function. It deletes the puzzle file, clears the session and emits `session_changed(null)`, and writes no other file. Test: every grade 0 to 5 completes with all six files and the in memory objects unchanged.
- `reset_stats()` also clears `history` and writes it; it keeps `career`, trophies and the daily log. It passes `-1` to `stats.reset` for an own puzzle in progress (`counts_for_records()` is false), so Started is not touched.

First start from 1.1 (GDD 29.6). `load_all` reads `career.json` after the other files. If it is missing or fails `Career.from_dict`'s form, `career = Career.from_total(scoreboard.total_score())`, the file is written at once, and no completion happens, so `rank_before` and `rank_after` of the next completion start from it and no Rank up shows at the first start. `_award_met_trophies()` still runs quietly after the daily log loads, so the streak trophies the saver now gives are earned with nothing announced (GDD 31.5). A missing `history.json` is an empty chart.

Clipboard. Copy buttons call `app.copy_text(text)`. The sentence is built by `ShareText` (src/ui/share_text.gd): `static func completion(score: int, level_name: String, code: String) -> String` and `static func pause(level_name: String, code: String) -> String`, with the exact words of GDD 28.2. `CopyButton` (src/ui/copy_button.gd) shows "Copy", then "Copied" for about two seconds after a tap, then "Copy" again; it does nothing while the text source gives "".

#### Save

| File | New content | Validation | Size |
| --- | --- | --- | --- |
| settings.json | `strict_mode`, `show_timer` | bool or the default | unchanged |
| puzzle.json | `strict`, `mistakes`, a custom `puzzle_id`, a grade 0 to 5 in `level`, `hints_bought` to 999 for an own puzzle | the table in 18.2; an own puzzle is also proved by `CustomPuzzle.from_id` on a worker | `MAX_BYTES_PUZZLE`; about 100 bytes more |
| career.json | `{"points", "stars"}` | `Career.from_dict` (whole numbers, caps, else the 1.1 fallback) | under 100 bytes, `MAX_BYTES_OTHER` |
| history.json | `{"levels": [[...] x5]}` | `SolveHistory.from_dict` (five lists, whole numbers 0 to 1e9, at most 20 each) | about 1 KB, `MAX_BYTES_OTHER` |

Same rules as section 12 (JSON only, every field validated, atomic writes, `user://` only). All input from disk is untrusted: an own puzzle's 81 digits are read as digits only and re-checked, the code field's text is shape checked before `PuzzleCode.decode`, and the clipboard is written, never read. The own entry is not saved and is cleared when a puzzle starts from it. Nothing about an own puzzle's digits leaves the phone, but the saved puzzle file now holds them, which the privacy page must say (18.9).

#### Screens

One line each; the look is DESIGN_SYSTEM.md section 12. Every new screen is a `UiScreen` with `build()`, `open()`, `handle_back()` and the window shapes of 2.4.

- Main menu (GDD 32.1): a rank row "Rank: {title}" and "{n} stars" from `app.career`, above the buttons; at 320 by 568 dp with Continue showing it takes the line that has room and the buttons keep their size.
- Level select (GDD 32.2): the five levels, then two quieter rows "Your own puzzle" (opens OWN_ENTRY) and "Enter a code" (opens CODE); the screen scrolls when it must. Its confirm text uses `in_progress_text`, so a puzzle of your own reads "Your own puzzle is in progress."
- `own_entry_screen.gd` (GDD 27, 32.3): the title row with Back, the instruction line, a `PlayArea` set up with an `EntryController` (digits from and back to `app.own_entry` on every `changed`), the check message under the board, a Start button in the footer and the note. Start calls `app.start_own(entry.givens())`. On `own_checked` OK with a puzzle in progress it asks with `in_progress_text("Start your own puzzle?")` (Keep playing, Back and outside tap change nothing; Start new calls `abandon_puzzle()` then `start_checked_own()`); with none it calls `start_checked_own()`. A message goes at the next tap or edit. Back returns to level select and keeps the digits in `app.own_entry`.
- `code_screen.gd` (GDD 28.3, 32.2): the title "Enter a code", a `LineEdit` (hint "Eight letters and digits", shows capitals and a hyphen after the fourth character as typed, `max_length` large enough to show the shape message for a long paste), a Start button and the message line. Start does nothing while generating. The message comes from `AppService.check_code`; OK with a puzzle in progress asks with `in_progress_text("Start the puzzle with code %s?")`, else `start_code(text)`. The content scrolls so the field and Start stay above the system keyboard; the field uses the system keyboard and the clipboard, which need no permission. The text is cleared when the screen is left.
- `puzzle_over_screen.gd` (GDD 25.4, 32.3): "Puzzle over", the line, "Try again" (`app.retry_puzzle()`) and "New puzzle" (`goto(LEVEL_SELECT)`), no Buy me a coffee button. Back opens the main menu. It is opened by the play screen, not by App.
- Play screen (GDD 32.8): the Redo key; a `MistakeMarks` control (src/ui/mistake_marks.gd, `set_count(n: int)`, three `Icons.MISTAKE` or `MISTAKE_FILLED` icons) in the band beside the level sticker in strict puzzles, fed by `mistakes_changed`; the time place empty when `settings.show_timer` is off (`PlayHud.set_time_visible(on)` keeps its space); no score block content for an own puzzle; the sticker from `PauseMenu.level_sticker`, which reads "Own {Levels.grade_tag}" for an own puzzle; Hint from `NextStep.find(session.solution, session.board, not session.is_own())`; and it opens the Puzzle over screen after `session.puzzle_over` (18.7).
- Pause menu (GDD 32.8): the sticker line "Your own puzzle: {level_label}" for an own puzzle; the time hidden when Show timer is off; "Mistakes: {n} of 3" in a strict puzzle; when `PuzzleCode.encode(session.puzzle_id)` is not empty (every puzzle but an own one), the "Puzzle code" row with the code and a Copy button; then Resume, Settings, Menu, About and Buy me a coffee. `show_for(session, show_timer: bool)`.
- Completion (GDD 32.4): in order, the `StarRow` (filling once when the screen opens, not for an own puzzle), the "Rank up: {title}" line when `rank_after > rank_before`, the trophy stickers, the receipt (with "Mistakes" "{n} of 3" for a strict puzzle only), the Top 10 place, the daily lines, then the code block with Copy; the buttons stay fixed at the bottom. The own puzzle screen is the short form: title "Your own puzzle", `Levels.grade_name(own_level)`, the time, hints used, the note of GDD 27.5, and only Menu and Buy me a coffee.
- Settings (GDD 32.8): rows Sound, Show candidates, Light candidates, Auto Cross, Strict mode, Show timer, Skin, Reset stats, About, coffee, with the two lines of GDD 32.8. The reset dialog text is unchanged.
- Scores (GDD 32.5): a rank strip under the title on every tab ("Rank: {title}" and "{n} stars" over "Rank points {p}. {m} more for {next}." or "Rank points {p}. Top rank reached."), and a small `StarRow` on each Top 10 row from `Stars.for_result(entry.level, entry.seconds, entry.hints)`.
- Stats tab (GDD 32.6): under the stats, the heading "Progress" and five `ProgressChart`s from `app.history.times(level)` with the caption lines of GDD 30.3 (`StatsBody` builds the captions with `UiKit.format_time`). "Lessons completed" reads "{n} of 8" with `mini(finished_count(), LESSON_COUNT)`.
- Daily (GDD 32.7): the streak card gains the saver line from `daily.saver_state(today)` and `saver_days_left(today)` (the three texts of GDD 31.4); the month calendar shows `Icons.SAVED_DAY` where `daily.is_saved_day(date, today)` (with the done mark when both); each solved row of the day card shows a small `StarRow` from `Stars.for_daily(level, seconds, score)`. The card and the calendar refresh on `app_resumed` as before.
- Lessons list: eight rows, Practice on finished rows 6 to 8 (18.6).

Test: tests/ui/test_app_v12_flows.gd (start_code, start_practice never twice the same, start_own and start_checked_own, retry_puzzle, on_puzzle_over deleting the save and not writing stats, the dialog words for every start, loading an own puzzle valid and tampered), tests/ui/test_app_v12_completion.gd (stars, rank up, the six file transaction and every kill point of it, own puzzles change nothing for grades 0 to 5, Reset stats, the first start from 1.1 with no Rank up), tests/ui/test_v12_screens.gd (every new screen and row, texts exactly as GDD 32.9, Back behaviour), tests/save/test_save_v12.gd (damaged career, history, own puzzle, strict and mistakes), tests/save/test_save_transaction.gd (updated), tests/ui/test_clipboard.gd (Copy and Copied, no permission, the sentences).

#### Window checks

`tests/ui/window_check_v12.gd`, run by `tests/ui/test_window_layout_v12.gd`, in the style of `window_check_v11.gd`: every supported window shape (phone, 320 by 568, wide and short, foldable cover and inner, split screen) and all five skins, for the main menu with Continue and the rank row, level select, the entry screen (touch areas, board size, the message and note fit), the code screen, Puzzle over, the play screen in a strict puzzle with the Redo key and the mistake marks (and with Show candidates off), the pause menu with the code row, the completion screen (the stars row and Rank up line visible without scrolling as GDD 32.4 says), the Scores strip, the Stats tab with five charts, the Daily screen with the saver line, and the lessons list with Practice. Nothing overlaps and every control other than a cell has a touch area of at least 48 by 48 dp. The whole suite needs `timeout 1500` as in 1.1; run the new window test on its own with the path filter `window_layout_v12`.

### 18.8 audio

No change. Redo, Try again, a mistake, Copy and holding a digit make no new sound (GDD 24.1, 25.3). The placement click, group chime and win fanfare work as in 17.7, including for a held digit tap.

### 18.9 Platform (platform-dev)

- Version 1.2, Android version code 3: `application/config/version` in project.godot, `version/name` and `version/code` in both export presets, README.md, docs/release.md and a 1.2 section in the store listing (docs/store/listing.md). The upload to Play and the privacy page belong to Bart and the Development Manager.
- No new permission. The code field uses the system keyboard and the clipboard, and neither needs one. The release manifest check of section 13 stays and must still show no permission. No new file type: the lesson data files are `src/lessons/data/*.json`, already in the include filter; the practice seed tables are in code.
- The privacy page on gh-pages must name the new saved items before release (the Development Manager, on Bart's word): the career (lifetime points and stars), the progress chart times, and an own puzzle's digits in the saved puzzle. Copy puts text on the clipboard and the game reads nothing from it.

### 18.10 Older sections that 1.2 changes

| Section | Change |
| --- | --- |
| 4 GameSession | Gains redo, strict, own puzzle, `press_digit_at`, `clear_selection`, `fresh_copy`, the new signals and the saved keys of 18.2. `select` and the other input functions also stop when the session is over. `level` may be 0 to 5 for an own puzzle. |
| 4 ActionResult, Hint, Levels, DataCheck | The members and ids of 18.2. |
| 4 Settings | `strict_mode` and `show_timer`. |
| 4 LessonProgress | "Five lessons" becomes eight; Graduate counts lessons 1 to 5 only. |
| 4 Stats | Unchanged. An own puzzle never calls it; `reset` is given -1 for an own puzzle in progress. |
| 5 puzzles | `NextStep.find` third parameter and `PuzzleCode.decode` Expert rule (18.3). |
| 6 skins, 7 design | `BoardDrawState.mistakes`, the Mistake tokens, five icons, two held key variations, `StarRow`, `ProgressChart`, `Motion.STAR_FILL` and `STAR_STAGGER` (18.4). |
| 8 board | Held digit, tap table, Redo, unselect, entry mode (18.5). The 17.6 "controller plays Place and Cross Out on the selected cell" is now "on the cell of the result". |
| 10 lessons | Eight lessons, Practice, REDO is a wrong tap (18.6). The data format and the gate are unchanged. |
| 11 ui, 12 save | The App members and files of 18.7. "Four files" in section 12 and "four files" in 17.11's transaction wording become six for a completion (stats, scores, daily, trophies, career, history). `App.LESSON_COUNT` is 8. |
| 13 Platform | Version 1.2, code 3. |
| 14 Main flows | New puzzle gains "Own puzzle", "Enter a code", "Practice", "Try again"; Completion gains stars, career and history; "Place a digit" gains the held digit path. |
| 17.2 DailyLog | `current_streak` and `best_streak` use the saver walk. 17.4: `streak_3`, `streak_7` and `streak_30` read that best streak; `graduate` is "Finish lessons 1 to 5". |
| 17.8, 17.11 | `RECORDS` payloads and the Daily layout are unchanged; the records files are written only when changed, and now include career and history. |

### 18.11 Build order and reviews

1. Wave 1, in parallel: core (18.2), skins (18.4), design (18.4), the puzzles change (18.3) and platform (18.9). They share no file. design and skins can meet at the token names of DESIGN_SYSTEM.md section 12; core needs nothing from the others.
2. Wave 2, in parallel, after wave 1 is integrated and its tests pass: board (18.5, needs core's `GameSession` and `ActionResult`, the skins' draw state and the pad variations) and lessons (18.6, needs core and the lesson data).
3. Wave 3: ui and save (18.7, needs everything above and `NextStep.find`'s new parameter).
4. Then the QA and security reviews (docs/reviews/), the window checks, and the fixes they ask for, as in 1.1. The Development Manager commits after each wave once its tests pass.

### 18.12 As built (2026-12-05)

Where the build departed from the sections above. These lines win over the text they name.

| Where | As built |
| --- | --- |
| 18.7, level select dialog | For a level row, Keep playing, Back and a tap outside return to the puzzle in progress, as GDD 15.2 says and as 1.1 did. The own puzzle, code and Practice dialogs change nothing and leave the player on the screen that asked. |
| 18.7, main menu | The wordmark measures 73 dp, so the brand part uses gaps of 8 above the hero, 8 below it and 6 under the rank row (`MenuSizes.ROW_GAP`). `HeroIcon.gap_below` (default -1, meaning the same as `gap`) carries the lower gap. The hero is exactly 64 dp at content height 491. |
| 18.7, own puzzle entry | The entry screen uses a plain `PlayArea` with its message strip (`note_height`, see the 18.5 row below) for the check message under the board. Start sits in the pad at `NumberPad.START`. The note uses the area's footer where that costs the board nothing (360 by 800 and taller) and otherwise sits under the fold. The message strip is 36 dp. |
| 18.7, code screen | The content is top aligned in the top 242 dp so it clears the system keyboard; the screen does not read the keyboard's height. |
| 18.7, new ui files | `rank_row.gd`, `rank_strip.gd`, `message_line.gd`, `menu_sizes.gd`, `play_v12_sizes.gd`, `copy_button.gd`, `code_block.gd`. |
| 18.7, pause menu | The compact code plate has 8 dp side padding, so the widest code fits a 304 dp column. |
| 18.5, disabled Redo | The pad drops a tap on a disabled Redo, as it does for a disabled Undo. The lesson player reads the tap from the control under the finger. |
| 18.5, pad counts | At keys 48 dp wide (windows 320 and 336 dp wide) the count sits 3.5 dp from the digit, pinned as `CLEAR_AT_48` in tests/board/test_pad_counts.gd. |
| 18.4, Mistake cell | The mark appears with no motion. The constant `MISTAKE_CELL_IN` was deleted after the design review, so `Motion` has eight 1.2 constants and `CURVES_V12` four entries. |
| 18.4, `CODE_FIELD` | A LineEdit lays its text out with the normal style's margins only, so the text cannot follow the focused face exactly. The normal margins are moved half the sink (2 dp), which leaves the text at most 2 dp off the face center in either look. |
| 12, save limits | `SaveStore.MAX_BYTES_PUZZLE` is 2 MiB, so a planted oversized puzzle file is refused before it is parsed (security review 1.2, Low 2). tests/save/test_save_limits.gd. |
| 18.7, own puzzle and focus | An own puzzle whose check ended while the app had lost focus opens paused. PLAY and Continue during the proof of a saved own puzzle show the "Checking your puzzle" overlay and go on when the proof ends. |
| 18.5, message strip | `PlayArea.note_height`, `note_rect()`, `note_rect_global()` and the signal `area_laid_out` place a message under the board (stacked) or in the band's place (side by side). The entry screen uses them. |
| 18.7, completion | The starburst is hidden when it would be shorter than the tilted sticker plus 40 dp (`Starburst.min_height_to_show`). Trophy rows are `space_s` apart. |
| 18.6, lessons list | A lesson title wraps and the row grows; it is never cut. |
| 18.4, `ProgressChart` | Dots and the star sit at least `INSET` (15 dp) from the plot border, so the 14 dp star keeps 8 dp clear. |
| Tests | 1,500 tests. Four window checks: `window_check`, `window_check_v11`, `window_check_v12_menus`, `window_check_v12_play`. The suite is run one folder at a time. |
