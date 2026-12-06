extends "res://tests/unit_test.gd"
## Runs window_check_v12_play.gd in a child Godot process, headless, and passes
## only when every check there passes: the play screen in a strict puzzle (the
## Redo key, the mistake marks, a held digit, Show candidates and Show timer
## off, a daily and an own puzzle), the pause menu with the code row and the
## Mistakes line, the completion screen in its worst case, the own puzzle
## completion, Puzzle over and Settings, on every window of DESIGN_SYSTEM.md 4.11
## and 4.10, and all five skins on a few. It runs in its own process because this
## runner keeps nodes outside the scene tree, where box containers do not lay
## out. The check stops itself.


func test_the_play_side_screens_lay_out_on_every_window() -> void:
	var output: Array = []
	var args: PackedStringArray = PackedStringArray([
		"--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--script", "res://tests/ui/window_check_v12_play.gd",
	])
	var code: int = OS.execute(OS.get_executable_path(), args, output, true)
	var text: String = "\n".join(PackedStringArray(output))
	var summary: String = ""
	var shown: int = 0
	for raw: String in text.split("\n"):
		var line: String = raw.strip_edges()
		if line.begins_with("FAIL "):
			# A hundred lines are enough to see what is wrong.
			shown += 1
			if shown <= 100:
				fail(line.substr(5))
		elif line.begins_with("window_check_v12_play: "):
			summary = line
		elif line.contains("SCRIPT ERROR") or line.contains("Parse Error"):
			fail(line)
	print("  ", summary if not summary.is_empty() else "window_check_v12_play printed no summary")
	assert_eq(code, 0, "window_check_v12_play exit code")
	assert_true(summary.ends_with(" 0 failed"), "window_check_v12_play: %s" % summary)
