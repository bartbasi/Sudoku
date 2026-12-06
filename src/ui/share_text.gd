class_name ShareText
extends RefCounted
## The sentences the Copy buttons put on the clipboard (GDD 28.2). Pure text;
## App.copy_text hands it to the system. "Sudoku" is the game's name.
## Owner: ui-systems-dev.

const COMPLETION: String = "I scored %d on this %s Sudoku puzzle. Play the same puzzle with code %s."
const PAUSE: String = "Try this %s Sudoku puzzle. Play it with code %s."


## From the completion screen: the final score, the level's name and the code
## with its hyphen.
static func completion(score: int, level_name: String, code: String) -> String:
	return COMPLETION % [score, level_name, code]


## From the pause menu.
static func pause(level_name: String, code: String) -> String:
	return PAUSE % [level_name, code]
