extends UiScreen
## The own puzzle entry screen (GDD 27.2, 32.3). STEP A STUB: an empty screen
## with its title and a working Back, so App can open it. Step B builds the
## board, the pad, the messages and Start (ARCHITECTURE 18.7).
## Owner: ui-systems-dev.

const TITLE: String = "Your own puzzle"


func build() -> void:
	var stack: VBoxContainer = UiKit.vbox(skin().space_s)
	column.add_child(stack)
	stack.add_child(UiKit.title_row(TITLE, skin().space_s, _on_back_pressed))


func handle_back() -> bool:
	return false
