extends UiScreen
## The stats screen (GDD 13, DESIGN_SYSTEM.md 7.10): a title row over a
## StatsBody. Version 1.1 shows the same body as the Stats tab of the Scores
## screen; this screen stays for tests and any direct use, and exposes the
## body's members.
## Owner: ui-systems-dev.

## Lessons the game ships (GDD 13.1: "M is the number of lessons").
const LESSON_COUNT: int = AppService.LESSON_COUNT

var body: StatsBody = null

## Per level: the value labels by key, for tests and refresh.
var values: Array[Dictionary]:
	get:
		return body.values
var bars: Array[ProgressBar]:
	get:
		return body.bars
var lessons_value: Label:
	get:
		return body.lessons_value
var lesson_squares: LessonSquares:
	get:
		return body.lesson_squares


func build() -> void:
	var s: GameSkin = skin()
	var stack: VBoxContainer = UiKit.vbox(s.space_s)
	column.add_child(stack)
	stack.add_child(UiKit.title_row("Stats", s.space_s, _on_back_pressed))
	body = StatsBody.new()
	body.setup(app, s)
	stack.add_child(body)


func on_shown() -> void:
	refresh()


func refresh() -> void:
	if body != null:
		body.refresh()
