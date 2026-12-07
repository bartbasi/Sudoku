class_name AppService
extends Node
## The "App" autoload (docs/ARCHITECTURE.md section 11): settings, stats,
## lesson progress, the puzzle in progress, saving, navigation between
## screens and the Android lifecycle.
##
## The class name is AppService because the autoload itself is called App.
## Screens get this node through their app property, which goto() sets, so
## nothing here needs the autoload names to exist at compile time. Skins and
## Audio are found by path at startup; tests construct an AppService directly
## and point save_dir at a folder of their own under user://.
## Owner: ui-systems-dev.

signal settings_changed()
signal stats_changed()
signal session_changed(session: GameSession)
signal generation_started(level: int)
signal generation_finished(session: GameSession)
## The scoreboard, the daily log or the trophies changed.
signal records_changed()
## The app came back to the front (resumed or regained focus). Screens that
## show the date refresh on it, because midnight may have passed.
signal app_resumed()
## The check of start_own() finished. status is a CustomPuzzle status;
## conflict_cells are the cells that clash (ARCHITECTURE 18.7).
signal own_checked(status: int, conflict_cells: PackedInt32Array)

const SETTINGS_FILE: String = "settings.json"
const STATS_FILE: String = "stats.json"
const LESSONS_FILE: String = "lessons.json"
const PUZZLE_FILE: String = "puzzle.json"
const SCORES_FILE: String = "scores.json"
const DAILY_FILE: String = "daily.json"
const TROPHIES_FILE: String = "trophies.json"
const CAREER_FILE: String = "career.json"
const HISTORY_FILE: String = "history.json"
## How many lessons the game ships. The Graduate trophy needs only lessons 1
## to 5 (TrophyRules.GRADUATE_LESSONS).
const LESSON_COUNT: int = 8

const TITLE: StringName = &"title"
const INFO: StringName = &"info"
const ABOUT: StringName = &"about"
const MAIN_MENU: StringName = &"main_menu"
const FIRST_LAUNCH: StringName = &"first_launch"
const LEVEL_SELECT: StringName = &"level_select"
const PLAY: StringName = &"play"
const COMPLETION: StringName = &"completion"
const STATS: StringName = &"stats"
const SETTINGS: StringName = &"settings"
const LESSONS: StringName = &"lessons"
const LESSON: StringName = &"lesson"
const RECORDS: StringName = &"records"
const DAILY: StringName = &"daily"
const OWN_ENTRY: StringName = &"own_entry"
const CODE: StringName = &"code"
const PUZZLE_OVER: StringName = &"puzzle_over"

## check_code() answers.
const CODE_OK: int = 0
## After removing spaces and hyphens, not exactly eight ASCII letters or digits.
const CODE_SHAPE: int = 1
## Eight of them, but they do not make a puzzle.
const CODE_NO_MATCH: int = 2

const SCREEN_PATHS: Dictionary[StringName, String] = {
	TITLE: "res://scenes/ui/title_screen.tscn",
	INFO: "res://scenes/ui/info_screen.tscn",
	ABOUT: "res://scenes/ui/about_screen.tscn",
	MAIN_MENU: "res://scenes/ui/main_menu.tscn",
	FIRST_LAUNCH: "res://scenes/ui/first_launch.tscn",
	LEVEL_SELECT: "res://scenes/ui/level_select.tscn",
	PLAY: "res://scenes/ui/play_screen.tscn",
	COMPLETION: "res://scenes/ui/completion.tscn",
	STATS: "res://scenes/ui/stats_screen.tscn",
	SETTINGS: "res://scenes/ui/settings_screen.tscn",
	LESSONS: "res://scenes/lessons/lessons_screen.tscn",
	LESSON: "res://scenes/lessons/lesson_player.tscn",
	RECORDS: "res://scenes/ui/records_screen.tscn",
	DAILY: "res://scenes/ui/daily_screen.tscn",
	OWN_ENTRY: "res://scenes/ui/own_entry_screen.tscn",
	CODE: "res://scenes/ui/code_screen.tscn",
	PUZZLE_OVER: "res://scenes/ui/puzzle_over_screen.tscn",
}
## Screens that start a fresh stack: nothing sits under them, so Back on
## them never uncovers an old screen. The first launch offer, Info and About
## go over the title screen.
const ROOT_SCREENS: Array[StringName] = [TITLE, MAIN_MENU, PLAY, COMPLETION, PUZZLE_OVER]
const FIRST_LESSON_ID: String = "lesson_01"
## The "Buy me a coffee" page, opened in the phone's web browser.
const SUPPORT_URL: String = "https://buymeacoffee.com/playinc"

const GeneratingOverlay := preload("res://src/ui/generating_overlay.gd")
const JOB_MAKE: int = 0
const JOB_CHECK: int = 1
const JOB_PROVE: int = 2
const PRACTICE_QUESTION: String = "Start a new Medium puzzle?"
const IN_PROGRESS_TEXT: String = "Your %s puzzle is in progress. %s The current one will count as started, not completed."

var settings: Settings = Settings.new()
var stats: Stats = Stats.new()
var lessons: LessonProgress = LessonProgress.new()
var session: GameSession = null
var scoreboard: Scoreboard = Scoreboard.new()
var daily: DailyLog = DailyLog.new()
var trophies: Trophies = Trophies.new()
## Lifetime points and stars (GDD 29). Reset stats keeps it.
var career: Career = Career.new()
## The last 20 solved times of each level (GDD 30). Reset stats clears it.
var history: SolveHistory = SolveHistory.new()
## The half typed own puzzle, 81 values or empty. Kept only while the app
## runs, never saved (GDD 27.2).
var own_entry: PackedInt32Array = PackedInt32Array()
## Puts text on the clipboard. Nothing ever reads the clipboard. Tests swap in
## a recorder.
var clipboard_setter: Callable = Callable(DisplayServer, &"clipboard_set")
## Returns today's "YYYY-MM-DD" from the device clock. Tests replace it.
var date_source: Callable = Callable()

## Folder of the four save files. Always under user://; tests use a folder
## of their own.
var save_dir: String = "user://"
## Make puzzles and write the puzzle save on worker threads. Tests turn it
## off, because they run without frames; then every save is written at once.
var use_thread: bool = true
## Hands a web address to the system, which opens it in the browser. The
## game itself sends nothing. Tests swap in a recorder, so no test ever
## opens a browser.
var link_opener: Callable = Callable(OS, &"shell_open")
## The Skins and Audio services. Found at /root/Skins and /root/Audio when
## App enters the tree, unless a test set them first.
var skins: Node = null
var audio: Node = null

var _host: Control = null
var _stack: Array[Control] = []
var _names: Array[StringName] = []
var _thread: Thread = null
## What the worker thread does: JOB_MAKE a puzzle, JOB_CHECK an own puzzle
## or JOB_PROVE a saved own puzzle (see _process).
var _job: int = JOB_MAKE
## What a finished job gave (a Puzzle or a CustomCheck), held while the making
## a puzzle card must still show (Motion.MAKING_MIN); it is used once the card
## has shown long enough.
var _ready_result: Variant = null
var _holding: bool = false
## The own puzzle that passed the check, waiting for start_checked_own().
var _checked_own: Puzzle = null
## The saved own puzzle being proved on the worker thread; it is dropped when
## the proof fails (18.7, "Loading an own puzzle").
var _proving: GameSession = null
## The session that ended with the third mistake, kept for Try again.
var _over_session: GameSession = null
## The seed of the last Practice puzzle, so the next one is never the same.
var _last_practice_seed: int = -1
## The confirm dialog of a Practice tap, over the lesson screens.
var _practice_dialog: ConfirmDialog = null
var _practice_technique: StringName = &""
var _overlay: Control = null
var _fallback_skins: Dictionary[StringName, GameSkin] = {}
var _writer: SaveWriter = SaveWriter.new()
## A save of the puzzle is waiting for the end of this frame.
var _save_queued: bool = false
## Focus was lost while a puzzle was being made: it opens paused (GDD 8).
var _pause_on_arrival: bool = false
## Focus was lost while an own puzzle was checked and it passed: it opens paused.
var _own_pause: bool = false
## PLAY (&"play") or Continue (&"continue") was tapped while a saved own puzzle
## was being proved: it goes on when the proof ends (_finish_proof).
var _after_proof: StringName = &""
## The window is too small to play (GDD 8.1): the too small layer shows.
var _too_small: bool = false
var _layer: TooSmallLayer = null
## The date of the daily puzzle being made, "" for any other puzzle.
var _making_daily: String = ""
## The JSON text each records file last had on disk (written or loaded), so
## save_all writes only what changed (QA 1.1 L5). A file that was missing or
## damaged at load has no entry and is written at the next save.
var _on_disk: Dictionary[String, String] = {}
## TEST HOOK, never set by the game. Only tests/ui/test_app_v11_completion.gd
## sets it, to end the completion transaction after this many steps as a kill
## would (SaveTransaction.run). -1, the value in every real run, runs it whole.
var _kill_completion_after: int = -1


func _init() -> void:
	date_source = Callable(self, &"_system_date")


func _ready() -> void:
	if skins == null:
		skins = get_node_or_null(^"/root/Skins")
	if audio == null:
		audio = get_node_or_null(^"/root/Audio")
	if skins != null and skins.has_signal(&"skin_changed"):
		skins.connect(&"skin_changed", _on_skin_changed)
	set_process(false)
	load_all()
	_apply_audio()
	_apply_skin()
	var window: Window = get_tree().root
	window.size_changed.connect(_on_window_resized)
	_apply_dp_scale()
	check_window()


func _exit_tree() -> void:
	_join_thread()
	_stop_writer()


func _process(_delta: float) -> void:
	if _thread != null and not _thread.is_alive():
		_ready_result = _thread.wait_to_finish()
		_thread = null
		_holding = true
	if _holding and _overlay_hold_left() <= 0.0:
		var result: Variant = _ready_result
		_ready_result = null
		_holding = false
		set_process(false)
		_finish_job(result)


## A worker job is done (and its card has shown long enough).
func _finish_job(result: Variant) -> void:
	match _job:
		JOB_CHECK:
			_finish_check(result as CustomCheck)
		JOB_PROVE:
			_finish_proof(result as Puzzle)
		_:
			_finish_generation(result as Puzzle)


## Seconds the making a puzzle card must still show (7.14).
func _overlay_hold_left() -> float:
	if _overlay == null or not is_instance_valid(_overlay):
		return 0.0
	return float(_overlay.call(&"hold_left"))


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST:
			save_all()
			_pause_play_screen()
			if is_generating():
				_pause_on_arrival = true
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			app_resumed.emit()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			go_back()
		NOTIFICATION_PREDELETE:
			_join_thread()
			_stop_writer()


# Loading and saving -----------------------------------------------------------

## Reads every save file. Each part that is missing or fails validation takes
## its default (for the puzzle: none in progress); the others load as saved.
func load_all() -> void:
	# A completion that was cut short is finished first (SaveTransaction).
	SaveTransaction.recover(save_dir)
	_on_disk.clear()
	settings = Settings.from_dict(SaveStore.read(path_of(SETTINGS_FILE), SaveStore.MAX_BYTES_OTHER))
	stats = Stats.from_dict(SaveStore.read(path_of(STATS_FILE), SaveStore.MAX_BYTES_OTHER))
	lessons = LessonProgress.from_dict(SaveStore.read(path_of(LESSONS_FILE), SaveStore.MAX_BYTES_OTHER))
	var scores_data: Variant = SaveStore.read(path_of(SCORES_FILE), SaveStore.MAX_BYTES_OTHER)
	var daily_data: Variant = SaveStore.read(path_of(DAILY_FILE), SaveStore.MAX_BYTES_OTHER)
	var trophies_data: Variant = SaveStore.read(path_of(TROPHIES_FILE), SaveStore.MAX_BYTES_OTHER)
	var career_data: Variant = SaveStore.read(path_of(CAREER_FILE), SaveStore.MAX_BYTES_OTHER)
	var history_data: Variant = SaveStore.read(path_of(HISTORY_FILE), SaveStore.MAX_BYTES_OTHER)
	scoreboard = Scoreboard.from_dict(scores_data)
	daily = DailyLog.from_dict(daily_data)
	trophies = Trophies.from_dict(trophies_data)
	if scores_data != null:
		_on_disk[SCORES_FILE] = _text_of(scoreboard.to_dict())
	if daily_data != null:
		_on_disk[DAILY_FILE] = _text_of(daily.to_dict())
	if trophies_data != null:
		_on_disk[TROPHIES_FILE] = _text_of(trophies.to_dict())
	_load_career(career_data)
	history = SolveHistory.from_dict(history_data)
	if history_data != null:
		_on_disk[HISTORY_FILE] = _text_of(history.to_dict())
	_award_met_trophies()
	_over_session = null
	_proving = null
	var loaded: GameSession = load_session_file()
	_set_session(loaded)
	if loaded != null:
		# One source of truth for Auto Cross: the setting.
		loaded.set_auto_cross(settings.auto_cross)
		# With Show candidates off, Place is the only mode (GDD 4.5), as
		# set_show_candidates makes it during a session. A puzzle saved in
		# Cross out next to settings saved with it off (a kill between the
		# two writes, or a damaged file) would otherwise cross hidden
		# candidates with no button to switch back. Saved like any mode
		# change.
		if not settings.show_candidates and loaded.mode == GameSession.Mode.CROSS_OUT:
			loaded.set_mode(GameSession.Mode.PLACE)
		if loaded.is_own():
			_start_proof(loaded)
	session_changed.emit(session)


## The lifetime career (GDD 29.6). A missing or damaged file starts from the
## scoreboard's total and 0 stars, and is written at once, so the first start
## of 1.2 and the next completion agree and no Rank up shows.
func _load_career(data: Variant) -> void:
	var total: int = scoreboard.total_score()
	career = Career.from_dict(data, total)
	# from_dict answers the fallback for a missing or damaged file. Asking
	# again with another fallback tells that case from a file that was good.
	var good: bool = Career.from_dict(data, total + 1).lifetime_points() == career.lifetime_points()
	var text: String = _text_of(career.to_dict())
	if good:
		_on_disk[CAREER_FILE] = text
	elif SaveStore.write(path_of(CAREER_FILE), career.to_dict(), SaveStore.MAX_BYTES_OTHER):
		_on_disk[CAREER_FILE] = text


## The saved puzzle in progress, or null when there is none or it does not
## validate. Beyond GameSession.from_dict, the id must parse and name the
## same level; a custom id (an own puzzle) names a grade 0 to 5 instead. An
## own puzzle is proved afterwards by load_all (_start_proof).
func load_session_file() -> GameSession:
	var data: Variant = SaveStore.read(path_of(PUZZLE_FILE), SaveStore.MAX_BYTES_PUZZLE)
	if data == null:
		return null
	var loaded: GameSession = GameSession.from_dict(data)
	if loaded == null or loaded.is_completed or loaded.is_over():
		return null
	if loaded.is_own():
		return loaded if Levels.is_grade(loaded.level) else null
	var parsed: Dictionary = PuzzleId.parse(loaded.puzzle_id)
	if parsed.is_empty() or int(parsed.get("level", -1)) != loaded.level:
		return null
	return loaded


## Proves a saved own puzzle with CustomPuzzle.from_id, off the main thread
## (it may take as long as CustomPuzzle.MAX_NODES allows). Until it answers,
## is_generating() is true, so PLAY, Continue and New puzzle do nothing.
func _start_proof(loaded: GameSession) -> void:
	_proving = loaded
	_job = JOB_PROVE
	var id: String = loaded.puzzle_id
	if not use_thread:
		_finish_proof(CustomPuzzle.from_id(id))
		return
	_thread = Thread.new()
	var prove: Callable = func() -> Puzzle:
		return CustomPuzzle.from_id(id)
	if _thread.start(prove) != OK:
		_thread = null
		_finish_proof(CustomPuzzle.from_id(id))
		return
	set_process(true)


## The saved own puzzle is kept only when the proof found the same solution
## and grade. Anything else drops it and deletes the file as a damaged save
## (GDD 27.7).
func _finish_proof(proof: Puzzle) -> void:
	var checked: GameSession = _proving
	_proving = null
	_job = JOB_MAKE
	var paused_on_arrival: bool = _pause_on_arrival
	_pause_on_arrival = false
	var leaving: Control = _overlay
	_overlay = null
	var proved: bool = checked != null and session == checked \
			and proof != null and proof.solution == checked.solution and proof.level == checked.level
	if checked != null and session == checked and not proved:
		_save_queued = false
		_writer.remove(path_of(PUZZLE_FILE))
		_set_session(null)
		session_changed.emit(null)
	_leave_overlay(leaving)
	# PLAY was tapped meanwhile: do what it does now. The puzzle that held goes
	# on in; one that failed leaves PLAY to start a new puzzle.
	var after: StringName = _after_proof
	_after_proof = &""
	if after != &"":
		if after == &"play":
			play_now()
		elif has_puzzle_in_progress():
			# Continue: into the puzzle that held. A failed proof leaves the
			# main menu as it is, now without Continue (session_changed).
			goto(PLAY)
		if paused_on_arrival and current_screen() == PLAY:
			_pause_play_screen()


func path_of(file_name: String) -> String:
	return save_dir.path_join(file_name)


## Writes the puzzle in progress now, after any save still being written.
## Does nothing when there is none, and never writes a completed session, so
## a finished puzzle cannot come back as Continue (GDD 12, AT-51).
func save_session() -> void:
	_save_queued = false
	# A saved own puzzle that is still being proved is not written back.
	if not has_puzzle_in_progress() or _proving != null:
		return
	_writer.write_now(path_of(PUZZLE_FILE), session.to_dict(), SaveStore.MAX_BYTES_PUZZLE)


## A board change, mode switch or hint (GDD 14). With use_thread on, saves
## are gathered to one per frame: at the end of the frame the session takes
## a cheap snapshot here (GameSession.save_snapshot), and the worker turns it
## into data (snapshot_to_dict) and writes it, so a tap never waits for the
## undo history or the disk. A placement that closes a hint saves once.
## Without use_thread the save is written at once.
func request_session_save() -> void:
	if not use_thread:
		save_session()
		return
	if _save_queued:
		return
	_save_queued = true
	_queued_session_save.call_deferred()


func _queued_session_save() -> void:
	if not _save_queued:
		return
	_save_queued = false
	if has_puzzle_in_progress() and _proving == null:
		_writer.queue(path_of(PUZZLE_FILE), session.save_snapshot(), SaveStore.MAX_BYTES_PUZZLE, GameSession.snapshot_to_dict)


## True while a save of the puzzle waits for the end of the frame or for the
## worker.
func is_saving() -> bool:
	return _save_queued or _writer.has_pending()


## Writes any save still waiting and ends the save worker.
func _stop_writer() -> void:
	if _save_queued:
		save_session()
	_writer.stop()


func save_all() -> void:
	_save_settings()
	_save_stats()
	_save_lessons()
	_save_records()
	save_session()


func _save_settings() -> void:
	SaveStore.write(path_of(SETTINGS_FILE), settings.to_dict(), SaveStore.MAX_BYTES_OTHER)


func _save_stats() -> void:
	SaveStore.write(path_of(STATS_FILE), stats.to_dict(), SaveStore.MAX_BYTES_OTHER)


func _save_scores() -> void:
	_write_if_changed(SCORES_FILE, scoreboard.to_dict())


func _save_daily() -> void:
	_write_if_changed(DAILY_FILE, daily.to_dict())


func _save_trophies() -> void:
	_write_if_changed(TROPHIES_FILE, trophies.to_dict())


func _save_career() -> void:
	_write_if_changed(CAREER_FILE, career.to_dict())


func _save_history() -> void:
	_write_if_changed(HISTORY_FILE, history.to_dict())


static func _text_of(data: Dictionary) -> String:
	return JSON.stringify(data, "", true, true)


## Writes a records file (durable, size capped) unless its content is what
## is on disk already.
func _write_if_changed(file_name: String, data: Dictionary) -> void:
	var text: String = _text_of(data)
	if _on_disk.has(file_name) and _on_disk[file_name] == text:
		return
	if SaveStore.write(path_of(file_name), data, SaveStore.MAX_BYTES_OTHER):
		_on_disk[file_name] = text


## Startup rule (Development Manager, QA 1.1 L7): a player who updates from
## 1.0 gets every trophy the saved stats, daily log and lesson progress
## already earn, quietly, with today's date. Nothing announces them: only
## trophies that award() adds during a completion go into the completion
## result. Trophies that need one completion's details (no_hints,
## expert_no_hints, speedy, high_score) cannot be earned here. Repeating it
## adds nothing.
func _award_met_trophies() -> void:
	var added: bool = false
	for id: StringName in _earned_now(null):
		if trophies.award(id, today()):
			added = true
	if added:
		_save_trophies()


func _save_records() -> void:
	_save_scores()
	_save_daily()
	_save_trophies()
	_save_career()
	_save_history()


## The trophies the stores earn now. Graduate counts lessons 1 to 5 only
## (ARCHITECTURE 18.2), whatever the lesson file says about 6 to 8.
func _earned_now(result: CompletionResult) -> Array[StringName]:
	return TrophyRules.earned_now(stats, daily, lessons.finished_among(1, TrophyRules.GRADUATE_LESSONS), TrophyRules.GRADUATE_LESSONS, result)


# Dates ------------------------------------------------------------------------------

func _system_date() -> String:
	var now: Dictionary = Time.get_date_dict_from_system()
	return CalDate.make(int(now.get("year", 0)), int(now.get("month", 0)), int(now.get("day", 0)))


## Today's date as "YYYY-MM-DD" from date_source, or "" when the source gives
## nothing valid.
func today() -> String:
	if not date_source.is_valid():
		return ""
	var answer: Variant = date_source.call()
	return answer as String if CalDate.is_valid(answer) else ""


func _save_lessons() -> void:
	SaveStore.write(path_of(LESSONS_FILE), lessons.to_dict(), SaveStore.MAX_BYTES_OTHER)


# The puzzle in progress -------------------------------------------------------

## False for a completed session and for one that ended with the third
## mistake, so nothing can save it back (18.7).
func has_puzzle_in_progress() -> bool:
	return session != null and not session.is_completed and not session.is_over()


## True from the tap that starts a new puzzle until its play screen opens,
## including the wait that keeps the making a puzzle card up long enough.
func is_generating() -> bool:
	return _thread != null or _holding


## Picks a seed, makes the puzzle (on a worker thread unless use_thread is
## off), creates the session with the Auto Cross setting, records Started,
## saves, emits generation_finished and opens the play screen. Ignored while
## another puzzle is being made. Call abandon_puzzle() first when one is in
## progress; if one still is when the new puzzle is ready, it is abandoned
## then, so there is never more than one. The level becomes the last level
## started, saved at once (GDD 15.0).
func start_new_puzzle(level: int) -> void:
	if not Levels.is_valid(level) or is_generating():
		return
	settings.last_level = level
	_save_settings()
	_begin_generation(level, PuzzleSource.pick_seed(level, randi()), "")


## A daily puzzle (GDD 18): the same way as start_new_puzzle, with the seed
## from DailyPuzzle and the date on the session. last_level does not change.
## Ignored unless the date is playable today, the level is valid and no puzzle
## is being made.
func start_daily(date: String, level: int) -> void:
	if not Levels.is_valid(level) or is_generating():
		return
	if not DailyPuzzle.is_playable(date, today()):
		return
	_begin_generation(level, DailyPuzzle.seed_for(date, level), date)


## True when the puzzle in progress is the daily puzzle of that date and level.
func is_daily_in_progress(date: String, level: int) -> bool:
	return has_puzzle_in_progress() and date != "" and session.daily_date == date and session.level == level


## The puzzle with a code (GDD 28.5): an ordinary puzzle, so Started counts and
## the score, stars and records work as for any puzzle, but it is not chosen
## from level select, so last_level does not change. Ignored unless
## check_code(text) is CODE_OK and no puzzle is being made.
func start_code(text: String) -> void:
	if is_generating() or check_code(text) != CODE_OK:
		return
	var parsed: Dictionary = PuzzleId.parse(PuzzleCode.decode(text))
	if parsed.is_empty():
		return
	_begin_generation(int(parsed["level"]), int(parsed["seed"]), "")


## What a typed code is (GDD 28.3). Pure, so the screen can show the message.
## Spaces and hyphens are dropped; what is left must be exactly eight ASCII
## letters or digits (CODE_SHAPE), and must make a puzzle (CODE_NO_MATCH).
static func check_code(text: String) -> int:
	if text.length() > PuzzleCode.MAX_INPUT:
		return CODE_SHAPE
	var count: int = 0
	for i: int in text.length():
		var c: int = text.unicode_at(i)
		if c == 32 or c == 45:
			continue
		var is_letter_or_digit: bool = (c >= 48 and c <= 57) or (c >= 65 and c <= 90) or (c >= 97 and c <= 122)
		if not is_letter_or_digit:
			return CODE_SHAPE
		count += 1
	if count != PuzzleCode.LENGTH:
		return CODE_SHAPE
	return CODE_OK if PuzzleCode.decode(text) != "" else CODE_NO_MATCH


## A Practice puzzle (GDD 22.2): a Medium puzzle that needs the technique,
## never the same seed twice in a row. Like start_new_puzzle it makes Medium
## the last level started. An unknown technique is ignored.
func start_practice(technique: StringName) -> void:
	if is_generating():
		return
	var table: PackedInt64Array = PracticePuzzle.seeds_for(technique)
	if table.is_empty():
		return
	var start: int = randi()
	var seed_value: int = PracticePuzzle.seed_for(technique, start)
	var tries: int = 0
	while seed_value == _last_practice_seed and tries < table.size():
		start += 1
		seed_value = PracticePuzzle.seed_for(technique, start)
		tries += 1
	if seed_value < 0:
		return
	_last_practice_seed = seed_value
	settings.last_level = PracticePuzzle.LEVEL
	_save_settings()
	_begin_generation(PracticePuzzle.LEVEL, seed_value, "")


## Checks 81 typed digits (0 for empty) on the worker thread and emits
## own_checked. Starts nothing: the screen asks about a puzzle in progress,
## then calls start_checked_own() (GDD 27.8).
func start_own(givens: PackedInt32Array) -> void:
	if is_generating():
		return
	_checked_own = null
	_own_pause = false
	_job = JOB_CHECK
	var typed: PackedInt32Array = givens.duplicate()
	if not use_thread:
		_finish_check(CustomPuzzle.check(typed))
		return
	_show_overlay(-1)
	_thread = Thread.new()
	var check: Callable = func() -> CustomCheck:
		return CustomPuzzle.check(typed)
	if _thread.start(check) != OK:
		_thread = null
		_finish_check(CustomPuzzle.check(typed))
		return
	set_process(true)


func _finish_check(check: CustomCheck) -> void:
	var leaving: Control = _overlay
	_overlay = null
	# Focus lost during the check: the puzzle that passes opens paused, like
	# every other start (start_checked_own reads this).
	_own_pause = _pause_on_arrival
	_pause_on_arrival = false
	_job = JOB_MAKE
	var status: int = CustomPuzzle.BAD_INPUT
	var cells: PackedInt32Array = PackedInt32Array()
	if check != null:
		status = check.status
		cells = check.conflict_cells
		if status == CustomPuzzle.OK and check.puzzle != null:
			_checked_own = check.puzzle
	_leave_overlay(leaving)
	own_checked.emit(status, cells)


## Starts the own puzzle that start_own() checked: abandons any session first,
## counts no Started, leaves last_level alone, saves the puzzle, clears the
## typed entry and opens the play screen (GDD 27).
func start_checked_own() -> void:
	if is_generating() or _checked_own == null:
		return
	var puzzle: Puzzle = _checked_own
	var created: GameSession = GameSession.create_own(puzzle.id, puzzle.level, puzzle.givens, puzzle.solution, settings.auto_cross, settings.strict_mode)
	if created == null:
		push_error("App: the own puzzle could not be started")
		return
	_checked_own = null
	own_entry = PackedInt32Array()
	var paused_on_arrival: bool = _own_pause
	_own_pause = false
	_open_session(created)
	if _host != null:
		goto(PLAY)
		if paused_on_arrival or _too_small:
			_pause_play_screen()


func has_over_puzzle() -> bool:
	return _over_session != null


## Try again (GDD 25.5): the same puzzle as a fresh session, with no dialog.
## Counts Started like any new board, except for an own puzzle, and leaves the
## last level started alone. Needs the session on_puzzle_over() kept.
func retry_puzzle() -> void:
	if is_generating() or _over_session == null:
		return
	var fresh: GameSession = _over_session.fresh_copy(settings.auto_cross)
	if fresh == null:
		return
	_open_session(fresh)
	if _host != null:
		goto(PLAY)
		if _too_small:
			_pause_play_screen()


## The third mistake (GDD 25.4). The session is kept for Try again, its save
## is deleted and nothing is recorded: Started was counted when the board
## appeared.
func on_puzzle_over() -> void:
	if session == null or not session.is_over():
		return
	_over_session = session
	_save_queued = false
	_writer.remove(path_of(PUZZLE_FILE))
	_set_session(null)
	session_changed.emit(null)


## "own" for an own puzzle in progress, else the level's name.
func in_progress_name() -> String:
	if session == null:
		return ""
	return "own" if session.is_own() else Levels.name_of(session.level)


## The words of every confirm dialog that starts a puzzle (GDD 22.2, 27.8, 28.4).
func in_progress_text(question: String) -> String:
	return IN_PROGRESS_TEXT % [in_progress_name(), question]


## Copy buttons call this (GDD 28.2). Only writes; nothing is ever read back.
func copy_text(text: String) -> void:
	if clipboard_setter.is_valid():
		clipboard_setter.call(text)


## Practice was tapped on a lesson screen or the lessons list (GDD 22.2).
## Nothing in progress: the puzzle starts. Otherwise a dialog asks first, over
## the screen that asked; Keep playing, Back or a tap outside leaves the
## player there. Ignored while a puzzle is being made.
func request_practice(technique: StringName) -> void:
	if is_generating() or PracticePuzzle.seeds_for(technique).is_empty():
		return
	if not has_puzzle_in_progress():
		start_practice(technique)
		return
	if _host == null or (_practice_dialog != null and is_instance_valid(_practice_dialog)):
		return
	_practice_technique = technique
	_practice_dialog = ConfirmDialog.new()
	_practice_dialog.name = "PracticeConfirm"
	_practice_dialog.setup(current_skin(), in_progress_text(PRACTICE_QUESTION), "Keep playing", "Start new", ThemeFactory.BUTTON_DANGER)
	_practice_dialog.confirmed.connect(_on_practice_confirmed)
	_practice_dialog.cancelled.connect(_close_practice_dialog)
	_host.add_child(_practice_dialog)
	_practice_dialog.show_dialog()
	_keep_overlay_on_top()


## True while the Practice dialog is open.
func is_practice_dialog_open() -> bool:
	return _practice_dialog != null and is_instance_valid(_practice_dialog) and _practice_dialog.is_open()


func _on_practice_confirmed() -> void:
	var technique: StringName = _practice_technique
	_close_practice_dialog()
	abandon_puzzle()
	start_practice(technique)


func _close_practice_dialog() -> void:
	_practice_technique = &""
	if _practice_dialog != null and is_instance_valid(_practice_dialog):
		if _practice_dialog.get_parent() != null:
			_practice_dialog.get_parent().remove_child(_practice_dialog)
		_practice_dialog.queue_free()
	_practice_dialog = null


func _begin_generation(level: int, seed_value: int, daily_date: String) -> void:
	_making_daily = daily_date
	_job = JOB_MAKE
	generation_started.emit(level)
	if not use_thread:
		_finish_generation(PuzzleSource.get_puzzle(level, seed_value))
		return
	_show_overlay(level)
	_thread = Thread.new()
	var make: Callable = func() -> Puzzle:
		return PuzzleSource.get_puzzle(level, seed_value)
	if _thread.start(make) != OK:
		_thread = null
		_finish_generation(PuzzleSource.get_puzzle(level, seed_value))
		return
	set_process(true)


## Deletes the saved puzzle and its undo history and drops the session.
## Stats do not change (GDD 13.2).
func abandon_puzzle() -> void:
	_set_session(null)
	_save_queued = false
	_writer.remove(path_of(PUZZLE_FILE))
	session_changed.emit(null)


## Call once the session has completed. In GDD 12 order: records the stats
## with the puzzle's id (the New best bits come from the bests before this
## completion), writes the stats, deletes the saved puzzle, drops the
## session, and returns what the completion screen shows. Null if there is
## no completed session.
##
## All or nothing (QA 1.1 L1): the stats and every records file that changed
## are committed together by SaveTransaction, then the saved puzzle is
## deleted. Killed before the commit, nothing was counted and the puzzle comes
## back to be completed once. Killed after it, the next start finishes the
## commit, and the stats' last completed id makes the returning puzzle a
## repeat that adds nothing, so every store counts it exactly once.
func on_puzzle_completed() -> CompletionResult:
	if session == null or not session.is_completed:
		return null
	var result: CompletionResult = CompletionResult.new()
	result.seconds = session.elapsed_seconds()
	result.hints_used = session.hints_bought
	result.strict = session.strict
	result.mistakes = session.mistakes
	result.code = PuzzleCode.encode(session.puzzle_id)
	if not session.counts_for_records():
		# An own puzzle changes nothing but its own file (GDD 27.5): no stats,
		# scores, daily, career, history or trophy function is called.
		if session.is_own():
			result.own = true
			result.own_level = session.level
		result.level = -1
		_save_queued = false
		_writer.remove(path_of(PUZZLE_FILE))
		_set_session(null)
		session_changed.emit(null)
		return result
	result.level = session.level
	result.points_after_hints = session.score()
	result.time_bonus = session.time_bonus()
	result.final_score = session.final_score()
	result.stars = Stars.for_result(result.level, result.seconds, result.hints_used)
	result.rank_before = career.rank()
	result.rank_after = result.rank_before
	# A puzzle that comes back after a kill between the stats write and the
	# delete was counted already: it adds nothing anywhere.
	var repeat: bool = stats.has_completed(session.puzzle_id)
	result.new_best = stats.record_completion(result.level, result.seconds, result.final_score, session.puzzle_id)
	var day: String = today()
	if not repeat:
		var entry: ScoreEntry = ScoreEntry.new()
		entry.score = result.final_score
		entry.level = result.level
		entry.seconds = result.seconds
		entry.hints = result.hints_used
		entry.date = day
		entry.daily = session.daily_date != ""
		result.rank = scoreboard.add(entry)
		if entry.daily:
			result.daily_date = session.daily_date
			result.first_solve_of_day = daily.record(session.daily_date, result.level, result.seconds, result.final_score, day)
			result.streak = daily.current_streak(day)
		career.add(result.final_score, result.stars)
		result.rank_after = career.rank()
		history.add(result.level, result.seconds)
		for id: StringName in _earned_now(result):
			if trophies.award(id, day):
				result.new_trophies.append(id)
	elif session.daily_date != "":
		result.daily_date = session.daily_date
		result.streak = daily.current_streak(day)
	result.total_score = scoreboard.total_score()
	# True here means only that the test hook _kill_completion_after stopped the
	# save, as a kill would. The result is returned and the puzzle file is left.
	if _commit_completion(repeat):
		return result
	_save_queued = false
	_writer.remove(path_of(PUZZLE_FILE))
	_set_session(null)
	stats_changed.emit()
	records_changed.emit()
	session_changed.emit(null)
	return result


## Saves the result of a completion. A repeat changes nothing in the records,
## so the stats alone are written. Otherwise the stats and each records file
## whose content changed go in one SaveTransaction; if it cannot be staged, the
## files are written one by one as before. Returns true ONLY when the test hook
## _kill_completion_after stopped the transaction early, to imitate a kill; it
## does not mean "committed". In a real run it is always false.
func _commit_completion(repeat: bool) -> bool:
	var files: Dictionary = {STATS_FILE: stats.to_dict()}
	var texts: Dictionary = {}
	if not repeat:
		var records: Dictionary = {
			SCORES_FILE: scoreboard.to_dict(),
			DAILY_FILE: daily.to_dict(),
			TROPHIES_FILE: trophies.to_dict(),
			CAREER_FILE: career.to_dict(),
			HISTORY_FILE: history.to_dict(),
		}
		for file_name: String in records:
			var text: String = _text_of(records[file_name] as Dictionary)
			if not _on_disk.has(file_name) or _on_disk[file_name] != text:
				files[file_name] = records[file_name]
				texts[file_name] = text
	if files.size() == 1:
		_save_stats()
		return false
	var written: Array[String] = []
	var outcome: int = SaveTransaction.run(save_dir, files, SaveStore.MAX_BYTES_OTHER, _kill_completion_after, written)
	match outcome:
		SaveTransaction.DONE:
			# Only a file that was really written is on disk now. One left out
			# for its size stays unrecorded, so a later save tries it again.
			for file_name: String in texts:
				if written.has(file_name):
					_on_disk[file_name] = texts[file_name]
		SaveTransaction.FAILED:
			_save_stats()
			_save_records()
	return outcome == SaveTransaction.STOPPED


func _finish_generation(puzzle: Puzzle) -> void:
	var leaving: Control = _overlay
	_overlay = null
	var made_daily: String = _making_daily
	_making_daily = ""
	var created: GameSession = null
	if puzzle != null:
		created = GameSession.create(puzzle.id, puzzle.level, puzzle.givens, puzzle.solution, settings.auto_cross, settings.strict_mode)
	if created == null:
		push_error("App: the puzzle could not be made")
		_pause_on_arrival = false
		_leave_overlay(leaving)
		generation_finished.emit(null)
		return
	created.daily_date = made_daily
	_open_session(created)
	generation_finished.emit(created)
	if _host != null:
		goto(PLAY)
		# Focus lost or the window too small while it was made: it opens
		# paused, with the timer at 0:00 (GDD 8 and 8.1).
		if _pause_on_arrival or _too_small:
			_pause_play_screen()
	_pause_on_arrival = false
	_leave_overlay(leaving)


## Makes created the puzzle in progress, abandoning any other first (there is
## never more than one). A board that counts for records counts as Started;
## an own puzzle does not. Saves it and tells the screens.
func _open_session(created: GameSession) -> void:
	if session != null:
		abandon_puzzle()
	_set_session(created)
	var counts: bool = created.counts_for_records()
	if counts:
		stats.record_start(created.level)
		_save_stats()
	save_session()
	if counts:
		stats_changed.emit()
	session_changed.emit(created)


func _set_session(new_session: GameSession) -> void:
	# The over session is dropped when any other session is set (18.7).
	if new_session != null:
		_over_session = null
	if session != null:
		for pair: Array in _session_links():
			if session.is_connected(pair[0], pair[1]):
				session.disconnect(pair[0], pair[1])
	session = new_session
	if session != null:
		for pair: Array in _session_links():
			session.connect(pair[0], pair[1])


## The session signals that save the puzzle (ARCHITECTURE section 11).
func _session_links() -> Array[Array]:
	return [
		[&"board_changed", _on_board_changed],
		[&"mode_changed", _on_mode_changed],
		[&"hint_changed", _on_hint_changed],
		[&"puzzle_over", on_puzzle_over],
	]


func _on_board_changed(_cells: PackedInt32Array) -> void:
	request_session_save()


func _on_mode_changed(_mode: int) -> void:
	request_session_save()


func _on_hint_changed(_hint: Hint) -> void:
	request_session_save()


func _join_thread() -> void:
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null


# Settings, stats and lessons --------------------------------------------------

func set_sound(on: bool) -> void:
	settings.sound = on
	_apply_audio()
	_save_settings()
	settings_changed.emit()


## Only the built-in skins (Settings.SKIN_IDS); anything else is ignored.
func set_skin(id: StringName) -> void:
	if not Settings.SKIN_IDS.has(id):
		return
	settings.skin_id = id
	_save_settings()
	_apply_skin()
	settings_changed.emit()


## Also applies to the puzzle in progress, at once.
func set_auto_cross(on: bool) -> void:
	settings.auto_cross = on
	_save_settings()
	if session != null:
		session.set_auto_cross(on)
		save_session()
	settings_changed.emit()


## Show candidates (GDD 4.5). Off with the puzzle in progress in Cross out
## switches it to Place, which is a mode change like any other: no undo
## step, and saved. On again leaves the mode as it is. The play screen
## applies the setting to its PlayArea on settings_changed.
func set_show_candidates(on: bool) -> void:
	settings.show_candidates = on
	_save_settings()
	if not on and session != null and session.mode == GameSession.Mode.CROSS_OUT:
		session.set_mode(GameSession.Mode.PLACE)
		save_session()
	settings_changed.emit()


## Strict mode (GDD 25.1). Only puzzles made afterwards use it: a session
## keeps the mode it started with.
func set_strict_mode(on: bool) -> void:
	settings.strict_mode = on
	_save_settings()
	settings_changed.emit()


## Show timer (GDD 26). The play screen and the pause menu apply it at once.
func set_show_timer(on: bool) -> void:
	settings.show_timer = on
	_save_settings()
	settings_changed.emit()


## Clears every level's stats, the Top 10 and the progress chart; the level
## of a puzzle in progress keeps Started at 1 (an own puzzle has no Started to
## keep). Lesson progress, the career and the trophies are kept (Bart, Hard
## Stop 1; GDD 29.5).
func reset_stats() -> void:
	var counted: bool = has_puzzle_in_progress() and session.counts_for_records()
	stats.reset(session.level if counted else -1)
	scoreboard.reset()
	history.clear()
	_save_stats()
	_save_scores()
	_save_history()
	stats_changed.emit()
	records_changed.emit()


func record_lesson_finished(lesson_id: String) -> void:
	if lessons.mark_finished(lesson_id):
		_save_lessons()
		stats_changed.emit()
		var earned: bool = false
		for id: StringName in _earned_now(null):
			if trophies.award(id, today()):
				earned = true
		if earned:
			_save_trophies()
			records_changed.emit()


## Light candidates (ARCHITECTURE 17.10).
func set_faint_candidates(on: bool) -> void:
	settings.faint_candidates = on
	_save_settings()
	settings_changed.emit()


func answer_first_launch() -> void:
	settings.first_launch_answered = true
	_save_settings()
	settings_changed.emit()


## The skin in use: the Skins service's current skin, or, without the
## service, the built-in skin the settings name.
func current_skin() -> GameSkin:
	if skins != null:
		var current: GameSkin = skins.get(&"current") as GameSkin
		if current != null:
			return current
	return builtin_skin(settings.skin_id)


## A built-in skin by id, loaded from res://src/skins/; unknown ids give the
## default. Used when the Skins service is missing and for the skin previews.
func builtin_skin(id: StringName) -> GameSkin:
	if skins != null and skins.has_method(&"get_skin"):
		var found: GameSkin = skins.call(&"get_skin", id) as GameSkin
		if found != null:
			return found
	var key: StringName = id if Settings.SKIN_IDS.has(id) else Settings.DEFAULT_SKIN_ID
	if not _fallback_skins.has(key):
		_fallback_skins[key] = load("res://src/skins/%s.tres" % key) as GameSkin
	return _fallback_skins[key]


func _apply_audio() -> void:
	if audio != null:
		audio.set(&"enabled", settings.sound)


func _apply_skin() -> void:
	if skins != null and skins.has_method(&"apply"):
		# Emits skin_changed, which rebuilds the theme.
		skins.call(&"apply", settings.skin_id)
	else:
		_apply_theme()


func _on_skin_changed(_skin: GameSkin) -> void:
	_apply_theme()


func _apply_theme() -> void:
	if is_inside_tree():
		get_tree().root.theme = ThemeFactory.build(current_skin())


# Navigation ---------------------------------------------------------------------

## Called by the main scene: screens go into host. Every app start opens
## the title screen (GDD 15.0).
func attach_host(host: Control) -> void:
	_host = host
	goto(TITLE)
	if _too_small:
		_show_layer()


## PLAY on the title screen (GDD 15.0), and Skip on the first launch offer
## once answered: the offer while it is unanswered, pushed over the title
## screen; else the puzzle in progress; else a new puzzle at the last level
## started. Ignored while a puzzle is being made, so one tap never starts
## two puzzles.
func play_now() -> void:
	if _proving != null:
		# A saved own puzzle is still being proved: show the waiting card and
		# go on when the proof ends (_finish_proof), never a silent tap.
		_after_proof = &"play"
		_show_overlay(-1)
		return
	if is_generating():
		return
	if not settings.first_launch_answered:
		goto(FIRST_LAUNCH)
	elif has_puzzle_in_progress():
		goto(PLAY)
	else:
		start_new_puzzle(settings.last_level)


## Continue on the main menu: the puzzle in progress. While a saved own puzzle
## is being proved it shows the same waiting card as PLAY and goes in when the
## proof holds; when it fails the main menu stays, without Continue.
func continue_now() -> void:
	if _proving != null:
		_after_proof = &"continue"
		_show_overlay(-1)
		return
	if is_generating() or not has_puzzle_in_progress():
		return
	goto(PLAY)


func current_screen() -> StringName:
	return _names.back() if not _names.is_empty() else &""


func current_screen_node() -> Control:
	return _stack.back() if not _stack.is_empty() else null


## Opens a screen. The screens in ROOT_SCREENS (the title screen, the main
## menu, the play screen and the completion screen) start a fresh stack; the
## others, the first launch offer among them (over the title screen), go on
## top of the current screen, which stays under them, hidden, until Back. The payload
## goes to the screen's open() before it enters the tree; a lesson gets it
## through LessonPlayer.start().
func goto(screen: StringName, payload: Variant = null) -> void:
	if _host == null:
		return
	if not SCREEN_PATHS.has(screen):
		push_error("App: unknown screen %s" % screen)
		return
	# Stats is a tab of the records screen once that scene exists (ARCHITECTURE 17.8).
	if screen == STATS and ResourceLoader.exists(SCREEN_PATHS[RECORDS]):
		goto(RECORDS, &"stats")
		return
	var path: String = SCREEN_PATHS[screen]
	if not ResourceLoader.exists(path):
		push_warning("App: the %s screen is not built yet" % screen)
		return
	var scene: PackedScene = load(path) as PackedScene
	var node: Control = scene.instantiate() as Control if scene != null else null
	if node == null:
		push_error("App: %s is not a Control scene" % path)
		return
	if "app" in node:
		node.set(&"app", self)
	if node.has_method(&"open"):
		node.call(&"open", payload)
	_leave_top()
	if ROOT_SCREENS.has(screen):
		_clear_stack()
	elif not _stack.is_empty():
		_stack.back().visible = false
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_host.add_child(node)
	if node.has_method(&"ensure_built"):
		node.call(&"ensure_built")
	_stack.append(node)
	_names.append(screen)
	if screen == LESSON:
		_wire_lesson(node, payload)
	elif screen == LESSONS and node.has_signal(&"practice_requested"):
		node.connect(&"practice_requested", request_practice)
	_keep_overlay_on_top()
	_animate_in(node)


## Back: the screen on top handles it first (a dialog closes, the play
## screen opens or closes its pause menu). Otherwise the top screen closes
## and the one under it shows again. On the main menu alone Back opens the
## title screen; on any other last screen (the title screen) Back leaves the
## app, after saving (GDD 15.0).
func go_back() -> void:
	if is_generating() or _stack.is_empty():
		return
	# The Practice dialog sits over the screens: Back means Keep playing.
	if is_practice_dialog_open():
		_practice_dialog.cancel()
		return
	var top: Control = _stack.back()
	# Under the too small message, Back in the pause menu does nothing: it
	# would start the clock on a board nobody can see (GDD 8.1).
	if _too_small and current_screen() == PLAY and top.has_method(&"is_paused") and bool(top.call(&"is_paused")):
		return
	if top.has_method(&"handle_back") and bool(top.call(&"handle_back")):
		return
	if _stack.size() > 1:
		_pop()
	elif current_screen() == MAIN_MENU:
		goto(TITLE)
	else:
		save_all()
		if is_inside_tree():
			get_tree().quit()


## Opens lesson 1 over the main menu (the first launch offer's Start lesson).
## Falls back to the lessons list, or the main menu, if the lessons are not
## available.
func open_first_lesson() -> void:
	goto(MAIN_MENU)
	var lesson: Object = _find_lesson(FIRST_LESSON_ID)
	if lesson != null:
		goto(LESSON, lesson)
	else:
		goto(LESSONS)


## Opens the "Buy me a coffee" page in the web browser. Every Buy me a
## coffee button calls it (title screen, main menu, pause menu, Settings,
## completion screen and About), and so does the coffee cup on the play
## screen. The only place the game opens a web address.
func open_support_page() -> void:
	link_opener.call(SUPPORT_URL)


func _pop() -> void:
	_leave_top()
	var top: Control = _stack.pop_back()
	_names.pop_back()
	_host.remove_child(top)
	top.queue_free()
	if not _stack.is_empty():
		var under: Control = _stack.back()
		under.visible = true
		if under.has_method(&"on_shown"):
			under.call(&"on_shown")


func _clear_stack() -> void:
	for node: Control in _stack:
		_host.remove_child(node)
		node.queue_free()
	_stack.clear()
	_names.clear()


## The play screen is being covered or closed: save the puzzle (GDD 14).
func _leave_top() -> void:
	if current_screen() == PLAY:
		save_session()


func _pause_play_screen() -> void:
	var top: Control = current_screen_node()
	if current_screen() == PLAY and top != null and top.has_method(&"show_pause"):
		top.call(&"show_pause")


func _wire_lesson(node: Control, payload: Variant) -> void:
	if node.has_signal(&"finished"):
		node.connect(&"finished", record_lesson_finished)
	if node.has_signal(&"closed"):
		node.connect(&"closed", go_back)
	if node.has_signal(&"practice_requested"):
		node.connect(&"practice_requested", request_practice)
	if payload != null and node.has_method(&"start"):
		node.call(&"start", payload)


## Finds a lesson through LessonLibrary (lessons-dev), looked up by name so
## this file does not depend on it being built.
func _find_lesson(lesson_id: String) -> Object:
	var library: Script = global_script(&"LessonLibrary")
	if library == null:
		return null
	var all: Variant = library.call(&"load_all")
	if typeof(all) != TYPE_ARRAY:
		return null
	for item: Variant in all:
		if item is Object and (item as Object).get(&"id") == lesson_id:
			return item
	return null


## A script with a global class_name, or null if there is none.
static func global_script(class_id: StringName) -> Script:
	for info: Dictionary in ProjectSettings.get_global_class_list():
		if StringName(info.get("class", "")) == class_id:
			return load(String(info.get("path", ""))) as Script
	return null


func _animate_in(node: Control) -> void:
	if not node.is_inside_tree():
		return
	var shift: float = current_skin().space_xl
	node.modulate.a = 0.0
	node.position.x = shift
	var tween: Tween = node.create_tween().set_parallel(true)
	tween.tween_property(node, ^"modulate:a", 1.0, Motion.SCREEN_IN).set_trans(Motion.trans(&"SCREEN_IN")).set_ease(Motion.ease_of(&"SCREEN_IN"))
	tween.tween_property(node, ^"position:x", 0.0, Motion.SCREEN_IN).set_trans(Motion.trans(&"SCREEN_IN")).set_ease(Motion.ease_of(&"SCREEN_IN"))


## The making a puzzle overlay (7.14): at once a clear layer that takes
## every tap; the card follows if the puzzle takes longer than MAKING_DELAY.
func _show_overlay(level: int) -> void:
	if _host == null or _overlay != null:
		return
	_overlay = GeneratingOverlay.new()
	_overlay.set(&"level", level)
	_overlay.set(&"skin", current_skin())
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_host.add_child(_overlay)
	_overlay.call(&"ensure_built")
	_keep_layer_on_top()


## The play screen is in (or the puzzle failed): the overlay stays on top
## while its card and scrim go, taking no taps.
func _leave_overlay(leaving: Control) -> void:
	if leaving == null or not is_instance_valid(leaving):
		return
	if _host != null and leaving.get_parent() == _host:
		_host.move_child(leaving, -1)
	_keep_layer_on_top()
	leaving.call(&"leave")


func _keep_overlay_on_top() -> void:
	if _overlay != null and _host != null:
		_host.move_child(_overlay, -1)
	_keep_layer_on_top()


# Screen size ----------------------------------------------------------------------

func _on_window_resized() -> void:
	_apply_dp_scale()
	check_window()


## Re-checks the window's arrangement (DESIGN_SYSTEM.md 4.11) against the
## device safe area. App calls it at startup and on every size_changed.
func check_window() -> void:
	if is_inside_tree():
		apply_window(ScreenMetrics.safe_rect(get_tree().root))


## Shows or removes the too small layer for a window whose safe area is
## safe (in dp). Only the arrangement is decided here; each screen lays
## itself out from its own rect. Never saved (GDD 8.1).
func apply_window(safe: Rect2) -> void:
	var s: GameSkin = current_skin()
	var content: Rect2 = safe.grow(-s.page_margin)
	content.size = content.size.max(Vector2.ZERO)
	_set_too_small(Layout.arrangement(content, s) == Layout.Arrangement.TOO_SMALL)


## True while the window is too small and the too small layer shows.
func is_too_small() -> bool:
	return _too_small


## The too small layer node, or null while it does not show.
func too_small_layer() -> TooSmallLayer:
	return _layer


## Entering: the layer goes over every screen; on the play screen the pause
## menu opens under it (the timer stops) and the puzzle is saved, as on a
## focus loss (GDD 8.1). A puzzle being made opens paused. Leaving: the layer
## goes and the screen underneath shows as it was left.
func _set_too_small(on: bool) -> void:
	if on == _too_small:
		return
	_too_small = on
	if on:
		_show_layer()
		if current_screen() == PLAY:
			_pause_play_screen()
			save_session()
	else:
		_hide_layer()


func _show_layer() -> void:
	if _host == null or _layer != null:
		return
	_layer = TooSmallLayer.new()
	_layer.name = "TooSmall"
	_layer.skin = current_skin()
	_host.add_child(_layer)
	_layer.ensure_built()
	_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_keep_layer_on_top()


func _hide_layer() -> void:
	if _layer == null:
		return
	if is_instance_valid(_layer):
		if _layer.get_parent() != null:
			_layer.get_parent().remove_child(_layer)
		# Removed from the tree, so free it now: no frame may come to do it.
		_layer.free()
	_layer = null


func _keep_layer_on_top() -> void:
	if _layer != null and _host != null and _layer.get_parent() == _host:
		_host.move_child(_layer, -1)


## One canvas unit is one dp (ARCHITECTURE section 2).
func _apply_dp_scale() -> void:
	if is_inside_tree():
		ScreenMetrics.apply_dp_scale(get_tree().root)
