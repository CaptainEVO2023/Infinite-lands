class_name MenuBackground
extends Control
## A slowly drifting landscape behind the menus: sky, sun, clouds, and
## layers of hills that move at different speeds ("parallax") so it feels
## like the land goes on forever.

var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	# Sky gradient (top deep teal -> warm horizon)
	var top := Color("#123c4a")
	var mid := Color("#3f7f8c")
	var horizon := Color("#ffb36b")
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h * 0.45), Vector2(0, h * 0.45)]),
		PackedColorArray([top, top, mid, mid]))
	draw_polygon(PackedVector2Array([Vector2(0, h * 0.45), Vector2(w, h * 0.45), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([mid, mid, horizon, horizon]))
	# Stars, fading toward the horizon
	for i in 60:
		var sx := fposmod(i * 197.31, w)
		var sy := fposmod(i * 83.17, h * 0.4)
		var tw := 0.5 + 0.5 * sin(_t * 2.0 + i)
		draw_circle(Vector2(sx, sy), 1.2 + (i % 3) * 0.4, Color(1, 1, 1, 0.25 * tw * (1.0 - sy / (h * 0.4))))
	# Sun
	var sun := Vector2(w * 0.72, h * 0.62)
	draw_circle(sun, 120, Color(1, 0.85, 0.55, 0.15))
	draw_circle(sun, 80, Color(1, 0.88, 0.6, 0.35))
	draw_circle(sun, 56, Color("#ffe8a8"))
	# Clouds
	for i in 5:
		var cx := fposmod(i * 340.0 + _t * (8 + i * 2), w + 400) - 200
		var cy := h * (0.14 + 0.07 * i)
		var cc := Color(1, 0.95, 0.9, 0.18)
		draw_circle(Vector2(cx, cy), 28, cc)
		draw_circle(Vector2(cx + 30, cy - 10), 34, cc)
		draw_circle(Vector2(cx + 64, cy), 26, cc)
	# Hills — far to near
	_layer(w, h, 0.62, Color("#4e8c7a"), 6.0, 0.0011, 40.0, false)
	_layer(w, h, 0.70, Color("#3a7a62"), 14.0, 0.0017, 50.0, true)
	_layer(w, h, 0.80, Color("#2a6350"), 26.0, 0.0024, 46.0, true)
	_layer(w, h, 0.90, Color("#17423a"), 44.0, 0.0032, 36.0, true)
	# Soft vignette
	draw_rect(Rect2(0, h - 60, w, 60), Color(0, 0, 0, 0.15))


func _layer(w: float, h: float, base: float, col: Color, speed: float, freq: float, amp: float, trees: bool) -> void:
	var pts := PackedVector2Array()
	var off := _t * speed
	var step := 16.0
	var x := 0.0
	while x <= w + step:
		var wx := x + off
		var y := h * base - amp * (sin(wx * freq) + 0.5 * sin(wx * freq * 2.7 + 1.3))
		pts.append(Vector2(x, y))
		x += step
	pts.append(Vector2(w + step, h))
	pts.append(Vector2(0, h))
	draw_colored_polygon(pts, col)
	if not trees:
		return
	# Little round trees on the ridge
	var spacing := 90.0 + base * 60.0
	var first := -fposmod(off, spacing)
	var i := 0
	var tx := first
	while tx < w + spacing:
		var wx2 := tx + off
		var seedv := fposmod(floor(wx2 / spacing) * 12.9898, 7.0)
		if seedv > 2.5:
			var ty := h * base - amp * (sin(wx2 * freq) + 0.5 * sin(wx2 * freq * 2.7 + 1.3))
			var s := 8.0 + base * 14.0
			draw_rect(Rect2(tx - 2, ty - s * 0.5, 4, s * 0.6), col.darkened(0.3))
			draw_circle(Vector2(tx, ty - s), s * 0.75, col.darkened(0.15))
		tx += spacing
		i += 1
