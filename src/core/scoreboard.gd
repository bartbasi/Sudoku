class_name Scoreboard
extends RefCounted
## The ten best final scores per level, the ten best overall, and the total of
## every final score ever added (ARCHITECTURE 17.2, GDD 17).
##
## Order: higher score first, then fewer seconds, then the entry added earlier.
##
## Saved form:
##   {"total": int, "entries": [ScoreEntry.to_dict(), ...]}
## "entries" holds every kept entry of all five lists in the order they were
## added, so a tie across levels keeps its meaning after a load. "total" is
## the sum of every score ever added.

const DataCheck := preload("res://src/core/data_check.gd")

const PER_LEVEL := 10
const OVERALL := 10
## A saved file never needs more than every list full; anything past this
## many entries is ignored on load.
const MAX_SAVED := PER_LEVEL * Levels.COUNT

var _lists: Array = []  # five Array[ScoreEntry], best first
var _total: int = 0
var _counter: int = 0


func _init() -> void:
	_reset_lists()


## Adds the score to the total, then tries the entry's level list. Returns its
## place 1 to 10, or 0 if it did not make the list. An invalid entry (null,
## level or score out of range) is ignored and returns 0 without touching the
## total.
func add(entry: ScoreEntry) -> int:
	if entry == null or not entry.is_valid():
		return 0
	_total = mini(_total + entry.score, DataCheck.MAX_EXACT)
	var stored: ScoreEntry = entry.copy()
	stored._order = _counter
	_counter += 1
	return _insert(stored)


## Best first. Empty for a level outside 0 to 4.
func top(level: int) -> Array[ScoreEntry]:
	var out: Array[ScoreEntry] = []
	if Levels.is_valid(level):
		var list: Array = _lists[level]
		for entry: ScoreEntry in list:
			out.append(entry)
	return out


## The OVERALL best across the five lists, same order rule.
func top_overall() -> Array[ScoreEntry]:
	var all: Array[ScoreEntry] = _all_entries()
	all.sort_custom(_before)
	var out: Array[ScoreEntry] = []
	for i: int in mini(OVERALL, all.size()):
		out.append(all[i])
	return out


func total_score() -> int:
	return _total


func entry_count() -> int:
	var count: int = 0
	for list: Array in _lists:
		count += list.size()
	return count


func reset() -> void:
	_reset_lists()
	_total = 0
	_counter = 0


func to_dict() -> Dictionary:
	var all: Array[ScoreEntry] = _all_entries()
	all.sort_custom(func(a: ScoreEntry, b: ScoreEntry) -> bool: return a._order < b._order)
	var items: Array = []
	for entry: ScoreEntry in all:
		items.append(entry.to_dict())
	return {"total": _total, "entries": items}


## Never null. An invalid entry is dropped, the lists are re-sorted and cut to
## PER_LEVEL, and a total below the sum of the kept entries is raised to it.
static func from_dict(data: Variant) -> Scoreboard:
	var board: Scoreboard = Scoreboard.new()
	if typeof(data) != TYPE_DICTIONARY:
		return board
	var dict: Dictionary = data
	var items_value: Variant = dict.get("entries")
	if typeof(items_value) == TYPE_ARRAY:
		var items: Array = items_value
		for i: int in mini(items.size(), MAX_SAVED):
			var entry: ScoreEntry = ScoreEntry.from_dict(items[i])
			if entry == null:
				continue
			entry._order = board._counter
			board._counter += 1
			board._insert(entry)
	var kept_sum: int = 0
	for entry: ScoreEntry in board._all_entries():
		kept_sum += entry.score
	var saved_total: int = 0
	if DataCheck.int_in(dict.get("total"), 0, DataCheck.MAX_EXACT):
		saved_total = int(dict["total"])
	board._total = clampi(maxi(saved_total, kept_sum), 0, DataCheck.MAX_EXACT)
	return board


func _reset_lists() -> void:
	_lists = []
	for level: int in Levels.COUNT:
		var list: Array[ScoreEntry] = []
		_lists.append(list)


func _all_entries() -> Array[ScoreEntry]:
	var all: Array[ScoreEntry] = []
	for list: Array in _lists:
		for entry: ScoreEntry in list:
			all.append(entry)
	return all


## True when a ranks strictly above b. A full tie is not "before", so the
## entry added earlier stays on top.
static func _outranks(a: ScoreEntry, b: ScoreEntry) -> bool:
	if a.score != b.score:
		return a.score > b.score
	return a.seconds < b.seconds


static func _before(a: ScoreEntry, b: ScoreEntry) -> bool:
	if _outranks(a, b):
		return true
	if _outranks(b, a):
		return false
	return a._order < b._order


## Puts the entry in its level's list. Returns the place 1 to 10, or 0.
func _insert(entry: ScoreEntry) -> int:
	var list: Array = _lists[entry.level]
	var index: int = list.size()
	for i: int in list.size():
		if _outranks(entry, list[i]):
			index = i
			break
	if index >= PER_LEVEL:
		return 0
	list.insert(index, entry)
	while list.size() > PER_LEVEL:
		list.pop_back()
	return index + 1
