extends SceneTree
## Builds the practice seed tables in src/puzzles/practice_puzzle.gd: for each
## of Pointing, Claiming and Naked pair, SEEDS_PER_TECHNIQUE Medium seeds whose
## puzzle uses that technique at least once.
##
##   timeout 1800 godot --headless --path . --script res://tools/puzzles/build_practice_seeds.gd
##
## Seeds come from SeededRng(RNG_SEED), so a rebuild gives the same tables.
## Each candidate is generated with PuzzleGenerator.generate(2, seed) and graded
## with TechniqueSolver.grade, and the same seed can be in more than one table.
## Only the text between the BEGIN TABLE and END TABLE marks is replaced.
## Exits 1 if a table could not be filled or the file could not be written.

const TARGET: String = "res://src/puzzles/practice_puzzle.gd"
const RNG_SEED: int = 20261205
const SEEDS_PER_TECHNIQUE: int = 320
const MAX_CANDIDATES: int = 20000
const PER_LINE: int = 8
const TECHNIQUES: Array[StringName] = [&"pointing", &"claiming", &"naked_pair"]
const CONST_NAMES: Array[String] = ["POINTING_SEEDS", "CLAIMING_SEEDS", "NAKED_PAIR_SEEDS"]


func _initialize() -> void:
	var result: Variant = call("_run")
	quit(result if result is int else 1)


func _run() -> int:
	var rng: SeededRng = SeededRng.new(RNG_SEED)
	var lists: Array[PackedInt64Array] = []
	for t: int in TECHNIQUES.size():
		lists.append(PackedInt64Array())
	var tried: int = 0
	var start: int = Time.get_ticks_msec()
	while tried < MAX_CANDIDATES:
		var full: bool = true
		for list: PackedInt64Array in lists:
			if list.size() < SEEDS_PER_TECHNIQUE:
				full = false
		if full:
			break
		var seed_value: int = rng.next_u32()
		tried += 1
		var puzzle: Puzzle = PuzzleGenerator.generate(PracticePuzzle.LEVEL, seed_value)
		var grade: GradeResult = TechniqueSolver.grade(puzzle.givens)
		if not grade.solved or grade.level != PracticePuzzle.LEVEL:
			printerr("Seed %d does not grade at Medium." % seed_value)
			return 1
		for t: int in TECHNIQUES.size():
			if lists[t].size() < SEEDS_PER_TECHNIQUE and int(grade.technique_counts.get(TECHNIQUES[t], 0)) >= 1 and not lists[t].has(seed_value):
				lists[t].append(seed_value)
	for t: int in TECHNIQUES.size():
		print("%s: %d seeds" % [TECHNIQUES[t], lists[t].size()])
		if lists[t].size() < SEEDS_PER_TECHNIQUE:
			printerr("Table for %s is not full after %d candidates." % [TECHNIQUES[t], tried])
			return 1
	print("%d candidates in %.1f s" % [tried, (Time.get_ticks_msec() - start) / 1000.0])
	var block: String = "# BEGIN TABLE\n"
	for t: int in TECHNIQUES.size():
		block += "const %s: PackedInt64Array = [\n" % CONST_NAMES[t]
		var line: String = ""
		for k: int in lists[t].size():
			line += "%d," % lists[t][k]
			if (k + 1) % PER_LINE == 0 or k == lists[t].size() - 1:
				block += "\t%s\n" % line
				line = ""
			else:
				line += " "
		block += "]\n"
	block += "# END TABLE\n"
	var file: FileAccess = FileAccess.open(TARGET, FileAccess.READ)
	if file == null:
		printerr("Cannot read %s" % TARGET)
		return 1
	var text: String = file.get_as_text()
	file.close()
	var from: int = text.find("# BEGIN TABLE")
	var to: int = text.find("# END TABLE\n")
	if from < 0 or to < from:
		printerr("Marks not found in %s" % TARGET)
		return 1
	text = text.substr(0, from) + block + text.substr(to + "# END TABLE\n".length())
	var out: FileAccess = FileAccess.open(TARGET, FileAccess.WRITE)
	if out == null:
		printerr("Cannot write %s" % TARGET)
		return 1
	out.store_string(text)
	out.close()
	print("Wrote %s" % TARGET)
	return 0
