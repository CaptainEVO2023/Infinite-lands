class_name Logo
extends Control
## THE INFINITE LANDS LOGO — drawn entirely with code.
##
## A round "window" onto the world: a rising sun, layered hills, and a
## winding path that loops into an infinity sign (∞) on its way to the
## horizon. Then the title in bold letters, and the subtitle beneath.

var animate := true
var _t := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(820, 380)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if animate:
		_t += delta
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var cx := w * 0.5
	var emblem_c := Vector2(cx, 108)
	var er := 96.0
	_draw_emblem(emblem_c, er)

	# Title
	var font := UITheme.title_font()
	var title := "INFINITE LANDS"
	var fs := 84
	var tw := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pos := Vector2(cx - tw * 0.5, 292)
	draw_string_outline(font, pos + Vector2(0, 6), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 18, Color(0, 0, 0, 0.35))
	draw_string_outline(font, pos, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 16, UITheme.TEAL_DARK)
	draw_string(font, pos, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UITheme.GOLD)
	# A sweep of light moving across the letters.
	var shine := fposmod(_t * 0.35, 1.6) - 0.3
	var sx := pos.x + tw * shine
	draw_string(font, pos + Vector2(0, -3), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.95, 0.75, 0.35))
	if shine > 0.0 and shine < 1.0:
		draw_rect(Rect2(sx - 4, pos.y - fs * 0.8, 8, fs * 0.9), Color(1, 1, 1, 0.06))

	# Subtitle with little diamonds between words.
	var sub := "EXPLORE  ◆  DISCOVER  ◆  SURVIVE"
	var sfs := 24
	var sw := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sfs).x
	var spos := Vector2(cx - sw * 0.5, 340)
	draw_string_outline(font, spos, sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sfs, 8, UITheme.TEAL_DARK)
	draw_string(font, spos, sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sfs, UITheme.CREAM)
	draw_line(Vector2(spos.x - 70, spos.y - 8), Vector2(spos.x - 16, spos.y - 8), UITheme.GOLD, 3.0)
	draw_line(Vector2(spos.x + sw + 16, spos.y - 8), Vector2(spos.x + sw + 70, spos.y - 8), UITheme.GOLD, 3.0)


func _draw_emblem(c: Vector2, r: float) -> void:
	# Outer ring
	draw_circle(c + Vector2(0, 6), r + 10, Color(0, 0, 0, 0.3))
	draw_circle(c, r + 10, UITheme.TEAL_DARK)
	draw_circle(c, r + 6, UITheme.GOLD)
	# Sky
	draw_circle(c, r, Color("#ffb066"))
	draw_circle(c + Vector2(0, r * 0.1), r * 0.75, Color("#ffc47a"))
	draw_circle(c + Vector2(0, r * 0.2), r * 0.5, Color("#ffd690"))
	# Sun rising and setting slowly
	var sun_y := c.y + 8 - sin(_t * 0.6) * 6.0
	draw_circle(Vector2(c.x, sun_y), r * 0.34, Color("#fff2c4"))
	draw_circle(Vector2(c.x, sun_y), r * 0.28, Color("#ffe08a"))
	for i in 12:
		var a := TAU * i / 12.0 + _t * 0.15
		var p1 := Vector2(c.x, sun_y) + Vector2(cos(a), sin(a)) * r * 0.4
		var p2 := Vector2(c.x, sun_y) + Vector2(cos(a), sin(a)) * r * 0.5
		draw_line(p1, p2, Color("#fff2c4"), 3.0)
	# Hills (three layers), clipped to the circle by hand.
	_hill(c, r, 0.18, Color("#3f8f6a"), 1.0, 0.0)
	_hill(c, r, 0.38, Color("#2f7a5a"), 1.6, 1.7)
	_hill(c, r, 0.58, Color("#1f5a48"), 2.3, 3.1)
	# The infinity path: a figure-eight winding toward the horizon.
	var pts := PackedVector2Array()
	for i in 65:
		var a := TAU * i / 64.0
		var d := 1.0 + sin(a) * sin(a)
		var x := cos(a) / d
		var y := sin(a) * cos(a) / d
		pts.append(c + Vector2(x * r * 0.62, y * r * 0.5 + r * 0.52))
	draw_polyline(pts, Color("#5a3c22"), 9.0, true)
	draw_polyline(pts, Color("#f3d9a4"), 5.0, true)
	# Ring outline on top
	draw_arc(c, r + 1, 0, TAU, 64, UITheme.TEAL_DARK, 4.0, true)


func _hill(c: Vector2, r: float, level: float, col: Color, freq: float, phase: float) -> void:
	var pts := PackedVector2Array()
	var steps := 40
	var edge := r - 3.0
	for i in steps + 1:
		var x := -edge + 2.0 * edge * i / steps
		var limit := sqrt(max(0.0, r * r - x * x))
		var y := r * level - 12.0 * sin(x / r * PI * freq + phase) - 8.0
		y = clamp(y, -limit + 1.0, limit - 2.0)
		pts.append(c + Vector2(x, y))
	for i in range(steps, -1, -1):
		var x := -edge + 2.0 * edge * i / steps
		pts.append(c + Vector2(x, sqrt(max(0.0, r * r - x * x))))
	draw_colored_polygon(pts, col)
