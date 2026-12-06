extends Control
## WORLD CREATION — name your world, pick a seed and how tough it is.

var _name: LineEdit
var _seed: LineEdit
var _difficulty: OptionButton
var _day: OptionButton
var _kit: CheckButton
var _diff_keys := ["peaceful", "explorer", "survivor"]
var _day_keys := ["short", "normal", "long"]
var _diff_info: Label

const DIFF_TEXT := {
	"peaceful": "No Gloomlings and no hunger. Perfect for building and exploring.",
	"explorer": "The intended adventure. Gloomlings come out at night; keep your belly full.",
	"survivor": "More Gloomlings, hungrier days and harder hits. For brave Wayfinders.",
}

const NAME_IDEAS := ["Sunny Shores", "Pebble Peaks", "Mossy Hollow", "Lantern Vale", "Amber Reach", "Whistlewood", "Starfall Plains", "Brightwater"]


func _ready() -> void:
	theme = UITheme.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(MenuBackground.new())

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(640, 0)
	center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)
	vb.add_child(UITheme.heading("CREATE A NEW WORLD", 34))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 12)
	vb.add_child(grid)

	grid.add_child(UITheme.label("World name"))
	_name = LineEdit.new()
	_name.text = NAME_IDEAS.pick_random()
	_name.max_length = 32
	_name.custom_minimum_size.x = 380
	grid.add_child(_name)

	grid.add_child(UITheme.label("Seed"))
	var seed_row := HBoxContainer.new()
	_seed = LineEdit.new()
	_seed.placeholder_text = "Leave empty for a surprise"
	_seed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seed_row.add_child(_seed)
	seed_row.add_child(UITheme.button("Roll", func(): _seed.text = str(randi() % 1000000), 80))
	grid.add_child(seed_row)

	grid.add_child(UITheme.label("Difficulty"))
	_difficulty = OptionButton.new()
	for k in _diff_keys:
		_difficulty.add_item(GameState.DIFFICULTIES[k]["name"])
	_difficulty.selected = 1
	_difficulty.item_selected.connect(func(_i): _update_info())
	grid.add_child(_difficulty)

	grid.add_child(UITheme.label("Day length"))
	_day = OptionButton.new()
	for k in _day_keys:
		_day.add_item(GameState.DAY_LENGTHS[k]["name"])
	_day.selected = 1
	grid.add_child(_day)

	grid.add_child(UITheme.label("Starting kit"))
	_kit = CheckButton.new()
	_kit.text = "A few logs and stones to start"
	grid.add_child(_kit)

	_diff_info = UITheme.label("", 16, Color(UITheme.CREAM, 0.75))
	_diff_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_diff_info.custom_minimum_size.x = 580
	vb.add_child(_diff_info)
	vb.add_child(UITheme.label("Tip: the same seed always makes the same world. Share yours with a friend!", 15, Color(UITheme.GOLD, 0.85)))

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	vb.add_child(buttons)
	buttons.add_child(UITheme.button("Back", func(): get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn"), 200))
	var go := UITheme.button("Create World", _create, 260)
	buttons.add_child(go)
	go.grab_focus()
	_update_info()


func _update_info() -> void:
	_diff_info.text = DIFF_TEXT[_diff_keys[_difficulty.selected]]


func _create() -> void:
	var world_name := _name.text.strip_edges()
	if world_name == "":
		world_name = "My World"
	# Don't overwrite an existing world with the same name.
	var base := world_name
	var n := 2
	while FileAccess.file_exists(SaveSystem.folder_for(world_name) + "world.json"):
		world_name = "%s %d" % [base, n]
		n += 1
	GameState.new_world(world_name, GameState.seed_from_text(_seed.text),
		_diff_keys[_difficulty.selected], _day_keys[_day.selected], _kit.button_pressed)
	get_tree().change_scene_to_file("res://scenes/world/game.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn")
