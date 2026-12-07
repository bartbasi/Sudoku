extends "res://tests/unit_test.gd"
## LessonsScreen: every lesson in order, finished marks from the lesson
## progress, a row opens its lesson through App.goto, Back through App.go_back.

const Lx := preload("res://tests/lessons/lesson_fixtures.gd")


class FakeApp extends Node:
	var lessons: LessonProgress = LessonProgress.new()
	var opened: Array = []
	var backs: int = 0

	func goto(screen: StringName, payload: Variant = null) -> void:
		opened.append([screen, payload])

	func go_back() -> void:
		backs += 1


var screen: LessonsScreen
var app: FakeApp


func _build() -> void:
	var skin: GameSkin = Lx.light()
	app = FakeApp.new()
	screen = LessonsScreen.new()
	screen.app = app
	screen.skin = skin
	screen.theme = ThemeFactory.build(skin)
	screen.size = Vector2(360.0, 800.0)
	Lx.root().add_child(screen)
	screen.ensure_built()
	screen.notification(Control.NOTIFICATION_RESIZED)


func _free() -> void:
	screen.free()
	app.free()


func test_lists_every_lesson_in_order() -> void:
	_build()
	assert_eq(screen.rows.size(), 8)
	for i: int in screen.lessons.size():
		assert_eq(screen.lessons[i].number, i + 1)
		var title: Label = screen.rows[i].get_node(^"Line/Words/Title") as Label
		assert_eq(title.text, screen.lessons[i].title.to_upper())
		var subtitle: Label = screen.rows[i].get_node(^"Line/Words/Subtitle") as Label
		assert_eq(subtitle.text, screen.lessons[i].subtitle)
	_free()


func test_finished_lessons_show_a_check() -> void:
	_build()
	for i: int in 8:
		assert_false(screen.is_marked_finished(i))
	app.lessons.mark_finished("lesson_02")
	screen.on_shown()
	assert_true(screen.is_marked_finished(1))
	assert_false(screen.is_marked_finished(0))
	_free()


func test_every_lesson_opens_from_the_start() -> void:
	_build()
	for i: int in 8:
		screen.open_lesson(i)
	assert_eq(app.opened.size(), 8, "no lesson is locked")
	assert_eq(app.opened[3][0], &"lesson")
	assert_eq((app.opened[3][1] as Lesson).id, "lesson_04")
	screen.rows[0].pressed.emit()
	assert_eq((app.opened[8][1] as Lesson).id, "lesson_01")
	_free()


func test_practice_only_on_finished_lessons_6_to_8() -> void:
	_build()
	for i: int in 8:
		assert_eq(screen.practice_button_of(i), null, "nothing is finished yet")
	for number: int in [2, 6, 7]:
		app.lessons.mark_finished("lesson_%02d" % number)
	screen.on_shown()
	var got: Array[StringName] = []
	screen.practice_requested.connect(func(technique: StringName) -> void: got.append(technique))
	for i: int in 8:
		var button: Button = screen.practice_button_of(i)
		if i == 5 or i == 6:
			assert_ne(button, null, "lesson %d is finished" % (i + 1))
			assert_eq(button.text, "PRACTICE")
			button.pressed.emit()
		else:
			assert_eq(button, null, "no Practice on row %d" % (i + 1))
	assert_eq(got, [&"pointing", &"claiming"] as Array[StringName])
	app.lessons.mark_finished("lesson_08")
	screen.on_shown()
	screen.practice_button_of(7).pressed.emit()
	assert_eq(got[2], &"naked_pair")
	assert_eq(app.opened.size(), 0, "Practice does not open a lesson")
	_free()


## Finished lessons take room for the check badge; a title must wrap to a
## second line there rather than end in an ellipsis (Finding C, 12.18).
func test_no_title_is_cut_when_every_lesson_is_finished() -> void:
	var Card := preload("res://src/lessons/lesson_card.gd")
	var skin: GameSkin = Lx.light()
	for width: float in [320.0, 336.0, 360.0]:
		for finished: bool in [true, false]:
			var list: LessonsScreen = LessonsScreen.new()
			list.skin = skin
			list.theme = ThemeFactory.build(skin)
			list.size = Vector2(width, 800.0)
			list.safe_rect_override = Rect2(0.0, 0.0, width, 800.0)
			Lx.root().add_child(list)
			list.ensure_built()
			list.progress = LessonProgress.new()
			if finished:
				for number: int in range(1, 9):
					list.progress.mark_finished("lesson_%02d" % number)
			list.refresh()
			list.notification(Control.NOTIFICATION_RESIZED)
			# The test tree is not running, so containers do not sort. The check
			# works from what the layout asks for: the width the words get, the
			# height the title and row ask for, and the minimum sizes the list
			# stacks (a box container never overlaps them).
			var where: String = "%d dp, finished %s" % [int(width), str(finished)]
			var gap: float = skin.space_m
			for i: int in 8:
				var row: Button = list.rows[i]
				var title: Label = row.get_node(^"Line/Words/Title") as Label
				var subtitle: Label = row.get_node(^"Line/Words/Subtitle") as Label
				var expected: String = ThemeFactory.display_text(ThemeFactory.HEADING, list.lessons[i].title)
				assert_eq(title.text, expected, "%s: row %d shows the whole title" % [where, i + 1])
				assert_eq(title.text_overrun_behavior, TextServer.OVERRUN_NO_TRIMMING, "%s: row %d never trims" % [where, i + 1])
				assert_ne(title.autowrap_mode, TextServer.AUTOWRAP_OFF, "%s: row %d wraps" % [where, i + 1])
				var words_w: float = list.scroll.size.x - list.scroll.get_v_scroll_bar().get_combined_minimum_size().x - 2.0 * gap - skin.shadow_offset - LessonsScreen.NUMBER_SIDE - gap
				if finished:
					var badge: Control = row.get_node(^"Line/Finished") as Control
					assert_true(badge.visible, "%s: row %d shows its check" % [where, i + 1])
					words_w -= badge.get_combined_minimum_size().x + gap
				var font: Font = title.get_theme_font(&"font", ThemeFactory.HEADING)
				var font_size: int = title.get_theme_font_size(&"font_size", ThemeFactory.HEADING)
				for word: String in title.text.split(" ", false):
					assert_true(font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x <= words_w + 0.5, "%s: row %d word %s fits whole in %f dp" % [where, i + 1, word, words_w])
				var needed: float = Card.text_height(title, title.text, words_w)
				assert_true(needed > 0.0, "%s: row %d title measured" % [where, i + 1])
				assert_true(title.custom_minimum_size.y + 0.5 >= needed, "%s: row %d title asks for every line (%f of %f)" % [where, i + 1, title.custom_minimum_size.y, needed])
				assert_true(row.custom_minimum_size.y + 0.5 >= needed + subtitle.custom_minimum_size.y + 2.0 * gap + skin.shadow_offset, "%s: row %d is tall enough for its words" % [where, i + 1])
				assert_true(row.custom_minimum_size.y >= 72.0 - 0.5, "%s: row %d is a touch area" % [where, i + 1])
			list.free()


func test_back_goes_back() -> void:
	_build()
	screen.back_area.tap()
	assert_eq(app.backs, 1)
	_free()


func test_works_without_an_app() -> void:
	var lone: LessonsScreen = LessonsScreen.new()
	lone.ensure_built()
	lone.open_lesson(0)
	lone.refresh()
	assert_eq(lone.rows.size(), 8)
	assert_false(lone.is_marked_finished(0))
	lone.free()
