class_name StatusBars
extends Control
## Hearts (health) and drumsticks (hunger) in the top-left corner.

var player: Player


func _ready() -> void:
	custom_minimum_size = Vector2(300, 64)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_d: float) -> void:
	queue_redraw()


func _draw() -> void:
	if player == null:
		return
	for i in 10:
		var c := Vector2(14 + i * 28, 14)
		_heart(c, 1.0, Color(0, 0, 0, 0.45))
		var fill: float = clamp(player.health - i * 2, 0, 2) / 2.0
		if fill > 0.0:
			_heart(c, fill, Color("#e8394a"))
	for i in 10:
		var c2 := Vector2(14 + i * 28, 46)
		draw_circle(c2, 9.0, Color(0, 0, 0, 0.45))
		var hf: float = clamp(player.hunger - i * 2.0, 0.0, 2.0) / 2.0
		if hf > 0.0:
			draw_circle(c2, 8.0 * (0.5 + hf * 0.5), Color("#d08a3c"))
			draw_circle(c2 + Vector2(-2, -2), 3.0 * hf, Color("#f1c27d"))


func _heart(c: Vector2, fill: float, col: Color) -> void:
	var s := 10.0
	var pts := PackedVector2Array()
	for i in 24:
		var t := TAU * i / 24.0
		var x := 16.0 * pow(sin(t), 3)
		var y := -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))
		pts.append(c + Vector2(x, y) * s / 17.0)
	if fill >= 1.0:
		draw_colored_polygon(pts, col)
	else:
		# Half heart: only the left side
		var half := PackedVector2Array()
		for p in pts:
			half.append(Vector2(min(p.x, c.x), p.y))
		draw_colored_polygon(half, col)
