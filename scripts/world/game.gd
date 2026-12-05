extends Node2D
## GAME — puts every piece together: the world, the player, the camera,
## day & night, creatures, the journal and all the screens on top.
## Think of it as the stage manager of a play.

const AUTOSAVE_SECONDS := 120.0

var world: World
var player: Player
var day_night: DayNight
var journal: Journal
var spawner: CreatureSpawner
var hud: HUD
var camera := Camera2D.new()
var creatures := Node2D.new()

var _ui_layer := CanvasLayer.new()
var _crafting: CraftingPanel
var _journal_panel: JournalPanel
var _pause: Control
var _sheltered := false
var _shelter_timer := 0.0
var _autosave_timer := 0.0


func _ready() -> void:
	# The Game listens for Esc even while paused; everything else stops.
	process_mode = Node.PROCESS_MODE_ALWAYS
	# --- The world ---
	world = World.new()
	world.name = "World"
	world.setup(GameState.world_seed)
	add_child(world)

	creatures.name = "Creatures"
	creatures.z_index = 2
	creatures.y_sort_enabled = true
	add_child(creatures)

	# --- The player ---
	player = Player.new()
	player.name = "Player"
	player.world = world
	world.player = player
	add_child(player)
	camera.zoom = Vector2(2, 2)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	player.add_child(camera)

	# --- Darkness and time ---
	var tint := CanvasModulate.new()
	add_child(tint)
	day_night = DayNight.new()
	day_night.day_seconds = GameState.day_seconds()
	day_night.modulate_node = tint
	add_child(day_night)

	# --- Creatures and goals ---
	spawner = CreatureSpawner.new()
	spawner.world = world
	spawner.player = player
	spawner.day_night = day_night
	spawner.container = creatures
	add_child(spawner)
	journal = Journal.new()
	journal.player = player
	journal.world = world
	journal.day_night = day_night
	add_child(journal)

	# --- New world or loaded save? ---
	if GameState.loaded_save.is_empty():
		var spawn_cell := world.gen.find_spawn()
		player.position = World.cell_center(spawn_cell)
		player.spawn_point = player.position
		if GameState.starting_kit:
			player.inventory.add("wood", 12)
			player.inventory.add("stone", 6)
			player.inventory.add("berries", 4)
		journal.begin(spawn_cell)
		Events.toast.emit("Welcome to %s! Explore. Discover. Survive." % GameState.world_name)
	else:
		_apply_save(GameState.loaded_save)
	world.update_around(player.position)
	for n in [world, creatures, player, day_night, spawner, journal]:
		n.process_mode = Node.PROCESS_MODE_PAUSABLE

	# --- Screens on top ---
	hud = HUD.new()
	hud.player = player
	hud.day_night = day_night
	hud.journal = journal
	hud.world = world
	add_child(hud)
	hud.build()
	_build_overlays()
	Events.day_started.connect(func(_d): save_game())


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	world.update_around(player.position)
	# Lights only glow when it's getting dark.
	var dark := clampf(day_night.darkness() * 2.0, 0.0, 1.0)
	world.light_strength = dark
	player.light_strength = dark
	# Check for a shelter twice a second (flood fill is a bit of work).
	_shelter_timer += delta
	if _shelter_timer > 0.5:
		_shelter_timer = 0.0
		var s := world.check_shelter(World.cell_of(player.position))
		var now: bool = s["enclosed"] and s["has_door"]
		if now != _sheltered:
			_sheltered = now
			Events.shelter_changed.emit(now)
	_autosave_timer += delta
	if _autosave_timer > AUTOSAVE_SECONDS:
		_autosave_timer = 0.0
		save_game()


# ---------------------------------------------------------------- screens

func _build_overlays() -> void:
	_ui_layer.layer = 10
	_ui_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_ui_layer)

	_crafting = CraftingPanel.new()
	_crafting.player = player
	_crafting.world = world
	_crafting.visible = false
	_ui_layer.add_child(_crafting)
	_crafting.build()

	_journal_panel = JournalPanel.new()
	_journal_panel.journal = journal
	_journal_panel.visible = false
	_ui_layer.add_child(_journal_panel)
	_journal_panel.build()

	_pause = _make_pause_menu()
	_pause.visible = false
	_ui_layer.add_child(_pause)


func _make_pause_menu() -> Control:
	var root := Control.new()
	root.theme = UITheme.get_theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.08, 0.1, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	vb.add_child(UITheme.heading("PAUSED", 36))
	vb.add_child(UITheme.label(GameState.world_name, 18, UITheme.GOLD))
	vb.add_child(UITheme.button("Resume", _toggle_pause))
	vb.add_child(UITheme.button("Save", func(): save_game(); Events.toast.emit("World saved.")))
	vb.add_child(UITheme.button("Settings", _open_settings))
	vb.add_child(UITheme.button("Save & Quit to Menu", _quit_to_menu))
	return root


func _any_panel_open() -> bool:
	return _crafting.visible or _journal_panel.visible or _pause.visible


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if _crafting.visible:
			_crafting.close()
		elif _journal_panel.visible:
			_journal_panel.hide()
		elif _ui_layer.get_children().any(func(c): return c is SettingsPanel):
			return
		else:
			_toggle_pause()
		_update_input()
		get_viewport().set_input_as_handled()
	elif get_tree().paused:
		return
	elif event.is_action_pressed("inventory"):
		_journal_panel.hide()
		if _crafting.visible:
			_crafting.close()
		else:
			_crafting.show()
		_update_input()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("journal"):
		_crafting.close()
		_journal_panel.visible = not _journal_panel.visible
		_update_input()
		get_viewport().set_input_as_handled()


func _update_input() -> void:
	player.input_enabled = not _any_panel_open()


func _toggle_pause() -> void:
	_pause.visible = not _pause.visible
	get_tree().paused = _pause.visible
	_update_input()


func _open_settings() -> void:
	_pause.visible = false
	var s := SettingsPanel.new()
	s.process_mode = Node.PROCESS_MODE_ALWAYS
	s.closed.connect(func(): _pause.visible = true)
	_ui_layer.add_child(s)


func _quit_to_menu() -> void:
	save_game()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and player:
		save_game()


# ---------------------------------------------------------------- saving

func save_game() -> void:
	var data := {
		"meta": {"name": GameState.world_name, "seed": GameState.world_seed,
			"difficulty": GameState.difficulty, "day_length": GameState.day_length},
		"day": day_night.day,
		"time": day_night.time,
		"player": player.to_save(),
		"journal": journal.to_save(),
		"changes": world.serialize_changes(),
	}
	SaveSystem.save_world(data)


func _apply_save(save: Dictionary) -> void:
	world.load_changes(save.get("changes", {}))
	player.from_save(save.get("player", {}))
	day_night.day = int(save.get("day", 1))
	day_night.time = float(save.get("time", 0.08))
	journal.from_save(save.get("journal", {}))
	Events.toast.emit("Welcome back to %s!" % GameState.world_name)
