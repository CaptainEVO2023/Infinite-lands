extends Control
## TITLE SCREEN — the first thing you see. Press any key to begin.

var _press: Label
var _t := 0.0
var _leaving := false


func _ready() -> void:
	theme = UITheme.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(MenuBackground.new())

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(vb)
	var logo := Logo.new()
	vb.add_child(logo)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 50
	vb.add_child(spacer)
	_press = UITheme.label("Press any key", 26, UITheme.CREAM)
	_press.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_press.add_theme_color_override("font_outline_color", UITheme.TEAL_DARK)
	_press.add_theme_constant_override("outline_size", 8)
	vb.add_child(_press)

	var ver := UITheme.label("v%s  -  a father & son adventure" % ProjectSettings.get_setting("application/config/version", "0.1"), 14, Color(1, 1, 1, 0.6))
	ver.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	ver.position += Vector2(16, -30)
	add_child(ver)

	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 1.2)


func _process(delta: float) -> void:
	_t += delta
	_press.modulate.a = 0.45 + 0.55 * (0.5 + 0.5 * sin(_t * 3.0))


func _input(event: InputEvent) -> void:
	if _leaving:
		return
	if (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) and event.is_pressed():
		_leaving = true
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.35)
		tw.tween_callback(func(): get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn"))
