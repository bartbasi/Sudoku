class_name SolveHistory
extends RefCounted
## The final times of the last 20 solved puzzles of each level, oldest first
## (GDD 30). Only the time is stored. Reset stats clears it.
##
## Saved form: {"levels": [[t, ...], [t, ...], [t, ...], [t, ...], [t, ...]]}

const DataCheck := preload("res://src/core/data_check.gd")

const PER_LEVEL := 20

## One list per level.
var _levels: Array[PackedInt32Array] = []


func _init() -> void:
	for level: int in Levels.COUNT:
		_levels.append(PackedInt32Array())


## Appended as the newest; the oldest goes when there are 21. Ignored for an
## invalid level. Seconds are held to 0 to ScoreEntry.MAX_SECONDS.
func add(level: int, seconds: int) -> void:
	if not Levels.is_valid(level):
		return
	var list: PackedInt32Array = _levels[level]
	list.append(clampi(seconds, 0, ScoreEntry.MAX_SECONDS))
	if list.size() > PER_LEVEL:
		list = list.slice(list.size() - PER_LEVEL)
	_levels[level] = list


## Oldest first, a copy. Empty for an invalid level.
func times(level: int) -> PackedInt32Array:
	if not Levels.is_valid(level):
		return PackedInt32Array()
	return _levels[level].duplicate()


func clear() -> void:
	for level: int in Levels.COUNT:
		_levels[level] = PackedInt32Array()


func to_dict() -> Dictionary:
	var lists: Array = []
	for level: int in Levels.COUNT:
		lists.append(Array(_levels[level]))
	return {"levels": lists}


## Never null. Needs "levels" with exactly five lists, else the history is
## empty. A value that is not a whole number from 0 to MAX_SECONDS is dropped,
## and a list is cut to its last PER_LEVEL valid values.
static func from_dict(data: Variant) -> SolveHistory:
	var result: SolveHistory = SolveHistory.new()
	if typeof(data) != TYPE_DICTIONARY:
		return result
	var lists_value: Variant = (data as Dictionary).get("levels")
	if typeof(lists_value) != TYPE_ARRAY:
		return result
	var lists: Array = lists_value
	if lists.size() != Levels.COUNT:
		return result
	for item: Variant in lists:
		if typeof(item) != TYPE_ARRAY:
			return result
	for level: int in Levels.COUNT:
		var items: Array = lists[level]
		# From the newest end, so a huge damaged list costs one pass and keeps
		# the last valid values.
		var kept: PackedInt32Array = PackedInt32Array()
		var i: int = items.size() - 1
		while i >= 0 and kept.size() < PER_LEVEL:
			if DataCheck.int_in(items[i], 0, ScoreEntry.MAX_SECONDS):
				kept.append(int(items[i]))
			i -= 1
		kept.reverse()
		result._levels[level] = kept
	return result
