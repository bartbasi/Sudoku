extends UiScreen
## The Puzzle over screen (GDD 25.4, 32.3). STEP A STUB: an empty screen with
## its title and a Back that opens the main menu, so App can open it. Step B
## builds the line and the Try again and New puzzle buttons (ARCHITECTURE 18.7).
## Owner: ui-systems-dev.

const TITLE: String = "Puzzle over"


func build() -> void:
	var stack: VBoxContainer = UiKit.vbox(skin().space_s)
	column.add_child(stack)
	stack.add_child(UiKit.title_row(TITLE, skin().space_s, _on_back_pressed))


## Back opens the main menu (GDD 25.5).
func handle_back() -> bool:
	if app != null:
		app.goto(AppService.MAIN_MENU)
	return true
