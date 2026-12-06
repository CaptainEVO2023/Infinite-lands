class_name Painter
extends RefCounted
## PAINTER — draws every block, item and creature using simple shapes.
##
## There are no image files yet! Each "shape" name in the data files
## (tree, rock, ore...) has a small drawing recipe below. Later you can
## swap these for real sprites without touching the rest of the game.

const OUTLINE := Color(0.08, 0.1, 0.12, 0.55)


# ---------------------------------------------------------------- blocks

## Draws ground tiles. `v` is a per-tile random 0..1 so tiles look varied.
static func draw_ground(ci: CanvasItem, b: Dictionary, r: Rect2, v: float, t: float = 0.0) -> void:
	var col: Color = b["color"]
	var acc: Color = b["accent"]
	ci.draw_rect(r, col.lerp(acc, v * 0.35))
	match b.get("shape", ""):
		"grass":
			for i in 3:
				var p := r.position + Vector2(fposmod(v * 97.0 * (i + 1), r.size.x - 6) + 3, fposmod(v * 53.0 * (i + 2), r.size.y - 8) + 6)
				ci.draw_line(p, p + Vector2(-2, -5), acc, 1.5)
				ci.draw_line(p, p + Vector2(2, -5), acc, 1.5)
		"speckle":
			for i in 4:
				var p := r.position + Vector2(fposmod(v * 131.0 * (i + 1), r.size.x - 4) + 2, fposmod(v * 71.0 * (i + 3), r.size.y - 4) + 2)
				ci.draw_circle(p, 1.4, acc)
		"water":
			var wave := sin(t * 2.0 + v * TAU) * 2.0
			var y := r.position.y + r.size.y * 0.4 + wave
			ci.draw_line(Vector2(r.position.x + 6, y), Vector2(r.position.x + 16, y), acc, 2.0)
			ci.draw_line(Vector2(r.position.x + 14, y + 10), Vector2(r.position.x + 26, y + 10), acc.darkened(0.1), 2.0)
		"planks":
			for i in range(1, 4):
				var y := r.position.y + r.size.y * i / 4.0
				ci.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), acc, 1.5)
			ci.draw_rect(r, acc, false, 1.0)


## Draws objects that sit on top of the ground.
static func draw_object(ci: CanvasItem, b: Dictionary, r: Rect2, v: float, t: float = 0.0, damage: float = 0.0) -> void:
	var col: Color = b["color"]
	var acc: Color = b["accent"]
	var c := r.get_center()
	var s := r.size.x
	match b.get("shape", ""):
		"tree":
			ci.draw_circle(c + Vector2(3, 6), s * 0.5, Color(0, 0, 0, 0.18))        # shadow
			ci.draw_rect(Rect2(c.x - 3, c.y, 6, s * 0.45), Color("#6e4a2a"))        # trunk
			var rad := s * (0.48 + v * 0.08)
			ci.draw_circle(c + Vector2(0, -4), rad + 1.5, OUTLINE)
			ci.draw_circle(c + Vector2(0, -4), rad, acc)
			ci.draw_circle(c + Vector2(-4, -8), rad * 0.72, col)
			ci.draw_circle(c + Vector2(-7, -12), rad * 0.25, col.lightened(0.2))
		"pine":
			ci.draw_circle(c + Vector2(3, 8), s * 0.42, Color(0, 0, 0, 0.18))
			ci.draw_rect(Rect2(c.x - 3, c.y + 6, 6, s * 0.3), Color("#5a3c22"))
			for i in 3:
				var w := s * (0.62 - i * 0.14)
				var top := c.y - s * 0.62 + i * s * 0.18
				var pts := PackedVector2Array([Vector2(c.x, top), Vector2(c.x + w, top + s * 0.5), Vector2(c.x - w, top + s * 0.5)])
				ci.draw_colored_polygon(pts, col.darkened(0.1 * (2 - i)))
				ci.draw_line(Vector2(c.x - w * 0.6, top + s * 0.45), Vector2(c.x + w * 0.6, top + s * 0.45), acc, 2.0)
		"rock", "ore":
			ci.draw_circle(c + Vector2(2, 5), s * 0.42, Color(0, 0, 0, 0.18))
			var pts := PackedVector2Array()
			for i in 8:
				var a := TAU * i / 8.0
				var rr := s * (0.38 + 0.06 * sin(a * 3.0 + v * 9.0))
				pts.append(c + Vector2(cos(a), sin(a) * 0.85) * rr)
			ci.draw_colored_polygon(pts, col)
			pts.append(pts[0])
			ci.draw_polyline(pts, OUTLINE, 1.5)
			ci.draw_circle(c + Vector2(-4, -5), s * 0.12, col.lightened(0.25))
			if b.get("shape") == "ore":
				for i in 4:
					var p := c + Vector2(cos(i * 1.9 + v * 5.0), sin(i * 2.3 + v * 3.0)) * s * 0.2
					ci.draw_circle(p, s * 0.07, acc)
					ci.draw_circle(p + Vector2(-1, -1), s * 0.025, acc.lightened(0.5))
			else:
				ci.draw_line(c + Vector2(2, -2), c + Vector2(7, 4), acc, 1.5)
		"bush":
			ci.draw_circle(c + Vector2(2, 4), s * 0.36, Color(0, 0, 0, 0.15))
			ci.draw_circle(c, s * 0.36, OUTLINE)
			ci.draw_circle(c, s * 0.34, col)
			for i in 5:
				var p := c + Vector2(cos(i * 1.3 + v * 4.0), sin(i * 1.7 + v * 2.0)) * s * 0.2
				ci.draw_circle(p, 3.0, acc)
		"workbench":
			ci.draw_rect(Rect2(r.position + Vector2(3, 8), Vector2(s - 6, s - 12)), acc)
			ci.draw_rect(Rect2(r.position + Vector2(2, 6), Vector2(s - 4, 9)), col)
			ci.draw_rect(Rect2(r.position + Vector2(2, 6), Vector2(s - 4, 9)), OUTLINE, false, 1.5)
			ci.draw_line(c + Vector2(-8, -6), c + Vector2(-2, -12), Color("#b4b8bc"), 3.0)   # little saw
			ci.draw_rect(Rect2(c + Vector2(4, -13), Vector2(6, 6)), Color("#9a9ea2"))        # hammer head
		"campfire":
			ci.draw_circle(c + Vector2(0, 4), s * 0.38, Color(0, 0, 0, 0.2))
			for i in 6:
				var a := TAU * i / 6.0
				ci.draw_circle(c + Vector2(cos(a), sin(a)) * s * 0.3, 4.0, Color("#8e9294"))
			ci.draw_line(c + Vector2(-9, 6), c + Vector2(9, -2), col, 4.0)
			ci.draw_line(c + Vector2(-9, -2), c + Vector2(9, 6), col, 4.0)
			var flick := 0.85 + 0.15 * sin(t * 12.0 + v * 10.0)
			ci.draw_circle(c + Vector2(0, -2), 7.0 * flick, Color("#ff6b2b"))
			ci.draw_circle(c + Vector2(0, -3), 4.5 * flick, acc)
			ci.draw_circle(c + Vector2(0, -4), 2.0 * flick, Color("#fff4c2"))
		"torch":
			ci.draw_line(c + Vector2(0, 10), c + Vector2(0, -4), col, 4.0)
			var flick2 := 0.8 + 0.2 * sin(t * 14.0 + v * 7.0)
			ci.draw_circle(c + Vector2(0, -7), 5.0 * flick2, Color("#ff8a3d"))
			ci.draw_circle(c + Vector2(0, -8), 3.0 * flick2, acc)
		"wall":
			ci.draw_rect(r, col)
			for i in range(1, 4):
				var x := r.position.x + s * i / 4.0
				ci.draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), acc, 2.0)
			ci.draw_rect(Rect2(r.position, Vector2(s, 5)), col.lightened(0.15))
			ci.draw_rect(r, OUTLINE, false, 2.0)
		"brick":
			ci.draw_rect(r, col)
			for row in 4:
				var y := r.position.y + row * s / 4.0
				ci.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), acc, 1.5)
				var off := (s / 4.0) if row % 2 == 0 else 0.0
				for k in 2:
					var x := r.position.x + off + k * s / 2.0
					ci.draw_line(Vector2(x, y), Vector2(x, y + s / 4.0), acc, 1.5)
			ci.draw_rect(r, OUTLINE, false, 2.0)
		"door":
			ci.draw_rect(r.grow(-2), col)
			ci.draw_line(Vector2(c.x, r.position.y + 2), Vector2(c.x, r.end.y - 2), acc, 1.5)
			ci.draw_rect(r.grow(-2), acc, false, 2.0)
			ci.draw_circle(c + Vector2(7, 2), 2.0, Color("#f2c53d"))
		_:
			ci.draw_rect(r.grow(-4), col)
	# Cracks appear as you hit something.
	if damage > 0.05:
		var cr := Color(0, 0, 0, 0.55)
		ci.draw_line(c + Vector2(-2, -10), c + Vector2(2, 0), cr, 1.5)
		if damage > 0.4:
			ci.draw_line(c + Vector2(2, 0), c + Vector2(-5, 8), cr, 1.5)
			ci.draw_line(c + Vector2(2, 0), c + Vector2(9, 3), cr, 1.5)
		if damage > 0.7:
			ci.draw_line(c + Vector2(-2, -10), c + Vector2(-10, -6), cr, 1.5)
			ci.draw_line(c + Vector2(9, 3), c + Vector2(10, 11), cr, 1.5)


# ---------------------------------------------------------------- items

static func draw_item(ci: CanvasItem, item_id: String, r: Rect2) -> void:
	var it := Registry.item(item_id)
	if it.is_empty():
		return
	if it.has("places"):
		var b := Registry.block(it["places"])
		if b.get("layer") == "ground":
			draw_ground(ci, b, r.grow(-4), 0.3)
			ci.draw_rect(r.grow(-4), OUTLINE, false, 1.5)
		else:
			draw_object(ci, b, r.grow(-2), 0.3, 0.0)
		return
	var col: Color = it["color"]
	var acc: Color = it["accent"]
	var c := r.get_center()
	var s := r.size.x
	match it.get("icon", ""):
		"log":
			ci.draw_rect(Rect2(c - Vector2(s * 0.32, s * 0.16), Vector2(s * 0.64, s * 0.32)), col)
			ci.draw_circle(c + Vector2(s * 0.32, 0), s * 0.16, acc.lightened(0.35))
			ci.draw_arc(c + Vector2(s * 0.32, 0), s * 0.08, 0, TAU, 12, acc, 1.5)
		"pebble":
			ci.draw_circle(c, s * 0.28, OUTLINE)
			ci.draw_circle(c, s * 0.26, col)
			ci.draw_circle(c + Vector2(-s * 0.08, -s * 0.08), s * 0.08, col.lightened(0.3))
		"lump":
			var pts := PackedVector2Array()
			for i in 7:
				var a := TAU * i / 7.0
				pts.append(c + Vector2(cos(a), sin(a)) * s * (0.24 + 0.05 * sin(a * 3.0)))
			ci.draw_colored_polygon(pts, col)
			ci.draw_circle(c + Vector2(-s * 0.07, -s * 0.07), s * 0.06, acc.lightened(0.3))
		"gem":
			var pts2 := PackedVector2Array([c + Vector2(0, -s * 0.3), c + Vector2(s * 0.22, -s * 0.05), c + Vector2(0, s * 0.3), c + Vector2(-s * 0.22, -s * 0.05)])
			ci.draw_colored_polygon(pts2, col)
			ci.draw_line(c + Vector2(-s * 0.1, -s * 0.1), c + Vector2(0, -s * 0.2), acc, 2.0)
		"berry":
			for p in [Vector2(-0.12, 0.05), Vector2(0.12, 0.05), Vector2(0, -0.1)]:
				ci.draw_circle(c + p * s, s * 0.13, col)
			ci.draw_line(c + Vector2(0, -s * 0.22), c + Vector2(s * 0.12, -s * 0.32), acc, 2.0)
		"meat":
			ci.draw_circle(c + Vector2(-s * 0.05, 0), s * 0.24, col)
			ci.draw_line(c + Vector2(s * 0.12, s * 0.1), c + Vector2(s * 0.32, s * 0.28), acc, 4.0)
		"axe", "pickaxe", "sword":
			var handle := Color("#a8743f")
			if it["icon"] == "sword":
				ci.draw_line(c + Vector2(-s * 0.28, s * 0.28), c + Vector2(-s * 0.12, s * 0.12), handle, 4.0)
				ci.draw_line(c + Vector2(-s * 0.2, s * 0.06), c + Vector2(-s * 0.06, s * 0.2), acc.darkened(0.2), 3.0)
				ci.draw_line(c + Vector2(-s * 0.12, s * 0.12), c + Vector2(s * 0.3, -s * 0.3), col, 5.0)
			else:
				ci.draw_line(c + Vector2(-s * 0.28, s * 0.3), c + Vector2(s * 0.18, -s * 0.18), handle, 4.0)
				if it["icon"] == "axe":
					ci.draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.05, -s * 0.3), c + Vector2(s * 0.32, -s * 0.12),
						c + Vector2(s * 0.2, s * 0.02), c + Vector2(s * 0.05, -s * 0.12)]), col)
				else:
					ci.draw_polyline(PackedVector2Array([c + Vector2(-s * 0.12, -s * 0.3), c + Vector2(s * 0.12, -s * 0.24),
						c + Vector2(s * 0.3, -s * 0.06), c + Vector2(s * 0.34, s * 0.14)]), col, 4.0)
		_:
			ci.draw_rect(r.grow(-6), col)


# ---------------------------------------------------------------- creatures

static func draw_creature(ci: CanvasItem, c_data: Dictionary, facing: Vector2, t: float, hurt: float) -> void:
	var col: Color = c_data["color"]
	var acc: Color = c_data["accent"]
	var rad: float = c_data.get("radius", 10)
	if hurt > 0.0:
		col = col.lerp(Color.WHITE, hurt)
	match c_data.get("shape", ""):
		"puffhare":
			var hop: float = abs(sin(t * 10.0)) * 3.0
			ci.draw_circle(Vector2(1, rad * 0.8), rad * 0.9, Color(0, 0, 0, 0.18))
			var p := Vector2(0, -hop)
			ci.draw_circle(p, rad + 1, OUTLINE)
			ci.draw_circle(p, rad, col)
			var side := 1.0 if facing.x >= 0 else -1.0
			ci.draw_circle(p + Vector2(-side * rad * 0.9, -rad * 0.2), rad * 0.35, col.darkened(0.05))   # tail fluff
			ci.draw_line(p + Vector2(side * 2, -rad * 0.7), p + Vector2(side * 4, -rad * 1.8), acc, 3.0)   # ear
			ci.draw_line(p + Vector2(side * 5, -rad * 0.6), p + Vector2(side * 8, -rad * 1.6), acc, 3.0)   # ear
			ci.draw_circle(p + Vector2(side * rad * 0.45, -rad * 0.15), 1.8, Color("#222"))
		"gloomling":
			var wob := sin(t * 5.0) * 1.5
			var pts := PackedVector2Array()
			for i in 12:
				var a := TAU * i / 12.0
				var rr := rad * (1.0 + 0.15 * sin(a * 3.0 + t * 6.0))
				pts.append(Vector2(cos(a) * rr, sin(a) * rr * 0.9 + wob))
			ci.draw_colored_polygon(pts, Color(col, 0.92))
		_:
			ci.draw_circle(Vector2.ZERO, rad, col)
