class_name JournalPanel
extends PanelContainer
## The J screen: the full list of goals in the current chapter.

var journal: Journal
var _list: VBoxContainer
var _title: Label


func build() -> void:
	theme = UITheme.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(620, 0)
	var vb := VBoxContainer.new()
	add_child(vb)
	vb.add_child(UITheme.heading("WAYFINDER'S JOURNAL", 30))
	_title = UITheme.label("", 20, UITheme.GOLD)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_title)
	vb.add_child(HSeparator.new())
	_list = VBoxContainer.new()
	vb.add_child(_list)
	vb.add_child(HSeparator.new())
	vb.add_child(UITheme.label("Press J to close", 14, Color(UITheme.CREAM, 0.6)))
	Events.journal_updated.connect(refresh)
	visibility_changed.connect(refresh)


func refresh() -> void:
	if not visible or journal == null:
		return
	for c in _list.get_children():
		c.queue_free()
	var ch := journal.chapter()
	if ch.is_empty():
		_title.text = "All chapters complete - the lands are yours to explore!"
		return
	_title.text = ch.get("title", "")
	var steps: Array = ch.get("steps", [])
	for i in steps.size():
		var s: Dictionary = steps[i]
		var done := i < journal.step_index
		var now := i == journal.step_index
		var mark := "[x]" if done else ("  >" if now else "[ ]")
		var l := UITheme.label("%s  %s" % [mark, s.get("title", "")], 20,
			Color("#9df0b0") if done else (UITheme.GOLD if now else Color(UITheme.CREAM, 0.55)))
		_list.add_child(l)
		if now:
			var h := UITheme.label("      " + s.get("hint", ""), 16, Color(UITheme.CREAM, 0.8))
			h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_list.add_child(h)
