class_name CreatureSpawner
extends Node
## SPAWNER — every couple of seconds, maybe adds a creature somewhere
## just out of sight, following the "spawn" rules in creatures.json.

const MIN_DIST := 13
const MAX_DIST := 20
const DESPAWN_DIST := 40

var world: World
var player: Player
var day_night: DayNight
var container: Node2D
var _timer := 0.0


func _process(delta: float) -> void:
	_timer += delta
	if _timer < 2.0:
		return
	_timer = 0.0
	_despawn_far()
	for id in Registry.creatures:
		_try_spawn(id)


func _count(id: String) -> int:
	var n := 0
	for c in container.get_children():
		if c is Creature and c.id == id:
			n += 1
	return n


func _try_spawn(id: String) -> void:
	var data := Registry.creature(id)
	var rule: Dictionary = data.get("spawn", {})
	var when: String = rule.get("time", "any")
	if when == "night" and not day_night.is_night():
		return
	if when == "day" and day_night.is_night():
		return
	var max_count := float(rule.get("max", 3))
	if data.get("behaviour") == "hostile":
		max_count *= float(GameState.diff()["hostiles"])
		# The very first night is a bit gentler while you learn.
		if day_night.day == 1:
			max_count *= 0.7
	if _count(id) >= int(round(max_count)) or randf() > float(rule.get("chance", 0.5)):
		return
	for attempt in 6:
		var dist := randf_range(MIN_DIST, MAX_DIST) * World.TILE
		var pos := player.position + Vector2.RIGHT.rotated(randf() * TAU) * dist
		var cell := World.cell_of(pos)
		if world.is_blocked(cell, true):
			continue
		if data.get("fears_light", false) and world.light_at(World.cell_center(cell)) > 0.0:
			continue
		var biome := world.gen.biome_at(cell)
		if data.get("behaviour") != "hostile" and not (id in biome.get("creatures", [])):
			continue
		var c := Creature.new()
		c.setup(id, world, player)
		c.position = World.cell_center(cell)
		container.add_child(c)
		return


func _despawn_far() -> void:
	for c in container.get_children():
		if c is Creature and c.position.distance_to(player.position) > DESPAWN_DIST * World.TILE:
			c.queue_free()
