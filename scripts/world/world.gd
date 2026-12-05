class_name World
extends Node2D
## WORLD — holds every tile of the (endless) land.
##
## The world is a grid. Each square is a "cell" with two layers:
##   ground  (grass, sand, water, floor...)
##   object  (tree, rock, wall, campfire... or 0 for nothing)
## Cells are grouped into chunks of 16x16. Chunks near the player are
## created (generated + drawn) and far-away ones are forgotten. Anything
## the player changed is remembered in `changes` so it can be saved.

const TILE := 32
const CHUNK := 16
const VIEW_RADIUS := 2         # chunks around the player to draw
const KEEP_RADIUS := 4         # chunks to keep in memory

var gen: WorldGenerator
var anim_time := 0.0
var player: Node2D             # set by Game, used for the carried-torch light
var light_strength := 1.0      # Game turns lights down in daylight

var _chunks: Dictionary = {}       # Vector2i -> {"ground": PackedInt32Array, "obj": PackedInt32Array}
var _views: Dictionary = {}        # Vector2i -> [ChunkLayer ground, ChunkLayer obj]
var _changes: Dictionary = {}      # Vector2i cell -> [ground_num, obj_num]
var _damage: Dictionary = {}       # Vector2i cell -> 0..1 how broken it is
var _lights: Dictionary = {}       # Vector2i cell -> PointLight2D

var _ground_root := Node2D.new()
var _object_root := Node2D.new()
var _light_root := Node2D.new()
var _light_texture: Texture2D
var _anim_tick := 0.0


func setup(p_seed: int) -> void:
	gen = WorldGenerator.new(p_seed)
	_ground_root.name = "Ground"
	_object_root.name = "Objects"
	_object_root.y_sort_enabled = true
	_object_root.z_index = 1
	_light_root.name = "Lights"
	add_child(_ground_root)
	add_child(_object_root)
	add_child(_light_root)
	_light_texture = make_light_texture()


static func make_light_texture() -> Texture2D:
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	grad.add_point(0.55, Color(1, 1, 1, 0.55))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	return tex


func _process(delta: float) -> void:
	anim_time += delta
	_anim_tick += delta
	if _anim_tick > 0.1:   # redraw fire flicker ten times a second
		_anim_tick = 0.0
		for cell in _lights:
			_lights[cell].energy = 1.15 * light_strength
		for coord in _views:
			var obj_layer: ChunkLayer = _views[coord][1]
			if obj_layer.animated:
				obj_layer.queue_redraw()


# ---------------------------------------------------------------- coordinates

static func cell_of(pos: Vector2) -> Vector2i:
	return Vector2i(floori(pos.x / TILE), floori(pos.y / TILE))


static func cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell) * TILE + Vector2(TILE, TILE) * 0.5


static func chunk_of(cell: Vector2i) -> Vector2i:
	return Vector2i(floori(float(cell.x) / CHUNK), floori(float(cell.y) / CHUNK))


# ---------------------------------------------------------------- chunk data

func _chunk_data(coord: Vector2i) -> Dictionary:
	if _chunks.has(coord):
		return _chunks[coord]
	var ground := PackedInt32Array()
	var obj := PackedInt32Array()
	ground.resize(CHUNK * CHUNK)
	obj.resize(CHUNK * CHUNK)
	for y in CHUNK:
		for x in CHUNK:
			var cell := coord * CHUNK + Vector2i(x, y)
			var i := y * CHUNK + x
			if _changes.has(cell):
				ground[i] = _changes[cell][0]
				obj[i] = _changes[cell][1]
			else:
				var g := gen.generate_cell(cell)
				ground[i] = g[0]
				obj[i] = g[1]
	var data := {"ground": ground, "obj": obj}
	_chunks[coord] = data
	return data


func _index(cell: Vector2i) -> int:
	var local := cell - chunk_of(cell) * CHUNK
	return local.y * CHUNK + local.x


func get_ground(cell: Vector2i) -> int:
	return _chunk_data(chunk_of(cell))["ground"][_index(cell)]


func get_object(cell: Vector2i) -> int:
	return _chunk_data(chunk_of(cell))["obj"][_index(cell)]


func get_object_block(cell: Vector2i) -> Dictionary:
	return Registry.block_by_num(get_object(cell))


func get_ground_block(cell: Vector2i) -> Dictionary:
	return Registry.block_by_num(get_ground(cell))


func set_cell(cell: Vector2i, ground_num: int, obj_num: int) -> void:
	var coord := chunk_of(cell)
	var data := _chunk_data(coord)
	var i := _index(cell)
	data["ground"][i] = ground_num
	data["obj"][i] = obj_num
	_changes[cell] = [ground_num, obj_num]
	_damage.erase(cell)
	_update_light(cell)
	if _views.has(coord):
		_views[coord][0].queue_redraw()
		_views[coord][1].queue_redraw()


func set_object(cell: Vector2i, obj_num: int) -> void:
	set_cell(cell, get_ground(cell), obj_num)


func set_ground(cell: Vector2i, ground_num: int) -> void:
	set_cell(cell, ground_num, get_object(cell))


func biome_name_at(cell: Vector2i) -> String:
	return gen.biome_at(cell).get("name", "")


# ---------------------------------------------------------------- streaming

## Makes sure the chunks around `pos` are drawn, and forgets far ones.
func update_around(pos: Vector2) -> void:
	var center := chunk_of(cell_of(pos))
	for dy in range(-VIEW_RADIUS, VIEW_RADIUS + 1):
		for dx in range(-VIEW_RADIUS, VIEW_RADIUS + 1):
			var coord := center + Vector2i(dx, dy)
			if not _views.has(coord):
				_create_view(coord)
	for coord in _views.keys():
		if absi(coord.x - center.x) > VIEW_RADIUS + 1 or absi(coord.y - center.y) > VIEW_RADIUS + 1:
			_views[coord][0].queue_free()
			_views[coord][1].queue_free()
			_views.erase(coord)
			_remove_lights_in(coord)
	for coord in _chunks.keys():
		if absi(coord.x - center.x) > KEEP_RADIUS or absi(coord.y - center.y) > KEEP_RADIUS:
			_chunks.erase(coord)


func _create_view(coord: Vector2i) -> void:
	_chunk_data(coord)
	var layers := []
	for is_ground in [true, false]:
		var layer := ChunkLayer.new()
		layer.world = self
		layer.chunk = coord
		layer.is_ground = is_ground
		layer.position = Vector2(coord * CHUNK * TILE)
		(_ground_root if is_ground else _object_root).add_child(layer)
		layers.append(layer)
	_views[coord] = layers
	for y in CHUNK:
		for x in CHUNK:
			_update_light(coord * CHUNK + Vector2i(x, y))


# ---------------------------------------------------------------- lights

func _update_light(cell: Vector2i) -> void:
	var b := get_object_block(cell)
	var radius: float = b.get("light", 0.0)
	if radius <= 0.0:
		if _lights.has(cell):
			_lights[cell].queue_free()
			_lights.erase(cell)
		return
	if _lights.has(cell):
		return
	var light := PointLight2D.new()
	light.texture = _light_texture
	light.texture_scale = radius * TILE * 2.0 / 256.0
	light.color = Color(1.0, 0.82, 0.55)
	light.energy = 1.15 * light_strength
	light.position = cell_center(cell)
	_light_root.add_child(light)
	_lights[cell] = light


func _remove_lights_in(coord: Vector2i) -> void:
	for cell in _lights.keys():
		if chunk_of(cell) == coord:
			_lights[cell].queue_free()
			_lights.erase(cell)


## How lit is this spot by campfires, torches (and a carried torch)? 0..1
func light_at(pos: Vector2) -> float:
	var best := 0.0
	for cell in _lights:
		var radius: float = get_object_block(cell).get("light", 0.0) * TILE
		var d := pos.distance_to(cell_center(cell))
		if d < radius:
			best = max(best, 1.0 - d / radius)
	if player and player.has_method("carried_light_radius"):
		var pr: float = player.carried_light_radius() * TILE
		if pr > 0.0:
			var d2 := pos.distance_to(player.global_position)
			if d2 < pr:
				best = max(best, 1.0 - d2 / pr)
	return best


# ---------------------------------------------------------------- movement

## Is this cell a wall for walking? Doors let the player through but not creatures.
func is_blocked(cell: Vector2i, for_creature: bool) -> bool:
	var g := get_ground_block(cell)
	if g.get("solid", false):
		return true
	var o := get_object_block(cell)
	if o.is_empty():
		return false
	if o.get("door", false):
		return for_creature
	return o.get("solid", false)


func _circle_hits(pos: Vector2, radius: float, for_creature: bool) -> bool:
	var r := radius * 0.85
	var min_cell := cell_of(pos - Vector2(r, r))
	var max_cell := cell_of(pos + Vector2(r, r))
	for y in range(min_cell.y, max_cell.y + 1):
		for x in range(min_cell.x, max_cell.x + 1):
			if is_blocked(Vector2i(x, y), for_creature):
				return true
	return false


## Moves a round body, sliding along walls. Returns the new position.
func move_body(pos: Vector2, motion: Vector2, radius: float, for_creature: bool) -> Vector2:
	var next := pos
	var try_x := next + Vector2(motion.x, 0)
	if not _circle_hits(try_x, radius, for_creature):
		next = try_x
	var try_y := next + Vector2(0, motion.y)
	if not _circle_hits(try_y, radius, for_creature):
		next = try_y
	return next


# ---------------------------------------------------------------- gathering

func damage_at(cell: Vector2i) -> float:
	return _damage.get(cell, 0.0)


## Hit a cell for `delta` seconds with a tool (item dictionary, may be empty).
## Returns {"status": "nothing"|"progress"|"too_weak"|"broken", "block": {...}, "drops": [[item, n], ...]}
func hit_cell(cell: Vector2i, tool_item: Dictionary, delta: float) -> Dictionary:
	var layer := "obj"
	var b := get_object_block(cell)
	if b.is_empty():
		b = get_ground_block(cell)
		layer = "ground"
		if not b.has("hardness"):
			return {"status": "nothing"}
	var tool: Dictionary = tool_item.get("tool", {})
	var needs: String = b.get("tool", "")
	var tier: int = int(b.get("tier", 0))
	var right_tool: bool = needs != "" and tool.get("type", "") == needs
	if tier > 0 and (not right_tool or int(tool.get("tier", 0)) < tier):
		return {"status": "too_weak", "block": b}
	var power := 1.0
	if right_tool:
		power = float(tool.get("power", 1.0))
	elif needs == "":
		power = 1.5
	var hardness := float(b.get("hardness", 1.0))
	var dmg := damage_at(cell) + delta * power / hardness
	if dmg < 1.0:
		_damage[cell] = dmg
		var coord := chunk_of(cell)
		if _views.has(coord):
			_views[coord][1].queue_redraw()
		return {"status": "progress", "block": b, "amount": dmg}
	# Broken! Work out what drops.
	var drops: Array = []
	for d in b.get("drops", []):
		if randf() <= float(d.get("chance", 1.0)):
			var n := randi_range(int(d.get("min", 1)), int(d.get("max", 1)))
			if n > 0:
				drops.append([d["item"], n])
	if layer == "obj":
		set_object(cell, 0)
	else:
		set_ground(cell, Registry.block_num(b.get("becomes", "dirt")))
	return {"status": "broken", "block": b, "drops": drops}


## Is there a block with this id within `radius` tiles? (Used for workbench/campfire.)
func find_block_near(pos: Vector2, block_id: String, radius: int) -> bool:
	var num := Registry.block_num(block_id)
	var c := cell_of(pos)
	for y in range(-radius, radius + 1):
		for x in range(-radius, radius + 1):
			if get_object(c + Vector2i(x, y)) == num:
				return true
	return false


# ---------------------------------------------------------------- shelter

## Flood-fills from the cell like spilling water: if the water can't escape
## within `limit` cells, you're inside a closed room! Also checks for a door.
func check_shelter(start: Vector2i, limit: int = 90) -> Dictionary:
	if is_blocked(start, true):
		return {"enclosed": false, "has_door": false, "size": 0}
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	var has_door := false
	var has_roof_light := false
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		if get_object_block(c).has("light"):
			has_roof_light = true
		for dir in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + dir
			if seen.has(n):
				continue
			seen[n] = true
			if is_blocked(n, true):
				if get_object_block(n).get("door", false):
					has_door = true
				continue
			queue.append(n)
			if seen.size() > limit:
				return {"enclosed": false, "has_door": false, "size": seen.size()}
	return {"enclosed": true, "has_door": has_door, "size": seen.size(), "lit": has_roof_light}


# ---------------------------------------------------------------- saving

func serialize_changes() -> Dictionary:
	var out := {}
	for cell in _changes:
		var v: Array = _changes[cell]
		out["%d,%d" % [cell.x, cell.y]] = [Registry.block_id(v[0]), Registry.block_id(v[1])]
	return out


func load_changes(data: Dictionary) -> void:
	_changes.clear()
	for key in data:
		var parts: PackedStringArray = str(key).split(",")
		if parts.size() != 2:
			continue
		var v: Array = data[key]
		_changes[Vector2i(parts[0].to_int(), parts[1].to_int())] = [Registry.block_num(v[0]), Registry.block_num(v[1])]
	_chunks.clear()
