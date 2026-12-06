extends "res://tests/unit_test.gd"
## Badges draws all twenty trophies of Trophies.IDS and the three Top 10
## medals from the skin's tokens (DESIGN_SYSTEM.md 11.4), earned and locked, at
## the grid size (56 dp) and the detail size (96 dp). Drawing is checked
## through Badges.plan, the list of steps draw() runs, which needs no renderer.

const SKIN_PATHS: Array[String] = [
	"res://src/skins/pop_light.tres", "res://src/skins/pop_dark.tres", "res://src/skins/pop_mint.tres",
	"res://src/skins/pop_grape.tres", "res://src/skins/pop_ocean.tres",
]
const SIZES: Array[float] = [24.0, 32.0, 56.0, 96.0, 140.0]

## Each id's silhouette fill token, from the table of 11.4.
const FILLS: Dictionary[StringName, StringName] = {
	&"first_solve": &"medal_gold", &"solve_beginner": &"sticker_bg", &"solve_easy": &"hint_tag_bg",
	&"solve_medium": &"button_primary_bg", &"solve_hard": &"celebrate_bg", &"solve_expert": &"button_danger_bg",
	&"all_levels": &"medal_gold", &"no_hints": &"celebrate_bg", &"expert_no_hints": &"medal_gold",
	&"speedy": &"sticker_bg", &"high_score": &"button_primary_bg", &"solved_10": &"medal_bronze",
	&"solved_50": &"medal_silver", &"solved_100": &"medal_gold", &"daily_first": &"surface_bg",
	&"streak_3": &"medal_bronze", &"streak_7": &"medal_bronze", &"streak_30": &"medal_bronze",
	&"full_month": &"medal_gold", &"graduate": &"hint_tag_bg",
}
## The text token that pairs with each fill (checked by tools/design/check_contrast.gd).
const INKS: Dictionary[StringName, StringName] = {
	&"medal_gold": &"medal_ink", &"medal_silver": &"medal_ink", &"medal_bronze": &"medal_ink",
	&"sticker_bg": &"sticker_text", &"hint_tag_bg": &"hint_tag_text", &"button_primary_bg": &"button_primary_text",
	&"celebrate_bg": &"celebrate_text", &"button_danger_bg": &"button_danger_text", &"surface_bg": &"text",
}


func _skins() -> Array[GameSkin]:
	var skins: Array[GameSkin] = []
	for path: String in SKIN_PATHS:
		skins.append(load(path) as GameSkin)
	return skins


## Where a step puts ink, as a rect, hairlines and stroke width included.
func _extent(op: Badges.Op) -> Rect2:
	match op.kind:
		2:
			# A text step: only its start is known; its size is a line of the font.
			return Rect2(op.points[0], Vector2(op.size * 0.6 * float(op.text.length()), 0.0)).grow(0.0)
		3:
			return op.rect
		_:
			var low: Vector2 = op.points[0]
			var high: Vector2 = op.points[0]
			for p: Vector2 in op.points:
				low = Vector2(minf(low.x, p.x), minf(low.y, p.y))
				high = Vector2(maxf(high.x, p.x), maxf(high.y, p.y))
			return Rect2(low, high - low).grow(op.width * 0.5 + 0.25)


func _rect(side: float) -> Rect2:
	return Rect2(13.0, 7.5, side, side)


func test_every_trophy_has_a_badge() -> void:
	assert_eq(Trophies.IDS.size(), 20, "twenty trophies")
	for id: StringName in Trophies.IDS:
		assert_true(Badges.has_badge(id), "%s has a design" % id)
		assert_true(FILLS.has(id), "the test knows the fill of %s" % id)


func test_every_id_draws_earned_and_locked_at_every_size_in_every_skin() -> void:
	for skin: GameSkin in _skins():
		for id: StringName in Trophies.IDS:
			for side: float in SIZES:
				for earned: bool in [true, false]:
					var where: String = "%s %s at %d in %s" % [id, "earned" if earned else "locked", side, skin.id]
					var ops: Array[Badges.Op] = Badges.plan(id, _rect(side), skin, earned)
					assert_true(ops.size() >= 3, "%s draws something (%d steps)" % [where, ops.size()])
					var area: Rect2 = _rect(side).grow(0.5)
					for op: Badges.Op in ops:
						var extent: Rect2 = _extent(op)
						assert_true(area.encloses(extent), "%s stays inside its square (%s outside %s)" % [where, extent, area])


func test_draw_runs_on_a_canvas_item_without_error() -> void:
	var item: RID = RenderingServer.canvas_item_create()
	for skin: GameSkin in _skins():
		for id: StringName in Trophies.IDS:
			for side: float in [24.0, 32.0, 56.0, 96.0]:
				for earned: bool in [true, false]:
					Badges.draw_rid(item, id, _rect(side), skin, earned)
		Badges.draw_rid(item, &"no_such_trophy", _rect(56.0), skin, true)
		RenderingServer.canvas_item_clear(item)
	RenderingServer.free_rid(item)


func test_unknown_id_draws_nothing() -> void:
	for skin: GameSkin in _skins():
		for id: StringName in [&"", &"no_such_trophy", &"Speedy", &"streak_5"]:
			assert_eq(Badges.plan(id, _rect(56.0), skin, true).size(), 0, "nothing for '%s' earned" % id)
			assert_eq(Badges.plan(id, _rect(56.0), skin, false).size(), 0, "nothing for '%s' locked" % id)
			assert_false(Badges.has_badge(id), "'%s' has no badge" % id)
	assert_eq(Badges.plan(&"speedy", Rect2(0, 0, 0, 0), _skins()[0], true).size(), 0, "nothing in an empty rect")


func test_earned_badges_have_shadow_fill_outline_and_glyph() -> void:
	for skin: GameSkin in _skins():
		for id: StringName in Trophies.IDS:
			for side: float in [56.0, 96.0]:
				var where: String = "%s at %d in %s" % [id, side, skin.id]
				var ops: Array[Badges.Op] = Badges.plan(id, _rect(side), skin, true)
				var metrics: Dictionary[StringName, float] = Badges.metrics_for(side)
				# The hard shadow first, then the silhouette in the fill.
				assert_eq(ops[0].color, skin.shadow, "%s: shadow first" % where)
				assert_eq(ops[1].color, skin.get(FILLS[id]) as Color, "%s: the fill is %s" % [where, FILLS[id]])
				var outlines: int = 0
				var glyphs: int = 0
				for op: Badges.Op in ops:
					if op.kind == 1 and op.color == skin.outline and op.closed and is_equal_approx(op.width, metrics[&"outline"]):
						outlines += 1
					if op.kind == 2 or op.kind == 3 or (op.kind == 0 and op.color == (skin.get(INKS[FILLS[id]]) as Color)):
						glyphs += 1
				assert_true(outlines >= 1, "%s: an outline of %.0f dp" % [where, metrics[&"outline"]])
				assert_true(glyphs >= 1, "%s: a glyph" % where)
				# Never a hatch or a lock on an earned badge.
				for op: Badges.Op in ops:
					assert_ne(op.icon, Icons.LOCK, "%s: no lock when earned" % where)


func test_locked_badges_are_flat_hatched_and_locked() -> void:
	for skin: GameSkin in _skins():
		for id: StringName in Trophies.IDS:
			var where: String = "%s in %s" % [id, skin.id]
			var ops: Array[Badges.Op] = Badges.plan(id, _rect(56.0), skin, false)
			assert_eq(ops[0].color, skin.button_disabled_bg, "%s: flat disabled face first, no shadow" % where)
			var hatch: int = 0
			var locks: int = 0
			for op: Badges.Op in ops:
				if skin.shadow != skin.button_disabled_hatch and skin.shadow != skin.button_disabled_outline and skin.shadow != skin.button_disabled_text:
					assert_ne(op.color, skin.shadow, "%s: no shadow color" % where)
				assert_ne(op.kind, 2, "%s: no digits when locked" % where)
				if op.kind == 1 and op.color == skin.button_disabled_hatch:
					hatch += 1
					assert_eq(op.width, skin.hatch_w, "%s: hatch weight" % where)
				if op.kind == 3:
					locks += 1
					assert_eq(op.icon, Icons.LOCK, "%s: the lock replaces the glyph" % where)
					assert_eq(op.color, skin.button_disabled_text, "%s: lock color" % where)
					assert_eq(op.rect.size, Vector2(24.0, 24.0), "%s: a 24 dp lock at 56 dp" % where)
			assert_true(hatch >= 4, "%s: hatched (%d lines)" % [where, hatch])
			assert_eq(locks, 1, "%s: one lock" % where)
			var edge: Badges.Op = ops[ops.size() - 2]
			assert_eq(edge.color, skin.button_disabled_outline, "%s: disabled outline" % where)
		# The lock is 40 dp on the 96 dp badge.
		var big: Array[Badges.Op] = Badges.plan(&"first_solve", _rect(96.0), skin, false)
		assert_eq(big[big.size() - 1].rect.size, Vector2(40.0, 40.0), "a 40 dp lock at 96 dp")


func test_locked_differs_from_earned_by_shape_not_only_color() -> void:
	var skin: GameSkin = _skins()[0]
	for id: StringName in Trophies.IDS:
		var earned: Array[Badges.Op] = Badges.plan(id, _rect(56.0), skin, true)
		var locked: Array[Badges.Op] = Badges.plan(id, _rect(56.0), skin, false)
		var earned_kinds: Dictionary[int, bool] = {}
		var locked_kinds: Dictionary[int, bool] = {}
		for op: Badges.Op in earned:
			earned_kinds[op.kind] = true
		for op: Badges.Op in locked:
			locked_kinds[op.kind] = true
		assert_true(locked.size() > earned.size() or not earned_kinds.has(2) or not locked_kinds.has(2), "%s: locked has hatch lines and no digits" % id)
		assert_true(locked_kinds.has(3) and not locked_kinds.has(2), "%s: locked draws the lock, never a digit" % id)


func test_sizes_of_section_11_4() -> void:
	var small: Dictionary[StringName, float] = Badges.metrics_for(56.0)
	assert_eq(small[&"outline"], 2.0, "outline 2 at 56")
	assert_eq(small[&"shadow"], 3.0, "shadow 3 at 56")
	assert_eq(small[&"digit"], 18.0, "one digit 18 at 56")
	assert_eq(small[&"digits"], 13.0, "two or three digits 13 at 56")
	assert_eq(small[&"icon"], 24.0, "icon 24 at 56")
	assert_eq(small[&"pip"], 5.0, "pips 5 at 56")
	assert_eq(small[&"gap"], 2.0, "pip gap 2 at 56")
	var large: Dictionary[StringName, float] = Badges.metrics_for(96.0)
	assert_eq(large[&"outline"], 3.0, "outline 3 at 96")
	assert_eq(large[&"shadow"], 4.0, "shadow 4 at 96")
	assert_eq(large[&"digit"], 32.0, "one digit 32 at 96")
	assert_eq(large[&"digits"], 22.0, "two or three digits 22 at 96")
	assert_eq(large[&"icon"], 40.0, "icon 40 at 96")
	assert_eq(large[&"pip"], 8.0, "pips 8 at 96")
	assert_eq(large[&"gap"], 3.0, "pip gap 3 at 96")
	var tiny: Dictionary[StringName, float] = Badges.metrics_for(28.0)
	assert_true(tiny[&"digit"] < 10.0 and tiny[&"outline"] >= 1.0, "a small badge shrinks, keeping a hairline outline")


func test_the_shadow_stays_inside_the_square() -> void:
	var skin: GameSkin = _skins()[0]
	for side: float in [56.0, 96.0]:
		var ops: Array[Badges.Op] = Badges.plan(&"speedy", _rect(side), skin, true)
		var shadow: Rect2 = _extent(ops[0])
		var area: Rect2 = _rect(side)
		assert_true(is_equal_approx(shadow.end.x, area.end.x) or shadow.end.x <= area.end.x + 0.01, "shadow right edge at %d" % side)
		assert_true(shadow.end.x > area.end.x - 6.0, "the shadow reaches the square's edge at %d" % side)


func test_level_shields_show_the_level_as_a_digit_and_as_pips() -> void:
	var levels: Dictionary[StringName, int] = {&"solve_beginner": 1, &"solve_easy": 2, &"solve_medium": 3, &"solve_hard": 4, &"solve_expert": 5}
	for skin: GameSkin in _skins():
		for id: StringName in levels:
			for side: float in [56.0, 96.0]:
				var metrics: Dictionary[StringName, float] = Badges.metrics_for(side)
				var ink: Color = skin.get(INKS[FILLS[id]]) as Color
				var digits: Array[String] = []
				var filled: int = 0
				var outlined: int = 0
				for op: Badges.Op in Badges.plan(id, _rect(side), skin, true):
					if op.kind == 2:
						digits.append(op.text)
						assert_eq(op.size, metrics[&"digit"], "%s digit size at %d" % [id, side])
						assert_eq(op.color, ink, "%s digit color" % id)
					elif op.kind == 0 and op.points.size() == 4 and op.color == ink:
						var box: Rect2 = _extent_of_points(op.points)
						if is_equal_approx(box.size.x, metrics[&"pip"]):
							filled += 1
					elif op.kind == 1 and op.closed and op.points.size() == 4 and is_equal_approx(op.width, 1.0):
						outlined += 1
				assert_eq(digits, [str(levels[id])] as Array[String], "%s shows its digit" % id)
				assert_eq(filled, levels[id], "%s at %d: %d of 5 pips filled" % [id, side, levels[id]])
				assert_eq(outlined, 5 - levels[id], "%s at %d: the rest outlined" % [id, side])


func _extent_of_points(points: PackedVector2Array) -> Rect2:
	var low: Vector2 = points[0]
	var high: Vector2 = points[0]
	for p: Vector2 in points:
		low = Vector2(minf(low.x, p.x), minf(low.y, p.y))
		high = Vector2(maxf(high.x, p.x), maxf(high.y, p.y))
	return Rect2(low, high - low)


func test_number_badges_show_their_numbers() -> void:
	var numbers: Dictionary[StringName, String] = {
		&"first_solve": "1", &"high_score": "1000", &"solved_10": "10", &"solved_50": "50", &"solved_100": "100",
		&"streak_3": "3", &"streak_7": "7", &"streak_30": "30",
	}
	var skin: GameSkin = _skins()[0]
	for id: StringName in numbers:
		for side: float in [56.0, 96.0]:
			var metrics: Dictionary[StringName, float] = Badges.metrics_for(side)
			var found: bool = false
			for op: Badges.Op in Badges.plan(id, _rect(side), skin, true):
				if op.kind == 2:
					found = true
					assert_eq(op.text, numbers[id], "%s reads %s" % [id, numbers[id]])
					var expected: float = metrics[&"digit"] if numbers[id].length() == 1 else metrics[&"digits"]
					assert_eq(op.size, expected, "%s digit size at %d" % [id, side])
					assert_eq(op.color, skin.get(INKS[FILLS[id]]) as Color, "%s text token" % id)
			assert_true(found, "%s has its number at %d" % [id, side])


func test_icon_badges_use_the_icons_of_11_4() -> void:
	var skin: GameSkin = _skins()[0]
	var wanted: Dictionary[StringName, Array] = {
		&"all_levels": [Icons.STAR], &"no_hints": [Icons.HINT], &"expert_no_hints": [Icons.HINT], &"daily_first": [Icons.CHECK],
	}
	for id: StringName in wanted:
		var icons: Array[StringName] = []
		for op: Badges.Op in Badges.plan(id, _rect(96.0), skin, true):
			if op.kind == 3:
				icons.append(op.icon)
		assert_eq(icons, wanted[id] as Array[StringName], "%s draws %s" % [id, wanted[id]])
	var hint: Badges.Op = null
	for op: Badges.Op in Badges.plan(&"no_hints", _rect(96.0), skin, true):
		if op.kind == 3:
			hint = op
	assert_eq(hint.rect.size, Vector2(40.0, 40.0), "the hint icon is 40 dp at 96")


func test_distinct_silhouettes_and_families() -> void:
	var skin: GameSkin = _skins()[0]
	var seen: Dictionary[String, StringName] = {}
	for id: StringName in Trophies.IDS:
		var ops: Array[Badges.Op] = Badges.plan(id, _rect(96.0), skin, true)
		var key: String = var_to_str(ops[1].points) + var_to_str(ops[1].color)
		if seen.has(key):
			# Only the families may share a silhouette in the same color.
			assert_true(id.begins_with("streak_") or id.begins_with("solved_") or id == &"expert_no_hints" or id == &"solve_hard", "%s shares a look with %s" % [id, seen[key]])
		seen[key] = id
	# The five level badges share a shield and differ in fill.
	var shield: String = var_to_str(Badges.plan(&"solve_beginner", _rect(96.0), skin, true)[1].points)
	for id: StringName in [&"solve_easy", &"solve_medium", &"solve_hard", &"solve_expert"]:
		assert_eq(var_to_str(Badges.plan(id, _rect(96.0), skin, true)[1].points), shield, "%s shares the shield" % id)
	# The streaks share the flame, the counts the rosette.
	assert_eq(var_to_str(Badges.plan(&"streak_3", _rect(96.0), skin, true)[1].points), var_to_str(Badges.plan(&"streak_30", _rect(96.0), skin, true)[1].points), "streaks share the flame")
	assert_eq(var_to_str(Badges.plan(&"solved_10", _rect(96.0), skin, true)[1].points), var_to_str(Badges.plan(&"solved_100", _rect(96.0), skin, true)[1].points), "counts share the rosette")


func test_silhouettes_fill_the_square_without_leaving_the_box() -> void:
	var box: Rect2 = Rect2(10.0, 10.0, 100.0, 100.0)
	for shape: StringName in [Badges.SHIELD, Badges.STAR, Badges.HEXAGON, Badges.CIRCLE, Badges.OCTAGON, Badges.ROSETTE, Badges.FLAME, Badges.CALENDAR]:
		var points: PackedVector2Array = Badges.silhouette(shape, box, 100.0)
		assert_true(points.size() >= 6, "%s is a polygon" % shape)
		var bounds: Rect2 = _extent_of_points(points)
		assert_true(box.grow(0.01).encloses(bounds), "%s stays in its box" % shape)
		assert_true(bounds.size.x > 70.0 and bounds.size.y > 70.0, "%s fills most of its box (%s)" % [shape, bounds.size])
	assert_eq(Badges.silhouette(Badges.STAR, box, 100.0).size(), 10, "a five point star has ten corners")
	assert_eq(Badges.silhouette(Badges.HEXAGON, box, 100.0).size(), 6, "a hexagon has six")
	assert_eq(Badges.silhouette(Badges.OCTAGON, box, 100.0).size(), 8, "an octagon has eight")
	assert_eq(Badges.silhouette(Badges.SHIELD, box, 100.0).size(), 9, "the shield has nine points")
	assert_eq(Badges.silhouette(Badges.FLAME, box, 100.0).size(), 17, "the flame has seventeen points")


func test_medals_for_places_one_to_three() -> void:
	for skin: GameSkin in _skins():
		var colors: Dictionary[int, Color] = {1: skin.medal_gold, 2: skin.medal_silver, 3: skin.medal_bronze}
		for place: int in colors:
			for side: float in [24.0, 28.0]:
				var rect: Rect2 = Rect2(5.0, 5.0, side, side)
				var ops: Array[Badges.Op] = Badges.medal_plan(place, rect, skin)
				assert_eq(ops.size(), 3, "a disc, a ring and a digit for place %d" % place)
				assert_eq(ops[0].color, colors[place], "medal %d color in %s" % [place, skin.id])
				assert_eq(ops[1].color, skin.outline, "ring in outline")
				assert_eq(ops[1].width, 2.0, "a 2 dp ring")
				assert_eq(ops[2].text, str(place), "the place digit")
				assert_eq(ops[2].color, skin.medal_ink, "the digit in medal_ink")
				var area: Rect2 = rect.grow(0.5)
				assert_true(area.encloses(_extent(ops[0])), "the disc stays in its square")
				assert_true(area.encloses(_extent(ops[1])), "and so does its ring")
		for place: int in [-1, 0, 4, 10]:
			assert_eq(Badges.medal_plan(place, Rect2(0, 0, 28, 28), skin).size(), 0, "nothing for place %d" % place)


func test_medals_draw_without_error() -> void:
	var item: RID = RenderingServer.canvas_item_create()
	for skin: GameSkin in _skins():
		for place: int in range(-1, 6):
			for side: float in [24.0, 28.0, 64.0]:
				Badges.draw_medal_rid(item, place, Rect2(3.0, 3.0, side, side), skin)
		RenderingServer.canvas_item_clear(item)
	RenderingServer.free_rid(item)


func test_badge_view_is_a_passive_control() -> void:
	var view: BadgeView = BadgeView.new()
	assert_eq(view.mouse_filter, Control.MOUSE_FILTER_IGNORE, "a badge never takes taps")
	assert_eq(view.focus_mode, Control.FOCUS_NONE, "and no focus")
	view.trophy_id = &"speedy"
	view.earned = true
	assert_eq(view.trophy_id, &"speedy", "trophy_id")
	assert_true(view.earned, "earned")
	assert_eq(view.current_skin(), null, "no skin outside the tree and with none given")
	var skin: GameSkin = _skins()[4]
	view.skin = skin
	assert_eq(view.current_skin(), skin, "a given skin wins")
	view.free()


# Version 1.2: the rank emblem (DESIGN_SYSTEM.md 12.5)

func _filled_ops(ops: Array[Badges.Op]) -> Array[Badges.Op]:
	var fills: Array[Badges.Op] = []
	for op: Badges.Op in ops:
		if op.kind == 0:
			fills.append(op)
	return fills


## The chevron and star fills: every fill after the shield's own (shadow, if any, and the metal).
func _marks(ops: Array[Badges.Op], skin: GameSkin) -> Array[Badges.Op]:
	var marks: Array[Badges.Op] = []
	var metals: Array[Color] = [skin.medal_bronze, skin.medal_silver, skin.medal_gold]
	var after_metal: bool = false
	for op: Badges.Op in _filled_ops(ops):
		if after_metal and op.color == skin.medal_ink:
			marks.append(op)
		if metals.has(op.color):
			after_metal = true
	return marks


func test_all_ten_ranks_have_a_plan_in_every_skin_and_size() -> void:
	assert_eq(Badges.RANK_COUNT, 10, "ten ranks")
	for skin: GameSkin in _skins():
		for rank: int in 10:
			for side: float in [20.0, 24.0, 56.0, 96.0]:
				var ops: Array[Badges.Op] = Badges.rank_plan(rank, Rect2(1.0, 2.0, side, side), skin)
				assert_true(ops.size() >= 3, "rank %d at %d has steps in %s" % [rank, side, skin.id])
		for rank: int in [-1, 10, 99]:
			assert_eq(Badges.rank_plan(rank, Rect2(0, 0, 24, 24), skin).size(), 0, "nothing for rank %d" % rank)
		assert_eq(Badges.rank_plan(3, Rect2(0, 0, 0, 24), skin).size(), 0, "nothing for an empty rect")


func test_ranks_use_the_metal_of_their_tier() -> void:
	for skin: GameSkin in _skins():
		var tiers: Array[Color] = [skin.medal_bronze, skin.medal_silver, skin.medal_gold]
		for rank: int in 10:
			var expected: Color = tiers[0] if rank < 3 else (tiers[1] if rank < 6 else tiers[2])
			var fills: Array[Badges.Op] = _filled_ops(Badges.rank_plan(rank, Rect2(0, 0, 56, 56), skin))
			var found: bool = false
			for op: Badges.Op in fills:
				if op.color == expected:
					found = true
			assert_true(found, "rank %d is in its metal in %s" % [rank, skin.id])


func test_chevron_counts_climb_and_the_grandmaster_has_a_star() -> void:
	var skin: GameSkin = _skins()[0]
	for rank: int in 9:
		var marks: Array[Badges.Op] = _marks(Badges.rank_plan(rank, Rect2(0, 0, 56, 56), skin), skin)
		assert_eq(marks.size(), rank % 3 + 1, "rank %d has %d chevron(s)" % [rank, rank % 3 + 1])
	var grand: Array[Badges.Op] = _marks(Badges.rank_plan(9, Rect2(0, 0, 56, 56), skin), skin)
	assert_eq(grand.size(), 4, "three chevrons and a star")
	var top_most: float = 1000.0
	for op: Badges.Op in grand:
		top_most = minf(top_most, _extent(op).position.y)
	assert_true(_extent(grand[grand.size() - 1]).position.y == top_most, "the star is above the chevrons")


func test_every_rank_draws_differently() -> void:
	for skin: GameSkin in _skins():
		for side: float in [20.0, 24.0, 56.0]:
			var seen: Dictionary[String, int] = {}
			for rank: int in 10:
				var key: String = ""
				for op: Badges.Op in Badges.rank_plan(rank, Rect2(0, 0, side, side), skin):
					key += "%s|%s|%s;" % [op.kind, op.color, op.points]
				assert_false(seen.has(key), "rank %d looks like rank %d at %d in %s" % [rank, seen.get(key, -1), side, skin.id])
				seen[key] = rank


## Ranks within a tier differ by shape alone (chevron count), not by color.
func test_ranks_of_one_tier_differ_by_shape_not_color() -> void:
	var skin: GameSkin = _skins()[0]
	for tier_start: int in [0, 3, 6]:
		var counts: Dictionary[int, bool] = {}
		for rank: int in range(tier_start, mini(tier_start + 3, 9)):
			counts[_marks(Badges.rank_plan(rank, Rect2(0, 0, 24, 24), skin), skin).size()] = true
		assert_eq(counts.size(), 3, "three different chevron counts in the tier from %d" % tier_start)
	var champion: Array[Badges.Op] = _marks(Badges.rank_plan(8, Rect2(0, 0, 24, 24), skin), skin)
	var grandmaster: Array[Badges.Op] = _marks(Badges.rank_plan(9, Rect2(0, 0, 24, 24), skin), skin)
	assert_ne(champion.size(), grandmaster.size(), "Champion and Grandmaster are both gold and still differ")


func test_the_marks_stay_inside_the_shield() -> void:
	for skin: GameSkin in _skins():
		for rank: int in 10:
			for side: float in [20.0, 24.0, 56.0, 96.0]:
				var ops: Array[Badges.Op] = Badges.rank_plan(rank, Rect2(0, 0, side, side), skin)
				var sil: PackedVector2Array = PackedVector2Array()
				for op: Badges.Op in ops:
					if op.color == skin.medal_bronze or op.color == skin.medal_silver or op.color == skin.medal_gold:
						sil = op.points
				assert_true(sil.size() > 3, "the shield is found")
				var frame: Rect2 = Rect2(0, 0, side, side).grow(0.01)
				for op: Badges.Op in _marks(ops, skin):
					for p: Vector2 in op.points:
						assert_true(Geometry2D.is_point_in_polygon(p, sil) or _near_edge(p, sil), "a mark point %s is inside the shield, rank %d at %d" % [p, rank, side])
						assert_true(frame.has_point(p), "and inside the square")


func _near_edge(p: Vector2, poly: PackedVector2Array) -> bool:
	for i: int in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < 0.05:
			return true
	return false


func test_rank_outline_and_shadow_follow_12_5() -> void:
	assert_eq(Badges.rank_metrics(20.0)[&"outline"], 1.5, "1.5 dp at 20")
	assert_eq(Badges.rank_metrics(24.0)[&"outline"], 1.5, "1.5 dp at 24")
	assert_eq(Badges.rank_metrics(56.0)[&"outline"], 2.0, "2 dp at 56")
	assert_eq(Badges.rank_metrics(24.0)[&"shadow"], 0.0, "no shadow under 32")
	assert_eq(Badges.rank_metrics(31.9)[&"shadow"], 0.0, "no shadow just under 32")
	assert_eq(Badges.rank_metrics(56.0)[&"shadow"], 3.0, "3 dp from 56")
	var skin: GameSkin = _skins()[0]
	var small: Array[Badges.Op] = Badges.rank_plan(4, Rect2(0, 0, 24, 24), skin)
	var big: Array[Badges.Op] = Badges.rank_plan(4, Rect2(0, 0, 56, 56), skin)
	# A shadow is a fill before the shield's own metal fill.
	assert_eq(small[0].color, skin.medal_silver, "no shadow step at 24 dp: the metal comes first")
	assert_eq(big[0].color, skin.shadow, "a shadow step comes first at 56 dp")
	assert_eq(big[1].color, skin.medal_silver, "then the metal")


func test_ranks_draw_without_error_and_badge_view_shows_them() -> void:
	var item: RID = RenderingServer.canvas_item_create()
	for skin: GameSkin in _skins():
		for rank: int in range(-1, 11):
			for side: float in [20.0, 24.0, 56.0, 96.0]:
				Badges.draw_rank_rid(item, rank, Rect2(3.0, 3.0, side, side), skin)
		RenderingServer.canvas_item_clear(item)
	RenderingServer.free_rid(item)
	var view: BadgeView = BadgeView.new()
	assert_eq(view.rank_index, -1, "a trophy view by default")
	view.rank_index = 4
	assert_eq(view.rank_index, 4, "rank_index is kept")
	view.free()
