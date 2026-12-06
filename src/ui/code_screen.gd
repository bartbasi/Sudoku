extends UiScreen
## The Enter a code screen (GDD 28.3, 32.2). STEP A STUB: an empty screen with
## its title and a working Back, so App can open it. Step B builds the field,
## Start and the messages (ARCHITECTURE 18.7).
## Owner: ui-systems-dev.

const TITLE: String = "Enter a code"


func build() -> void:
	var stack: VBoxContainer = UiKit.vbox(skin().space_s)
	column.add_child(stack)
	stack.add_child(UiKit.title_row(TITLE, skin().space_s, _on_back_pressed))


func handle_back() -> bool:
	return false
