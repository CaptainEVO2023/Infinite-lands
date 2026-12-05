extends Control
## MAIN MENU — New Game, Continue, Settings, Quit.

var _buttons: VBoxContainer


func _ready() -> void:
	theme = UITheme.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(MenuBackground.new())

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	center.add_child(vb)
	var logo := Logo.new()
	logo.custom_minimum_size = Vector2(820, 360)
	vb.add_child(logo)

	_buttons = VBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 12)
	_buttons.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(_buttons)

	var latest := SaveSystem.list_worlds()
	var cont := UITheme.button("Continue", _on_continue, 340)
	if latest.is_empty():
		cont.disabled = true
		cont.tooltip_text = "No saved worlds yet"
	else:
		cont.text = "Continue: %s (Day %d)" % [latest[0]["name"], int(latest[0]["day"])]
	_buttons.add_child(cont)
	_buttons.add_child(UITheme.button("New Game", _on_new, 340))
	_buttons.add_child(UITheme.button("Settings", _on_settings, 340))
	_buttons.add_child(UITheme.button("Quit", func(): get_tree().quit(), 340))
	(_buttons.get_child(0) if not cont.disabled else _buttons.get_child(1)).grab_focus()


func _on_continue() -> void:
	var save := SaveSystem.latest_world()
	if save.is_empty():
		return
	GameState.load_world(save)
	get_tree().change_scene_to_file("res://scenes/world/game.tscn")


func _on_new() -> void:
	get_tree().change_scene_to_file("res://scenes/menus/world_create.tscn")


func _on_settings() -> void:
	_buttons.visible = false
	var panel := SettingsPanel.new()
	panel.closed.connect(func(): _buttons.visible = true)
	add_child(panel)
