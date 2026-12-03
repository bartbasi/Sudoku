extends "res://tests/unit_test.gd"
## The Skins autoload script (docs/ARCHITECTURE.md section 6): the list of
## built-in skins, lookup by id, and apply with its fallback and signal.

const SERVICE_PATH: String = "res://src/skins/skin_service.gd"


func _service() -> Node:
	var script: GDScript = load(SERVICE_PATH) as GDScript
	return script.new() as Node


func test_all_lists_the_built_in_skins_in_display_order() -> void:
	var service: Node = _service()
	var skins: Array[GameSkin] = service.all()
	var ids: Array[StringName] = [&"pop_light", &"pop_dark", &"pop_mint", &"pop_grape", &"pop_ocean"]
	var names: Array[String] = ["Light", "Dark", "Mint", "Grape", "Ocean"]
	var dark: Array[bool] = [false, true, false, false, true]
	assert_eq(skins.size(), 5, "number of skins")
	if skins.size() == 5:
		for i: int in 5:
			assert_eq(skins[i].id, ids[i], "id %d" % i)
			assert_eq(skins[i].display_name, names[i], "name %d" % i)
			assert_eq(skins[i].is_dark, dark[i], "is_dark %d" % i)
	skins.clear()
	assert_eq(service.all().size(), 5, "all() hands out a copy")
	service.free()


func test_current_starts_as_the_default_skin() -> void:
	var service: Node = _service()
	assert_eq(service.DEFAULT_ID, &"pop_light")
	var current: GameSkin = service.current
	assert_true(current != null, "current is set before the autoload enters the tree")
	if current != null:
		assert_eq(current.id, &"pop_light")
	service.free()


func test_get_skin_finds_known_ids_only() -> void:
	var service: Node = _service()
	var dark: GameSkin = service.get_skin(&"pop_dark")
	assert_true(dark != null and dark.id == &"pop_dark", "pop_dark")
	for id: StringName in [&"pop_light", &"pop_mint", &"pop_grape", &"pop_ocean"]:
		var skin: GameSkin = service.get_skin(id)
		assert_true(skin != null and skin.id == id, String(id))
	assert_true(service.get_skin(&"neon") == null, "unknown id")
	assert_true(service.get_skin(&"") == null, "empty id")
	service.free()


func test_apply_switches_and_emits() -> void:
	var service: Node = _service()
	var seen: Array[GameSkin] = []
	service.skin_changed.connect(func(skin: GameSkin) -> void: seen.append(skin))
	service.apply(&"pop_dark")
	var current: GameSkin = service.current
	assert_eq(current.id, &"pop_dark", "current after apply")
	assert_eq(seen.size(), 1, "one signal")
	if seen.size() == 1:
		assert_true(seen[0] == current, "the signal carries the current skin")
	service.apply(&"pop_light")
	current = service.current
	assert_eq(current.id, &"pop_light")
	assert_eq(seen.size(), 2)
	service.free()


func test_apply_falls_back_to_the_default_for_unknown_ids() -> void:
	var service: Node = _service()
	service.apply(&"pop_dark")
	var seen: Array[GameSkin] = []
	service.skin_changed.connect(func(skin: GameSkin) -> void: seen.append(skin))
	service.apply(&"does_not_exist")
	var current: GameSkin = service.current
	assert_eq(current.id, &"pop_light", "unknown id falls back to pop_light")
	assert_eq(seen.size(), 1, "the fallback still emits")
	service.free()


func test_apply_reaches_every_skin() -> void:
	var service: Node = _service()
	for id: StringName in [&"pop_mint", &"pop_grape", &"pop_ocean", &"pop_dark", &"pop_light"]:
		service.apply(id)
		var current: GameSkin = service.current
		assert_eq(current.id, id, "current after apply %s" % id)
	service.free()


func test_order_is_that_of_the_settings_skin_ids() -> void:
	var service: Node = _service()
	var skins: Array[GameSkin] = service.all()
	assert_eq(skins.size(), Settings.SKIN_IDS.size(), "one skin per Settings.SKIN_IDS entry")
	for i: int in mini(skins.size(), Settings.SKIN_IDS.size()):
		assert_eq(skins[i].id, Settings.SKIN_IDS[i], "skin %d" % i)
	service.free()
