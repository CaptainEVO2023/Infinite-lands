class_name SkyDial
extends Control
## A little half-circle clock: the sun (or moon) travels across it.

var day_night: DayNight


func _ready() -> void:
	custom_minimum_size = Vector2(90, 48)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_d: float) -> void:
	queue_redraw()


func _draw() -> void:
	if day_night == null:
		return
	var c := Vector2(size.x * 0.5, size.y - 4)
	var r := 38.0
	draw_circle(c, r, day_night.sky_color(day_night.time).darkened(0.35))
	draw_rect(Rect2(c.x - r - 2, c.y, r * 2 + 4, 10), UITheme.TEAL_DARK)
	draw_arc(c, r, PI, TAU, 24, UITheme.GOLD, 2.0)
	var t := day_night.time
	var is_sun := t < 0.75
	var frac := (t / 0.75) if is_sun else ((t - 0.75) / 0.25)
	var a := PI + PI * frac
	var p := c + Vector2(cos(a), sin(a)) * (r - 8)
	if is_sun:
		draw_circle(p, 8, Color("#ffd75e"))
	else:
		draw_circle(p, 7, Color("#e9ecff"))
		draw_circle(p + Vector2(3, -2), 6, day_night.sky_color(t).darkened(0.35))
