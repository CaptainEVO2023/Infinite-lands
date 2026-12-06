class_name SettingsPanel
extends PanelContainer
## The Settings screen. Used from the main menu AND the pause menu.

signal closed


func _ready() -> void:
	theme = UITheme.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(560, 0)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	add_child(vb)
	vb.add_child(UITheme.heading("SETTINGS", 34))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 12)
	vb.add_child(grid)

	grid.add_child(UITheme.label("Master volume"))
	var vol := HSlider.new()
	vol.min_value = 0.0
	vol.max_value = 1.0
	vol.step = 0.05
	vol.value = Settings.master_volume
	vol.custom_minimum_size = Vector2(240, 24)
	vol.value_changed.connect(func(v): Settings.master_volume = v; Settings.apply())
	grid.add_child(vol)

	grid.add_child(UITheme.label("Fullscreen"))
	grid.add_child(_check(Settings.fullscreen, func(v): Settings.fullscreen = v; Settings.apply()))
	grid.add_child(UITheme.label("VSync"))
	grid.add_child(_check(Settings.vsync, func(v): Settings.vsync = v; Settings.apply()))
	grid.add_child(UITheme.label("Show FPS"))
	grid.add_child(_check(Settings.show_fps, func(v): Settings.show_fps = v; Settings.apply()))

	grid.add_child(UITheme.label("Interface size"))
	var scale := OptionButton.new()
	var scales := [0.85, 1.0, 1.15, 1.3]
	for s in scales:
		scale.add_item("%d%%" % int(s * 100))
	scale.selected = max(0, scales.find(Settings.ui_scale))
	scale.item_selected.connect(func(i): Settings.ui_scale = scales[i]; Settings.apply())
	grid.add_child(scale)

	vb.add_child(UITheme.label("Controls: WASD move | Left-click gather/attack | Right-click place/eat\n1-9 or wheel: hotbar | E: craft | J: journal | Esc: pause", 15, Color(UITheme.CREAM, 0.7)))
	var back := UITheme.button("Back", _close)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(back)


func _check(value: bool, cb: Callable) -> CheckButton:
	var c := CheckButton.new()
	c.button_pressed = value
	c.toggled.connect(cb)
	return c


func _close() -> void:
	Settings.save_settings()
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
