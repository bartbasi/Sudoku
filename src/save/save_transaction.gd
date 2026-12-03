class_name SaveTransaction
extends RefCounted
## Writes several save files so that a kill at any moment leaves either none
## of the new data or all of it (QA 1.1 L1). Used when a puzzle is completed:
## the stats, the scoreboard, the daily log and the trophies must all show the
## completion or none of them may.
##
## How it works, with the durable SaveStore.write that already exists:
## 1. Each new file is written under a staging name ("pending_" plus the
##    name). The real files are not touched yet.
## 2. The marker file "completion.json" is written, naming the staged files.
##    This one atomic write is the commit point.
## 3. Each staged file is renamed over its real file (a rename is atomic),
##    then the marker is deleted.
## A kill before step 2 leaves the old files; recover() throws the staged
## files away. A kill after step 2 leaves a marker; recover() finishes the
## renames, which is safe to repeat. The puzzle's own save is deleted by the
## caller afterwards; if the app dies before that, the stats' last completed id
## keeps the puzzle from counting a second time.
## Owner: ui-systems-dev.

const MARKER_FILE: String = "completion.json"
const STAGE_PREFIX: String = "pending_"
## The only files a transaction may carry; the marker is checked against it.
const FILES: Array[String] = ["stats.json", "scores.json", "daily.json", "trophies.json"]

const DONE: int = 0
const FAILED: int = 1
## The test hook stop_after ended the run, as a kill would.
const STOPPED: int = 2


static func staged_path(dir: String, file_name: String) -> String:
	return dir.path_join(STAGE_PREFIX + file_name)


## Commits the files (name to data) in one transaction. A file that cannot be
## staged (over max_bytes) is left out and keeps its older version. Returns
## DONE, or FAILED when nothing was committed. stop_after is for tests: the
## run ends after that many steps (one per staged file, one for the marker, one
## per rename), leaving the folder as a kill at that point would. -1 runs it all.
static func run(dir: String, files: Dictionary, max_bytes: int, stop_after: int = -1) -> int:
	var steps: int = 0
	var staged: Array[String] = []
	for file_name: String in files:
		if not FILES.has(file_name):
			continue
		if stop_after >= 0 and steps >= stop_after:
			return STOPPED
		steps += 1
		if SaveStore.write(staged_path(dir, file_name), files[file_name] as Dictionary, max_bytes):
			staged.append(file_name)
		else:
			SaveStore.remove(staged_path(dir, file_name))
	if staged.is_empty():
		return FAILED
	if stop_after >= 0 and steps >= stop_after:
		return STOPPED
	steps += 1
	var names: Array = []
	names.append_array(staged)
	if not SaveStore.write(dir.path_join(MARKER_FILE), {"files": names}, SaveStore.MAX_BYTES_OTHER):
		_discard(dir)
		return FAILED
	for file_name: String in staged:
		if stop_after >= 0 and steps >= stop_after:
			return STOPPED
		steps += 1
		DirAccess.rename_absolute(staged_path(dir, file_name), dir.path_join(file_name))
	if stop_after >= 0 and steps >= stop_after:
		return STOPPED
	SaveStore.remove(dir.path_join(MARKER_FILE))
	return DONE


## Call before loading any save file. With a valid marker, finishes the
## renames; without one, deletes the staged files. Safe to call any time and
## any number of times.
static func recover(dir: String) -> void:
	var marker: Variant = SaveStore.read(dir.path_join(MARKER_FILE), SaveStore.MAX_BYTES_OTHER)
	if marker == null:
		_discard(dir)
		return
	var listed: Variant = (marker as Dictionary).get("files")
	var complete: bool = true
	if typeof(listed) == TYPE_ARRAY:
		for item: Variant in listed as Array:
			if typeof(item) != TYPE_STRING or not FILES.has(item as String):
				continue
			var staged: String = staged_path(dir, item as String)
			if FileAccess.file_exists(staged):
				if DirAccess.rename_absolute(staged, dir.path_join(item as String)) != OK:
					complete = false
	if complete:
		SaveStore.remove(dir.path_join(MARKER_FILE))
		_discard(dir)


static func _discard(dir: String) -> void:
	for file_name: String in FILES:
		SaveStore.remove(staged_path(dir, file_name))
