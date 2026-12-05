class_name HUD
extends CanvasLayer
## HUD — everything drawn on top of the game: hearts, hunger, hotbar,
## clock, the current journal goal and little pop-up messages ("toasts").

var player: Player
var day_night: DayNight
var journal: Journal
var world: World

var hotbar: SlotGrid
var _clock_label: Label
var _goal_label: Label
var _hint_label: Label
var _biome_label: Label
var _shelter_label: Label
var _fps_label: Label
var _toasts: VBoxContainer
var _item_label: Label


func build() -> void:
	layer = 5
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UITheme.get_theme()
	add_child(root)

	# Top-left: hearts and hunger
	var bars := StatusBars.new()
	bars.player = player
	bars.position = Vector2(16, 14)
	root.add_child(bars)
	_biome_label = UITheme.label("", 16, Color(1, 1, 1, 0.8))
	_biome_label.position = Vector2(18, 82)
	_biome_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_biome_label.add_theme_constant_override("outline_size", 5)
	root.add_child(_biome_label)
	_shelter_label = UITheme.label("", 16, Color("#9df0b0"))
	_shelter_label.position = Vector2(18, 104)
	_shelter_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_shelter_label.add_theme_constant_override("outline_size", 5)
	root.add_child(_shelter_label)

	# Top-right: clock + journal goal
	var right := PanelContainer.new()
	right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	right.offset_left = -360
	right.offset_right = -14
	right.offset_top = 14
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(right)
	var vb := VBoxContainer.new()
	right.add_child(vb)
	var hb := HBoxContainer.new()
	vb.add_child(hb)
	var dial := SkyDial.new()
	dial.day_night = day_night
	hb.add_child(dial)
	_clock_label = UITheme.label("", 20, UITheme.GOLD)
	_clock_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(_clock_label)
	vb.add_child(HSeparator.new())
	vb.add_child(UITheme.label("WAYFINDER'S JOURNAL  (J)", 13, Color(UITheme.CREAM, 0.6)))
	_goal_label = UITheme.label("", 19)
	_goal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_goal_label.custom_minimum_size.x = 310
	vb.add_child(_goal_label)
	_hint_label = UITheme.label("", 15, Color(UITheme.CREAM, 0.7))
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_label.custom_minimum_size.x = 310
	vb.add_child(_hint_label)

	# Bottom: hotbar, selected item name and toasts
	var bottom := VBoxContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom.offset_bottom = -14
	bottom.alignment = BoxContainer.ALIGNMENT_END
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom)
	_toasts = VBoxContainer.new()
	_toasts.alignment = BoxContainer.ALIGNMENT_END
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(_toasts)
	_item_label = UITheme.label("", 18, UITheme.CREAM)
	_item_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_item_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_item_label.add_theme_constant_override("outline_size", 5)
	bottom.add_child(_item_label)
	hotbar = SlotGrid.new()
	hotbar.inventory = player.inventory
	hotbar.show_numbers = true
	hotbar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bottom.add_child(hotbar)

	_fps_label = UITheme.label("", 14)
	_fps_label.position = Vector2(18, 128)
	root.add_child(_fps_label)

	Events.toast.connect(show_toast)
	Events.shelter_changed.connect(func(v): _shelter_label.text = "Sheltered - safe from the Gloom" if v else "")


func _process(_d: float) -> void:
	if player == null:
		return
	hotbar.selected = player.selected
	hotbar.queue_redraw()
	_clock_label.text = "Day %d  -  %s" % [day_night.day, day_night.phase_name()]
	_goal_label.text = journal.progress_text()
	_hint_label.text = journal.current_step().get("hint", "")
	_biome_label.text = world.biome_name_at(World.cell_of(player.position))
	var id := player.selected_item_id()
	_item_label.text = Registry.item_name(id) if id != "" else ""
	_fps_label.visible = Settings.show_fps
	if Settings.show_fps:
		_fps_label.text = "FPS %d" % Engine.get_frames_per_second()


func show_toast(text: String) -> void:
	# Don't stack the same message twice in a row.
	if _toasts.get_child_count() > 0 and _toasts.get_child(_toasts.get_child_count() - 1).text == text:
		return
	var l := UITheme.label(text, 18, Color.WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	_toasts.add_child(l)
	while _toasts.get_child_count() > 4:
		_toasts.get_child(0).free()
	var tw := l.create_tween()
	tw.tween_interval(2.5)
	tw.tween_property(l, "modulate:a", 0.0, 0.8)
	tw.tween_callback(l.queue_free)
