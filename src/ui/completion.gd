extends UiScreen
## The completion screen (GDD 12, DESIGN_SYSTEM.md 7.9). Shows the
## CompletionResult it is opened with: level, final time, points after
## hints, time bonus, final score, hints used, and NEW BEST TIME or NEW BEST
## SCORE when the result says so. Version 1.1 adds, when they apply, the Top 10
## place (with a medal for 1 to 3), the daily puzzle date and streak, a sticker
## for each new trophy (at most four in all, above the receipt) and confetti thrown once
## (GDD 12 and 21.4, DESIGN_SYSTEM.md 11.6).
##
## Version 1.2 (GDD 32.4, 29.7, 28.2 and 27.5, DESIGN_SYSTEM.md 12.6): the
## scrolling area reads, top to bottom, the stars row (filling once when the
## screen opens), the "Rank up" sticker when the rank rose (it arrives when the
## last star has filled), the trophy stickers (they start then too), the
## receipt with the Mistakes line of a strict puzzle, then the Top 10 place and
## the daily lines inside it, then the code block with Copy. The buttons stay
## fixed at the bottom. An own puzzle gets the short form: SOLVED!, its grade,
## a receipt with the time and the hints used and the note of GDD 27.5, and
## only Menu and Buy me a coffee. Play again starts a new ordinary
## puzzle at the same level with no dialog; Menu and Back go to the main menu. Under them the
## smaller Buy me a coffee button hands the support page to the phone's web
## browser (App.open_support_page, GDD 15.7); it does nothing while a puzzle
## is being made, so after Play again it stays quiet. The buttons work from
## the first frame. Side by side (4.11) the starburst takes the left half
## and the receipt, the buttons and Buy me a coffee the right half.
## Owner: ui-systems-dev.

## At most this many stickers show in all (11.6). With this many trophies or
## fewer, each has its own sticker; with more, MORE_AFTER stickers and one
## "And N more" (N is 2 or more).
const MAX_STICKERS: int = 4
const MORE_AFTER: int = 3
## A new trophy sticker slams in from this scale (DESIGN_SYSTEM.md 11.13).
const TROPHY_FROM_SCALE: float = 1.5
## The note under an own puzzle's receipt (GDD 27.5), word for word.
const OWN_NOTE: String = "Your own puzzles are for fun. They give no points, stars or scores, because you can type in any digits."
const OWN_HEADING: String = "Your own puzzle"
## The starburst shows only when it is at least this much taller than the
## SOLVED! sticker on it (dp).
const STAR_ROOM: float = 40.0

var result: CompletionResult = null
var time_value: Label = null
var points_value: Label = null
var bonus_value: Label = null
var score_value: Label = null
var hints_value: Label = null
## The stars row, null for an own puzzle (GDD 32.4). It fills once, when the
## screen opens.
var star_row: StarRow = null
## "Rank up: {title}", null when the rank did not rise (GDD 29.7).
var rank_up_sticker: Control = null
## "Mistakes" "{n} of 3", null unless the puzzle was strict (GDD 25.6).
var mistakes_value: Label = null
## The code block with Copy, null for an own puzzle.
var code_block: CodeBlock = null
## The note of GDD 27.5 on an own puzzle's receipt, else null.
var own_note: Label = null
## The 1.1 lines, null when the line does not show (GDD 21.4).
var rank_value: Label = null
var rank_medal: Control = null
var daily_value: Label = null
var streak_value: Label = null
## The new trophy stickers shown (at most MAX_STICKERS) and the
## "And N more" sticker, null when there is no more.
var trophy_stickers: Array[Control] = []
var more_sticker: Control = null
## Thrown once when the screen opens; the last child, never takes a tap.
var confetti: Confetti = null
var new_best_time: Control = null
var new_best_score: Control = null
var play_again_button: Button = null
var menu_button: Button = null
## The face of Buy me a coffee; coffee_touch is its 48 dp touch area.
var coffee_button: Button = null
var coffee_touch: Control = null
## The starburst, SOLVED! and the level first; the receipt and the buttons
## second (DESIGN_SYSTEM.md 4.11).
var halves: HalvesBox = null
## Holds the receipt. Side by side it scrolls when the receipt does not fit
## above the buttons; stacked it is as tall as the receipt.
var receipt_scroll: ScrollContainer = null
var _receipt_room: MarginContainer = null
var _receipt: Control = null
var _side: bool = false
var _trophy_room: MarginContainer = null
var _rank_row: CenterContainer = null
var _sticker_labels: Array[Label] = []
var _sticker_full_width: Array[float] = []


func open(new_payload: Variant) -> void:
	payload = new_payload
	result = new_payload as CompletionResult


func build() -> void:
	if result == null:
		result = CompletionResult.new()
	var s: GameSkin = skin()
	halves = HalvesBox.new()
	halves.name = "Halves"
	halves.skin = s
	halves.stacked_mode = HalvesBox.Stacked.FILL_FIRST
	halves.stacked_gap = s.space_m
	halves.side_gap = s.space_xl
	halves.arranged.connect(_on_arranged)
	column.add_child(halves)
	var stack: VBoxContainer = UiKit.vbox(s.space_m)
	stack.name = "Celebrate"
	halves.add_child(stack)

	var burst: Starburst = Starburst.new()
	burst.name = "Starburst"
	stack.add_child(burst)
	var solved_box: CenterContainer = CenterContainer.new()
	solved_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	solved_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	burst.add_child(solved_box)
	var solved: Control = UiKit.sticker(ThemeFactory.CELEBRATE_STICKER, ThemeFactory.CELEBRATE_DISPLAY, "Solved!", s.celebrate_tilt)
	solved.name = "Solved"
	solved_box.add_child(solved)
	# The starburst may shrink to nothing, but never below the tilted SOLVED!
	# sticker, so the level sticker under it never overlaps it.
	var keep_room: Callable = func() -> void:
		var sticker_height: float = ceilf(tilted_height(solved.custom_minimum_size, s.celebrate_tilt))
		burst.custom_minimum_size.y = sticker_height
		# Squeezed to the sticker's height only scraps of spikes show, so the
		# star is hidden until it has STAR_ROOM dp more than the sticker (7.9).
		burst.min_height_to_show = sticker_height + STAR_ROOM
	solved.minimum_size_changed.connect(keep_room)
	keep_room.call()

	var level_box: CenterContainer = CenterContainer.new()
	level_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var level_text: String = Levels.grade_name(result.own_level) if result.own else Levels.name_of(result.level)
	level_box.add_child(UiKit.sticker(ThemeFactory.STICKER, ThemeFactory.STICKER_LABEL, level_text, s.sticker_tilt))
	stack.add_child(level_box)

	var results: VBoxContainer = UiKit.vbox(s.space_m)
	results.name = "Results"
	halves.add_child(results)
	receipt_scroll = ScrollContainer.new()
	receipt_scroll.name = "ReceiptScroll"
	receipt_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	results.add_child(receipt_scroll)
	_receipt_room = MarginContainer.new()
	_receipt_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_receipt_room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	receipt_scroll.add_child(_receipt_room)

	# The new trophy stickers and, under them, the receipt card share the
	# scrolling area (DESIGN_SYSTEM.md 11.6).
	var body: VBoxContainer = UiKit.vbox(s.space_s)
	body.name = "ReceiptBody"
	_receipt_room.add_child(body)
	_receipt = body
	if not result.own:
		_add_stars_and_rank(body, s)
		_add_trophy_stickers(body, s)
	var receipt: PanelContainer = UiKit.panel(ThemeFactory.CARD)
	receipt.name = "Receipt"
	body.add_child(receipt)
	var rows: VBoxContainer = UiKit.vbox(s.space_xs)
	receipt.add_child(rows)
	if result.own:
		_build_own_receipt(rows)
	else:
		_build_receipt(rows, s)
	if not result.own and result.code != "":
		code_block = CodeBlock.new()
		code_block.setup(s, false)
		code_block.show_code(result.code, app, _copy_sentence)
		body.add_child(code_block)

	var buttons: HBoxContainer = UiKit.hbox(s.space_m)
	buttons.name = "Buttons"
	# The buttons with their shadow room, then Buy me a coffee right under
	# them with no gap: 8 dp between the faces, as on the title screen.
	var bottom: VBoxContainer = UiKit.vbox(0.0)
	bottom.name = "Bottom"
	results.add_child(bottom)
	bottom.add_child(UiKit.with_shadow_room(buttons, s))
	if not result.own:
		play_again_button = UiKit.button(ThemeFactory.BUTTON_PRIMARY, "Play again", Layout.BUTTON_TALL)
		play_again_button.name = "PlayAgain"
		play_again_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		play_again_button.pressed.connect(_on_play_again)
		buttons.add_child(play_again_button)
	# An own puzzle's one button is the full width primary one (12.6).
	menu_button = UiKit.button(ThemeFactory.BUTTON_SECONDARY if not result.own else ThemeFactory.BUTTON_PRIMARY, "Menu", Layout.BUTTON_TALL)
	menu_button.name = "Menu"
	menu_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_button.pressed.connect(_on_menu)
	buttons.add_child(menu_button)
	var coffee: UiKit.TouchTarget = UiKit.coffee_button()
	coffee_touch = coffee
	coffee_button = coffee.button
	coffee_button.pressed.connect(_on_coffee)
	bottom.add_child(coffee)
	halves.resized.connect(_fit_receipt)
	body.minimum_size_changed.connect(_fit_receipt)
	body.resized.connect(_fit_receipt)
	stack.minimum_size_changed.connect(_fit_receipt)
	_fit_receipt()
	_animate(solved)

	# Last child, so it draws above everything; it never takes a tap (11.6).
	confetti = Confetti.new()
	confetti.name = "Confetti"
	add_child(confetti)
	_throw_confetti()


## The receipt of an ordinary puzzle (7.9, 11.6 and 12.6).
func _build_receipt(rows: VBoxContainer, s: GameSkin) -> void:
	time_value = _line(rows, ThemeFactory.CAPTION, "Time", ThemeFactory.VALUE, UiKit.format_time(result.seconds))
	new_best_time = _new_best(rows, s, "New best time", Stats.NEW_BEST_TIME)
	points_value = _line(rows, ThemeFactory.CAPTION, "Points after hints", ThemeFactory.VALUE, str(result.points_after_hints))
	bonus_value = _line(rows, ThemeFactory.CAPTION, "Time bonus", ThemeFactory.VALUE, str(result.time_bonus))
	var rule: HSeparator = HSeparator.new()
	rule.theme_type_variation = ThemeFactory.RULE
	rows.add_child(rule)
	score_value = _line(rows, ThemeFactory.TITLE, "Score", ThemeFactory.DISPLAY_ACCENT, str(result.final_score))
	new_best_score = _new_best(rows, s, "New best score", Stats.NEW_BEST_SCORE)
	hints_value = _line(rows, ThemeFactory.CAPTION, "Hints used", ThemeFactory.VALUE, str(result.hints_used))
	# The Mistakes line, a strict puzzle only (GDD 25.6, 12.6).
	if result.strict:
		mistakes_value = _line(rows, ThemeFactory.CAPTION, "Mistakes", ThemeFactory.VALUE, "%d of %d" % [result.mistakes, GameSession.MAX_MISTAKES], null, "Mistakes")
	_add_v11_lines(rows)


## The own puzzle's short receipt (GDD 27.5, DESIGN_SYSTEM.md 12.6): the heading,
## the time and the hints used, a rule, and the note.
func _build_own_receipt(rows: VBoxContainer) -> void:
	rows.add_child(UiKit.label(ThemeFactory.HEADING, OWN_HEADING))
	time_value = _line(rows, ThemeFactory.CAPTION, "Time", ThemeFactory.VALUE, UiKit.format_time(result.seconds))
	hints_value = _line(rows, ThemeFactory.CAPTION, "Hints used", ThemeFactory.VALUE, str(result.hints_used))
	var rule: HSeparator = HSeparator.new()
	rule.theme_type_variation = ThemeFactory.RULE
	rows.add_child(rule)
	own_note = UiKit.label(ThemeFactory.BODY_MUTED, OWN_NOTE, true)
	own_note.name = "OwnNote"
	rows.add_child(own_note)
	# No score, bonus or best labels exist for it: keep the shared fields safe.
	points_value = null
	bonus_value = null
	score_value = null
	new_best_time = null
	new_best_score = null


## The stars row and, when the rank rose, the Rank up sticker (GDD 32.4, 29.7).
## Their room is there from the first frame.
func _add_stars_and_rank(body: VBoxContainer, s: GameSkin) -> void:
	var stars_box: CenterContainer = CenterContainer.new()
	stars_box.name = "StarsBox"
	stars_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(stars_box)
	star_row = StarRow.new()
	star_row.name = "Stars"
	stars_box.add_child(star_row)
	# Filled once, here: the screen is built once, so a change of window shape or
	# a trip to the browser never fills it again (GDD 32.4). Outside the tree it
	# is drawn finished.
	star_row.set_stars(result.stars, true, is_inside_tree())
	if result.rank_after > result.rank_before:
		var text: String = "Rank up: %s" % Career.rank_title(result.rank_after)
		rank_up_sticker = _rank_sticker(s, text)
		rank_up_sticker.name = "RankUp"
		_rank_row = _centered(rank_up_sticker, true)
		body.add_child(_rank_row)


## The Rank up sticker: the new rank's 24 dp emblem and the words, one line, on
## a celebrate sticker 30 dp tall, leaning like the trophy stickers.
func _rank_sticker(s: GameSkin, text: String) -> Control:
	var sticker: Control = UiKit.sticker(ThemeFactory.CELEBRATE_STICKER, ThemeFactory.CELEBRATE_STICKER_LABEL, text, s.sticker_tilt)
	var face: PanelContainer = sticker.get_node(^"Face") as PanelContainer
	face.ready.connect(func() -> void:
		var box: StyleBox = face.get_theme_stylebox(&"panel").duplicate() as StyleBox
		var margin: float = (PlaySizes.RANK_STICKER_H - PlaySizes.RANK_EMBLEM) * 0.5
		box.content_margin_top = margin
		box.content_margin_bottom = margin
		face.add_theme_stylebox_override(&"panel", box))
	var label: Label = face.get_child(0) as Label
	face.remove_child(label)
	var inside: HBoxContainer = UiKit.hbox(s.space_s)
	face.add_child(inside)
	var emblem: BadgeView = BadgeView.new()
	emblem.rank_index = result.rank_after
	emblem.custom_minimum_size = Vector2(PlaySizes.RANK_EMBLEM, PlaySizes.RANK_EMBLEM)
	emblem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	inside.add_child(emblem)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	inside.add_child(label)
	return sticker


## The sentence Copy puts on the clipboard (GDD 28.2).
func _copy_sentence() -> String:
	return ShareText.completion(result.final_score, Levels.name_of(result.level), result.code)


## The confetti is thrown once, as soon as the layout has given it its size (it
## fills the screen by its anchors, so its size is never set here). The screen
## is built once, so coming back from the browser or a change of window shape
## never throws it again (GDD 20.4).
func _throw_confetti() -> void:
	if not is_inside_tree():
		return
	if confetti.size.x > 0.0 and confetti.size.y > 0.0:
		confetti.burst()
	else:
		confetti.resized.connect(_burst_when_sized, CONNECT_ONE_SHOT)


func _burst_when_sized() -> void:
	if confetti.size.x > 0.0 and confetti.size.y > 0.0:
		confetti.burst()
	else:
		confetti.resized.connect(_burst_when_sized, CONNECT_ONE_SHOT)


## The rows 1.1 adds under the old receipt (GDD 21.4, DESIGN_SYSTEM.md 11.6),
## each only when it applies, behind a rule. None applies: no rule either, and
## the receipt is as in 1.0.
func _add_v11_lines(rows: VBoxContainer) -> void:
	var is_daily: bool = result.daily_date != "" and CalDate.label(result.daily_date) != ""
	var has_rank: bool = result.rank >= 1 and result.rank <= Scoreboard.PER_LEVEL
	var has_streak: bool = is_daily and result.streak >= 1
	if not (has_rank or is_daily):
		return
	var rule: HSeparator = HSeparator.new()
	rule.name = "V11Rule"
	rule.theme_type_variation = ThemeFactory.RULE
	rows.add_child(rule)
	if has_rank:
		var place: String = "%d in %s" % [result.rank, Levels.name_of(result.level)]
		var extra: Control = null
		if result.rank <= 3:
			var medal: MedalView = MedalView.new()
			medal.place = result.rank
			medal.custom_minimum_size = Vector2(UiSizes.MEDAL, UiSizes.MEDAL)
			extra = medal
		rank_value = _line(rows, ThemeFactory.CAPTION, "Top 10 place", ThemeFactory.VALUE, place, extra, "Rank")
		rank_medal = extra
	if is_daily:
		daily_value = _line(rows, ThemeFactory.CAPTION, "Daily puzzle", ThemeFactory.VALUE, CalDate.label(result.daily_date), null, "Daily")
	if has_streak:
		var flame: IconView = IconView.new()
		flame.icon = Icons.FLAME
		flame.theme_type_variation = ThemeFactory.VALUE
		flame.custom_minimum_size = Vector2(UiSizes.FLAME, UiSizes.FLAME)
		var text: String = "1 day" if result.streak == 1 else "%d days" % result.streak
		streak_value = _line(rows, ThemeFactory.CAPTION, "Daily streak", ThemeFactory.VALUE, text, flame, "Streak")


## A sticker for each new trophy: all of them with four or fewer, else three
## and one "And N more" (11.6). They sit above the receipt and slam in one
## after another from the first moment, their room kept from the first frame.
func _add_trophy_stickers(body: VBoxContainer, s: GameSkin) -> void:
	if result.new_trophies.is_empty():
		return
	# The stickers all lean the same way, so rows only one gap apart never touch
	# (alternate leans would need the tilt room of 13 dp between rows, and four
	# stickers would not fit above the receipt at 360 by 800). The block keeps
	# room for the ends of the first and last sticker to swing out.
	_trophy_room = MarginContainer.new()
	_trophy_room.name = "Trophies"
	_trophy_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_trophy_room)
	var holder: VBoxContainer = UiKit.vbox(s.space_s)
	holder.name = "TrophyRows"
	_trophy_room.add_child(holder)
	var shown: int = result.new_trophies.size() if result.new_trophies.size() <= MAX_STICKERS else MORE_AFTER
	for i: int in shown:
		var id: StringName = result.new_trophies[i]
		var sticker: Control = _trophy_sticker(s, id)
		sticker.name = "Trophy_%s" % id
		trophy_stickers.append(sticker)
		holder.add_child(_centered(sticker, false))
	var rest: int = result.new_trophies.size() - shown
	if rest > 0:
		more_sticker = UiKit.sticker(ThemeFactory.CELEBRATE_STICKER, ThemeFactory.CELEBRATE_STICKER_LABEL, "And %d more" % rest, s.celebrate_tilt)
		more_sticker.name = "MoreTrophies"
		holder.add_child(_centered(more_sticker, true))


## A sticker centered in a row. With tilt_room the row is as tall as the sticker
## is when tilted; without it the row is as tall as the face, which is right for
## stickers that lean the same way.
func _centered(item: Control, tilt_room: bool) -> CenterContainer:
	var center: CenterContainer = CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(item)
	var face: Control = item.get_node(^"Face") as Control
	var keep_room: Callable = func() -> void:
		center.custom_minimum_size.y = ceilf(tilted_height(item.custom_minimum_size, rad_to_deg(face.rotation))) if tilt_room else ceilf(item.custom_minimum_size.y)
	item.minimum_size_changed.connect(keep_room)
	keep_room.call()
	return center


## One trophy sticker: the earned badge at the left, then "New trophy: Speedy"
## wrapped to two lines at most, leaning counterclockwise like its neighbours.
func _trophy_sticker(s: GameSkin, id: StringName) -> Control:
	var text: String = "New trophy: %s" % Trophies.title_of(id)
	var sticker: Control = UiKit.sticker(ThemeFactory.STICKER, ThemeFactory.STICKER_LABEL, text, s.sticker_tilt)
	var face: PanelContainer = sticker.get_node(^"Face") as PanelContainer
	# A one line sticker is TROPHY_STICKER_H tall (11.6): the badge fits inside
	# the outline with less padding above and below than a text sticker has.
	face.ready.connect(func() -> void:
		var box: StyleBox = face.get_theme_stylebox(&"panel").duplicate() as StyleBox
		var margin: float = (UiSizes.TROPHY_STICKER_H - UiSizes.TROPHY_BADGE) * 0.5
		box.content_margin_top = margin
		box.content_margin_bottom = margin
		face.add_theme_stylebox_override(&"panel", box))
	var label: Label = face.get_child(0) as Label
	face.remove_child(label)
	var inside: HBoxContainer = UiKit.hbox(s.space_s)
	face.add_child(inside)
	var badge: BadgeView = BadgeView.new()
	badge.trophy_id = id
	badge.earned = true
	badge.skin = s
	badge.custom_minimum_size = Vector2(UiSizes.TROPHY_BADGE, UiSizes.TROPHY_BADGE)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	inside.add_child(badge)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# One line when the column allows it; _fit_receipt caps the width to the
	# room the column has (204 dp at the smallest window).
	label.custom_minimum_size.x = _text_width(ThemeFactory.STICKER_LABEL, label.text) + 1.0
	_sticker_labels.append(label)
	_sticker_full_width.append(label.custom_minimum_size.x)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	inside.add_child(label)
	return sticker


## The width of text on one line in the role a label variation uses, in dp.
static func _text_width(variation: StringName, text: String) -> float:
	var role: StringName = ThemeFactory.VARIATION_ROLES[variation]
	return ThemeFactory.role_font(role).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, ThemeFactory.role_size(role)).x


## Stacked, the receipt keeps its size and nothing scrolls (7.9), unless
## the window is too short for the stickers, the receipt and the buttons:
## then the starburst is gone, SOLVED! and the level sticker keep their own
## height, and the receipt scrolls in the height left. Side by side the
## receipt scrolls in the space above the buttons, which stay pinned at the
## bottom of the right half. While it scrolls it keeps room for its shadow
## inside the clipped scroll area.
func _on_arranged(side: bool) -> void:
	_side = side
	_fit_receipt()


## Stacked: the height the receipt may take, or INF before the first
## layout. Everything else in the column keeps its minimum height.
func _receipt_room_left() -> float:
	if halves.size.y <= 0.0:
		return INF
	var celebrate: Control = halves.get_child(0) as Control
	var results: VBoxContainer = halves.get_child(1) as VBoxContainer
	var bottom: Control = results.get_node(^"Bottom") as Control
	var gap: float = float(results.get_theme_constant(&"separation"))
	return halves.size.y - halves.stacked_gap - celebrate.get_combined_minimum_size().y - gap - bottom.get_combined_minimum_size().y


## Scrolls the receipt side by side, or stacked when it does not fit whole.
func _fit_receipt() -> void:
	var s: GameSkin = skin()
	_cap_sticker_labels(s)
	var left: float = INF if _side else _receipt_room_left()
	var need: float = _receipt.get_combined_minimum_size().y if _receipt != null else 0.0
	var scrolls: bool = _side or need > left
	receipt_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if scrolls else ScrollContainer.SCROLL_MODE_DISABLED
	receipt_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL if scrolls else Control.SIZE_FILL
	receipt_scroll.clip_contents = scrolls
	var height: float = maxf(0.0, floorf(left)) if scrolls and not _side else 0.0
	if not is_equal_approx(receipt_scroll.custom_minimum_size.y, height):
		receipt_scroll.custom_minimum_size.y = height
	var room: int = roundi(s.shadow_offset) if scrolls else 0
	_receipt_room.add_theme_constant_override(&"margin_right", room)
	_receipt_room.add_theme_constant_override(&"margin_bottom", room)
	_receipt_room.add_theme_constant_override(&"margin_left", 0)
	_receipt_room.add_theme_constant_override(&"margin_top", 0)


## A trophy label is as wide as its text, but at most the room the column
## leaves beside the badge (the sticker's own chrome is 36 dp, tilt included).
func _cap_sticker_labels(s: GameSkin) -> void:
	if _trophy_room != null:
		# The first and last sticker's ends swing out by half the widest face
		# times the sine of the lean.
		var widest: float = 0.0
		for sticker: Control in trophy_stickers:
			widest = maxf(widest, sticker.custom_minimum_size.x)
		var swing: int = ceili(widest * sin(deg_to_rad(s.sticker_tilt)) * 0.5)
		_trophy_room.add_theme_constant_override(&"margin_top", swing)
		_trophy_room.add_theme_constant_override(&"margin_bottom", swing if more_sticker == null else 0)
	if _receipt == null or _receipt.size.x <= 0.0:
		return
	var room: float = _receipt.size.x - 36.0 - UiSizes.TROPHY_BADGE - s.space_s
	for i: int in _sticker_labels.size():
		var width: float = minf(_sticker_full_width[i], maxf(room, 1.0))
		if not is_equal_approx(_sticker_labels[i].custom_minimum_size.x, width):
			_sticker_labels[i].custom_minimum_size.x = width


## The height a sticker face of size takes when tilted by tilt degrees.
static func tilted_height(size: Vector2, tilt: float) -> float:
	var angle: float = deg_to_rad(absf(tilt))
	return size.x * sin(angle) + size.y * cos(angle)


## Back goes to the main menu: there is nothing under this screen.
func handle_back() -> bool:
	_on_menu()
	return true


func _on_play_again() -> void:
	if app != null:
		app.start_new_puzzle(result.level)


func _on_coffee() -> void:
	if app != null and not app.is_generating():
		app.open_support_page()


func _on_menu() -> void:
	if app != null:
		app.goto(AppService.MAIN_MENU)


## A receipt line: caption at the left, value at the right, with an optional
## small mark (a medal or an icon) just before the value.
func _line(rows: VBoxContainer, caption_style: StringName, caption: String, value_style: StringName, value: String, mark: Control = null, line_name: String = "") -> Label:
	var line: HBoxContainer = UiKit.hbox(skin().space_s if mark != null else 0.0)
	if line_name != "":
		line.name = line_name
	rows.add_child(line)
	var left: Label = UiKit.label(caption_style, caption)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_child(left)
	if mark != null:
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(mark)
	var right: Label = UiKit.label(value_style, value)
	right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(right)
	return right


## A NEW BEST sticker under its line, shown only when the result has the bit.
func _new_best(rows: VBoxContainer, s: GameSkin, text: String, bit: int) -> Control:
	var holder: HBoxContainer = UiKit.hbox(0.0)
	holder.name = text.replace(" ", "")
	var tag: Control = UiKit.sticker(ThemeFactory.CELEBRATE_STICKER, ThemeFactory.CELEBRATE_LABEL, text, s.sticker_tilt)
	holder.add_child(tag)
	holder.visible = (result.new_best & bit) != 0
	rows.add_child(holder)
	return holder


## SOLVED! slams in and the final score counts up (Motion SOLVED_IN and
## SCORE_COUNT). Purely visual; the buttons already work.
func _animate(solved: Control) -> void:
	if not is_inside_tree():
		return
	solved.scale = Vector2(1.6, 1.6)
	var slam: Tween = solved.create_tween()
	slam.tween_property(solved, ^"scale", Vector2.ONE, Motion.SOLVED_IN).set_trans(Motion.trans(&"SOLVED_IN")).set_ease(Motion.ease_of(&"SOLVED_IN"))
	if not result.own:
		var final_score: int = result.final_score
		var count: Tween = score_value.create_tween()
		count.tween_method(func(value: float) -> void: score_value.text = str(roundi(value)), 0.0, float(final_score), Motion.SCORE_COUNT).set_trans(Motion.trans(&"SCORE_COUNT")).set_ease(Motion.ease_of(&"SCORE_COUNT"))
		for best: Control in [new_best_time, new_best_score]:
			if best.visible:
				best.modulate.a = 0.0
				var pop: Tween = best.create_tween()
				pop.tween_interval(Motion.SCORE_COUNT)
				pop.tween_property(best, ^"modulate:a", 1.0, Motion.NEW_BEST_IN).set_trans(Motion.trans(&"NEW_BEST_IN")).set_ease(Motion.ease_of(&"NEW_BEST_IN"))
	# The news arrives one thing at a time, after the last star has filled: the
	# Rank up sticker and the trophy stickers wait for it, their room kept (12.6).
	if rank_up_sticker != null:
		rank_up_sticker.modulate.a = 0.0
	for item: Control in _news_stickers():
		item.modulate.a = 0.0
		item.scale = Vector2(TROPHY_FROM_SCALE, TROPHY_FROM_SCALE)
	if star_row != null:
		star_row.finished.connect(_on_stars_finished, CONNECT_ONE_SHOT)
	else:
		_on_stars_finished()


## The trophy stickers and "And N more", in order.
func _news_stickers() -> Array[Control]:
	var stickers: Array[Control] = trophy_stickers.duplicate()
	if more_sticker != null:
		stickers.append(more_sticker)
	return stickers


## The last star has filled: the Rank up sticker rises in (Motion.RANK_IN) and
## sticker i slams in at TROPHY_STAGGER x (i + 1) after it (12.6).
func _on_stars_finished() -> void:
	if rank_up_sticker != null:
		var rest: float = rank_up_sticker.position.y
		rank_up_sticker.position.y = rest + PlaySizes.RANK_RISE
		var rise: Tween = rank_up_sticker.create_tween().set_parallel(true)
		rise.tween_property(rank_up_sticker, ^"modulate:a", 1.0, Motion.RANK_IN).set_trans(Motion.trans(&"RANK_IN")).set_ease(Motion.ease_of(&"RANK_IN"))
		rise.tween_property(rank_up_sticker, ^"position:y", rest, Motion.RANK_IN).set_trans(Motion.trans(&"RANK_IN")).set_ease(Motion.ease_of(&"RANK_IN"))
	var stickers: Array[Control] = _news_stickers()
	for i: int in stickers.size():
		var item: Control = stickers[i]
		var delay: float = Motion.TROPHY_STAGGER * float(i + 1)
		var slam_in: Tween = item.create_tween().set_parallel(true)
		slam_in.tween_property(item, ^"modulate:a", 1.0, Motion.TROPHY_IN).set_delay(delay)
		slam_in.tween_property(item, ^"scale", Vector2.ONE, Motion.TROPHY_IN).set_delay(delay).set_trans(Motion.trans(&"TROPHY_IN")).set_ease(Motion.ease_of(&"TROPHY_IN"))


## A round medal for places 1 to 3 on the receipt (Badges.draw_medal).
class MedalView extends Control:
	var place: int = 0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _notification(what: int) -> void:
		if what == NOTIFICATION_THEME_CHANGED:
			queue_redraw()

	func _draw() -> void:
		Badges.draw_medal(self, place, Rect2(Vector2.ZERO, size), UiKit.skin_of(self))
