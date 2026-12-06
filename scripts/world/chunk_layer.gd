class_name ChunkLayer
extends Node2D
## Draws one 16x16 "chunk" of tiles — either the ground or the objects.
## Splitting the world into chunks means we only draw what's near you.

var world: World
var chunk: Vector2i
var is_ground := true
var animated := false   # true if it contains a campfire or torch


func _draw() -> void:
	var size := World.CHUNK
	var t := world.anim_time
	animated = false
	for y in size:
		for x in size:
			var cell := chunk * size + Vector2i(x, y)
			var r := Rect2(Vector2(x, y) * World.TILE, Vector2(World.TILE, World.TILE))
			var v := world.gen.cell_random(cell, 3)
			if is_ground:
				var g := Registry.block_by_num(world.get_ground(cell))
				if not g.is_empty():
					Painter.draw_ground(self, g, r, v, 0.0)
			else:
				var num := world.get_object(cell)
				if num == 0:
					continue
				var b := Registry.block_by_num(num)
				if b.has("light"):
					animated = true
				Painter.draw_object(self, b, r, v, t, world.damage_at(cell))
