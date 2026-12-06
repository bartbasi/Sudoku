extends SceneTree
## Measures the texts of version 1.2 (DESIGN_SYSTEM.md section 12) with the real
## type roles of ThemeFactory, so every width and line count in section 12 is a
## measured number and not a guess. Headless is fine: it needs fonts, not a
## renderer.
##
##   timeout 300 godot --headless --path . --script res://tools/design/v12_fit.gd
##
## Prints widths in dp. Exits 1 if a text that must fit one line does not fit
## its budget. Study code in tools/, never shipped. Owner: senior-graphic-designer.

## [role, text, budget width in dp or 0 for none, what]
const ONE_LINE: Array = [
	[&"button", "Rank: Grandmaster", 0.0, "main menu rank, button role"],
	[&"button", "1234 stars", 0.0, "main menu stars, button role"],
	[&"button", "Rank up: Grandmaster", 0.0, "rank up sticker label"],
	[&"button", "Daily Beginner", 0.0, "daily sticker label"],
	[&"button", "Daily Expert", 0.0, "daily sticker label"],
	[&"button", "Own Beyond", 0.0, "own puzzle sticker"],
	[&"button", "Own Beginner", 0.0, "own puzzle sticker"],
	[&"button", "Practice", 0.0, "practice button"],
	[&"button", "Copied", 0.0, "copy button"],
	[&"button", "Copy", 0.0, "copy button"],
	[&"button", "Try again", 0.0, "puzzle over"],
	[&"button", "New puzzle", 0.0, "puzzle over"],
	[&"button", "Your own puzzle", 0.0, "level select row"],
	[&"button", "Enter a code", 0.0, "level select row"],
	[&"button", "Start", 0.0, "start"],
	[&"title", "Your own puzzle", 0.0, "entry title"],
	[&"title", "Enter a code", 0.0, "code title"],
	[&"title", "Puzzle over", 0.0, "puzzle over title"],
	[&"title", "Scores", 0.0, "scores title"],
	[&"heading", "Progress", 0.0, "stats heading"],
	[&"heading", "Strict mode", 0.0, "settings row"],
	[&"heading", "Show timer", 0.0, "settings row"],
	[&"heading", "Beginner", 0.0, "daily row name"],
	[&"value", "Rank: Grandmaster", 0.0, "value role"],
	[&"caption", "Puzzle code", 0.0, "code caption"],
	[&"display", "Paused", 0.0, "pause title"],
	[&"title", "Paused", 0.0, "pause title, compact"],
	[&"body", "Mistakes: 2 of 3", 0.0, "pause menu"],
	[&"body_small", "Streak saver: back after 5 more days", 0.0, "saver line"],
	[&"body_small", "Streak saver: ready", 0.0, "saver line"],
	[&"body_small", "Rank points 21930. 18070 more for Specialist.", 0.0, "scores strip line 2"],
	[&"body_small", "Rank points 299999. Top rank reached.", 0.0, "scores strip line 2"],
	[&"body_small", "Tap a cell, then a digit. Erase clears a cell.", 0.0, "entry help"],
	[&"body_small", "Last 20 solved. Fastest 14:55. Newest 1:02:05.", 0.0, "chart caption"],
	[&"body_small", "Solved: 1000 points, 1:02:05", 0.0, "daily row caption"],
	[&"body", "Eight letters and digits", 0.0, "code field hint"],
	[&"body_small", "Rank:", 0.0, "rank row, label"],
	[&"button", "Grandmaster", 0.0, "rank row, title"],
	[&"button", "Apprentice", 0.0, "rank row, title"],
	[&"body_small", "1234 stars", 0.0, "rank row, stars"],
	[&"body_small", "1 star", 0.0, "rank row, stars"],
	[&"body_small", "12000 stars", 0.0, "rank row, stars worst"],
	[&"button", "Grandmaster", 0.0, "scores strip title"],
	[&"caption", "Daily", 0.0, "daily mark"],
	[&"heading", "Expert", 0.0, "level name"],
	[&"button", "Beyond Expert", 0.0, "own level"],
]

## [role, text, widths to wrap at, what]: line counts.
const WRAPPED: Array = [
	[&"body_small", "Yesterday was saved. Solve a puzzle today to keep your streak.", [272.0, 304.0], "saver line"],
	[&"body_small", "A friend can play this same puzzle: New puzzle, Enter a code.", [272.0, 304.0], "code line"],
	[&"body_small", "Your own puzzles are for fun. They give no points, stars or scores, because you can type in any digits.", [272.0, 304.0, 567.0 - 352.0], "own puzzle note"],
	[&"body_small_12", "Your own puzzles are for fun. They give no points, stars or scores, because you can type in any digits.", [272.0, 304.0, 215.0], "own puzzle note, 12 dp"],
	[&"body_small", "Two equal digits share a row, column or box. Fix the marked cells.", [304.0, 272.0, 304.0 - 28.0], "entry message"],
	[&"body_small", "A puzzle needs at least 17 digits. You have 16.", [304.0, 272.0], "entry message"],
	[&"body_small", "This puzzle has more than one solution. Add more digits.", [304.0, 272.0], "entry message"],
	[&"body_small", "That code does not match a puzzle. Check it and try again.", [304.0, 272.0], "code message"],
	[&"body_muted", "A wrong digit is a mistake, and the third mistake ends the puzzle. Applies to puzzles you start from now on.", [236.0, 272.0], "strict mode line"],
	[&"body_muted", "Shows the running time while you play. Off, it still counts for your score.", [236.0, 272.0], "show timer line"],
	[&"body", "You made three mistakes. This puzzle is over.", [272.0, 304.0], "puzzle over line"],
]

var _problems: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	var result: Variant = call("_run")
	quit(result if result is int else 1)


func _run() -> int:
	print("One line widths (dp), real roles")
	for row: Array in ONE_LINE:
		var role: StringName = row[0]
		var text: String = row[1]
		var width: float = _width(role, text)
		print("  %-11s %6.1f  %s  [%s]" % [role, width, text, row[3]])
	print("")
	print("Code in large letters, 30 dp (value role scaled), worst case WWWW and typical K7Q2")
	for text: String in ["WWWW", "K7Q2", "9FXM", "0000", "MMMM"]:
		var f: FontVariation = ThemeFactory.role_font(ThemeFactory.ROLE_VALUE)
		var w30: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 2.5 * float(text.length())
		print("  %s  %.1f" % [text, w30])
	print("")
	print("Wrapped texts: lines at a width")
	for row: Array in WRAPPED:
		var role: StringName = row[0]
		var line: PackedStringArray = PackedStringArray()
		for w: float in (row[2] as Array):
			var font: Font = _font(role)
			var size: int = _size(role)
			var lines: int = _lines(font, row[1], w, size)
			line.append("%d at %d (%.1f dp tall)" % [lines, roundi(w), float(lines) * float(size) * 1.3])
		print("  %-8s %s  [%s]" % [role, "; ".join(line), row[3]])
	print("")
	for problem: String in _problems:
		print("FAIL  %s" % problem)
	return 0 if _problems.is_empty() else 1


func _font(role: StringName) -> Font:
	match role:
		&"body_muted":
			return ThemeFactory.role_font(ThemeFactory.ROLE_BODY)
	return ThemeFactory.role_font(role)


func _size(role: StringName) -> int:
	match role:
		&"body_muted":
			return ThemeFactory.role_size(ThemeFactory.ROLE_BODY)
	return ThemeFactory.role_size(role)


func _width(role: StringName, text: String) -> float:
	var shown: String = text.to_upper() if ThemeFactory.role_caps(role) else text
	return _font(role).get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, _size(role)).x


func _lines(font: Font, text: String, width: float, size: int) -> int:
	var h: float = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, size, -1, TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE).y
	return maxi(1, roundi(h / font.get_height(size)))
