extends Node
## Autoload "Audio". Plays the click, the group chime and the win fanfare,
## each on its own player so they never cut one another off. Depends on nothing else in src/.
##
## The click is built once when the service is created. play_click only
## restarts a voice on one player, so fast taps never allocate. At most
## MAX_VOICES clicks sound at once; a new tap takes over the oldest voice,
## so rapid taps never stack into a loud burst.

const MAX_VOICES: int = 2

## App sets this from Settings.sound. On by default.
var enabled: bool = true

var _player: AudioStreamPlayer = null
## Clicks asked for while sound was on. Lets headless tests see that the
## toggle gates play_click, since the test runner has no live scene tree.
var _click_requests: int = 0
var _group_player: AudioStreamPlayer = null
var _win_player: AudioStreamPlayer = null
## Same idea as _click_requests, for the group chime and the win fanfare.
var _group_requests: int = 0
var _win_requests: int = 0


func _init() -> void:
	_player = AudioStreamPlayer.new()
	_player.name = "ClickPlayer"
	_player.stream = ClickSynth.build()
	_player.max_polyphony = MAX_VOICES
	add_child(_player)

	_group_player = AudioStreamPlayer.new()
	_group_player.name = "GroupPlayer"
	_group_player.stream = ChimeSynth.build_group()
	add_child(_group_player)

	_win_player = AudioStreamPlayer.new()
	_win_player.name = "WinPlayer"
	_win_player.stream = ChimeSynth.build_win()
	add_child(_win_player)


## The chime for a completed row, column or box. A chime still sounding is
## restarted, so repeats never stack. Does nothing when sound is off or the
## service is not in the scene tree.
func play_group() -> void:
	if not enabled:
		return
	_group_requests += 1
	if not is_inside_tree():
		return
	_group_player.play()


## The fanfare for a solved puzzle. Never restarted while it is playing.
## Does nothing when sound is off or the service is not in the scene tree.
func play_win() -> void:
	if not enabled:
		return
	_win_requests += 1
	if not is_inside_tree():
		return
	if _win_player.playing:
		return
	_win_player.play()


## Does nothing when sound is off or the service is not in the scene tree.
func play_click() -> void:
	if not enabled:
		return
	_click_requests += 1
	# AudioStreamPlayer.play errors outside the tree, so skip it there.
	if not is_inside_tree():
		return
	_player.play()
