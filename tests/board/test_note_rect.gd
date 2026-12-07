extends "res://tests/unit_test.gd"
## PlayArea.note_height and note_rect() (the message strip under the board, or in
## the band's place when side by side). The rule is checked against a plain
## PlayArea given the same band height, at six window shapes, and the numbers
## measured at the time it was built are pinned. note_height 0 must change
## nothing.

const Fx := preload("res://tests/board/board_fixtures.gd")

const SHAPES: Array[Vector2] = [
	Vector2(320, 568), Vector2(320, 507), Vector2(360, 800),
	Vector2(690, 829), Vector2(690, 400), Vector2(600, 300),
]


const NOTE: float = 36.0
## Window shape: [strip, board, pad].
const PINS: Dictionary = {
	Vector2(320, 568): [Rect2(8, 260, 304, 36), Rect2(62, 56, 196, 196), Rect2(4, 304, 312, 144)],
	Vector2(320, 507): [Rect2(8, 199, 304, 36), Rect2(92.5, 56, 135, 135), Rect2(4, 243, 312, 144)],
	Vector2(360, 800): [Rect2(8, 408, 344, 36), Rect2(8, 56, 344, 344), Rect2(4, 464, 352, 216)],
	Vector2(690, 829): [Rect2(45, 521, 600, 36), Rect2(116.5, 56, 457, 457), Rect2(157, 565, 376, 144)],
	Vector2(690, 400): [Rect2(307, 56, 360, 36), Rect2(23, 8, 268, 268), Rect2(303, 88, 368, 192)],
	Vector2(600, 300): [Rect2(8, 71, 584, 36), Rect2(296.5, 56, 7, 7), Rect2(112, 115, 376, 144)],
}


func _place(area: PlayArea, shape: Vector2) -> void:
	var skin: GameSkin = Fx.light()
	area.skin = skin
	area.theme = ThemeFactory.build(skin)
	area.header_height = Layout.HEADER_ROW
	area.footer_height = 56.0
	Fx.root().add_child(area)
	area.position = Vector2(0.0, 32.0)
	area.size = Vector2(shape.x, maxf(1.0, shape.y - 32.0 - 24.0))
	area.notification(Control.NOTIFICATION_RESIZED)


func _rects_match(a: Rect2, b: Rect2) -> bool:
	return a.position.distance_to(b.position) < 0.001 and a.size.distance_to(b.size) < 0.001


func test_note_rect_follows_the_rule_at_every_shape() -> void:
	var gap: float = Fx.light().space_s
	for shape: Vector2 in SHAPES:
		var mine: PlayArea = PlayArea.new()
		mine.note_height = NOTE
		_place(mine, shape)
		var side: bool = mine.arrangement() == Layout.Arrangement.SIDE
		# A plain area given the band height the strip needs: its own layout is
		# the reference for everything the strip does not move.
		var plain: PlayArea = PlayArea.new()
		plain.set_band_height(NOTE if side else NOTE + gap)
		_place(plain, shape)
		var label: String = "at %s" % shape
		assert_eq(plain.arrangement(), mine.arrangement(), "arrangement " + label)
		assert_true(_rects_match(mine.band_rect(), plain.band_rect()), "band " + label)
		assert_true(_rects_match(mine.header_rect(), plain.header_rect()), "header " + label)
		assert_true(_rects_match(mine.footer_rect(), plain.footer_rect()), "footer " + label)
		assert_true(_rects_match(mine.pad.get_rect(), plain.pad.get_rect()), "pad " + label)
		var note: Rect2 = mine.note_rect()
		if side:
			assert_true(_rects_match(note, mine.band_rect()), "side by side the strip is the band %s" % label)
			assert_true(_rects_match(mine.view.get_rect(), plain.view.get_rect()), "board stays " + label)
		else:
			var band: Rect2 = plain.band_rect()
			assert_true(absf(mine.view.position.y - (plain.view.position.y - band.size.y)) < 0.001, "board moved up by the band " + label)
			assert_eq(mine.view.position.x, plain.view.position.x, "board x " + label)
			assert_eq(mine.view.size, plain.view.size, "board size " + label)
			assert_true(absf(note.position.y - (mine.view.get_rect().end.y + gap)) < 0.001, "space_s under the board %s" % label)
			assert_eq(note.position.x, band.position.x, "strip x " + label)
			assert_eq(note.size, Vector2(band.size.x, NOTE), "strip as wide as the band, note_height tall " + label)
		assert_true(note.has_area(), "the strip has an area " + label)
		assert_true(_rects_match(mine.note_rect_global(), mine.get_global_transform() * note), "global " + label)
		plain.free()
		mine.free()


## Numbers measured when the strip was built (they equaled the entry screen's
## own layout of that time to 0.001): note height 36, footer 56, header Layout.HEADER_ROW,
## the Pop light skin, 32 dp above and 24 dp below the area.
func test_note_rect_pinned_numbers() -> void:
	for shape: Vector2 in PINS:
		var area: PlayArea = PlayArea.new()
		area.note_height = NOTE
		_place(area, shape)
		var want: Array = PINS[shape]
		assert_eq(area.note_rect(), want[0], "note at %s" % shape)
		assert_eq(area.view.get_rect(), want[1], "board at %s" % shape)
		assert_eq(area.pad.get_rect(), want[2], "pad at %s" % shape)
		area.free()


func test_note_height_zero_changes_nothing() -> void:
	for shape: Vector2 in SHAPES:
		var plain: PlayArea = PlayArea.new()
		_place(plain, shape)
		var set_then_cleared: PlayArea = PlayArea.new()
		set_then_cleared.note_height = 36.0
		_place(set_then_cleared, shape)
		set_then_cleared.note_height = 0.0
		assert_eq(plain.note_rect(), Rect2(), "no strip")
		assert_eq(set_then_cleared.note_rect(), Rect2(), "none again at %s" % shape)
		assert_true(_rects_match(plain.view.get_rect(), set_then_cleared.view.get_rect()), "board %s" % shape)
		assert_true(_rects_match(plain.pad.get_rect(), set_then_cleared.pad.get_rect()), "pad %s" % shape)
		assert_true(_rects_match(plain.band_rect(), set_then_cleared.band_rect()), "band %s" % shape)
		plain.free()
		set_then_cleared.free()


func test_note_height_does_not_leak_into_set_band_height() -> void:
	var area: PlayArea = PlayArea.new()
	_place(area, Vector2(360, 800))
	area.set_band_height(70.0)
	var band: Rect2 = area.band_rect()
	area.note_height = 36.0
	area.note_height = 0.0
	assert_true(_rects_match(area.band_rect(), band), "the lesson card's band height comes back")
	area.free()


func test_area_laid_out_fires_on_layout() -> void:
	var area: PlayArea = PlayArea.new()
	_place(area, Vector2(360, 800))
	var fired: Array[int] = [0]
	area.area_laid_out.connect(func() -> void: fired[0] += 1)
	area.note_height = 36.0
	assert_true(fired[0] > 0)
	area.free()
