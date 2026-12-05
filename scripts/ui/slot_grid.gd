class_name SlotGrid
extends Control
## Draws a row/grid of inventory slots with item pictures and counts.
## Used for the hotbar (9 slots) and the full inventory (27 slots).

signal slot_clicked(index: int)

const SLOT := 52.0
const GAP := 6.0

var inventory: Inventory
var first := 0
var count := 9
var columns := 9
var selected := -1       # highlighted slot (hotbar selection)
var picked := -1         # slot picked up for moving
var clickable := false
var show_numbers := false


func _ready() -> void:
	var rows := ceili(float(count) / columns)
	custom_minimum_size = Vector2(columns * (SLOT + GAP) - GAP, rows * (SLOT + GAP) - GAP)
	mouse_filter = Control.MOUSE_FILTER_STOP if clickable else Control.MOUSE_FILTER_IGNORE
	if inventory:
		inventory.changed.connect(queue_redraw)


func slot_rect(i: int) -> Rect2:
	var col := i % columns
	var row := i / columns
	return Rect2(Vector2(col, row) * (SLOT + GAP), Vector2(SLOT, SLOT))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in count:
			if slot_rect(i).has_point(event.position):
				slot_clicked.emit(first + i)
				accept_event()
				return


func _draw() -> void:
	var font := get_theme_default_font()
	for i in count:
		var r := slot_rect(i)
		var idx := first + i
		var is_sel := idx == selected
		draw_rect(r, Color(UITheme.TEAL_DARK, 0.85))
		draw_rect(r, UITheme.GOLD if is_sel else Color(UITheme.TEAL_LIGHT, 0.9), false, 3.0 if is_sel else 2.0)
		if idx == picked:
			draw_rect(r.grow(-2), Color(UITheme.GOLD, 0.25))
		if inventory == null:
			continue
		var s = inventory.get_slot(idx)
		if s == null:
			continue
		Painter.draw_item(self, s["id"], r.grow(-6))
		if s["count"] > 1:
			var txt := str(s["count"])
			var p := r.end - Vector2(4 + font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x, 5)
			draw_string_outline(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Color.BLACK)
			draw_string(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	# Number keys on the hotbar
	if show_numbers:
		for i in count:
			var r2 := slot_rect(i)
			draw_string(font, r2.position + Vector2(4, 14), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.5))
