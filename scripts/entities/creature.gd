class_name Creature
extends Node2D
## CREATURE — one script for every animal and monster.
## What it does depends on its data in creatures.json:
##   behaviour "passive"  -> wanders, runs away when hit
##   behaviour "hostile"  -> chases the player, attacks, fears light

var id: String
var data: Dictionary
var world: World
var player: Player
var health := 1
var radius := 10.0

var _dir := Vector2.ZERO
var _think := 0.0
var _flee := 0.0
var _hurt := 0.0
var _attack_timer := 0.0
var _t := 0.0
var _fading := false
var _eyes := PointLight2D.new()


func setup(p_id: String, p_world: World, p_player: Player) -> void:
	id = p_id
	data = Registry.creature(id)
	world = p_world
	player = p_player
	health = int(data.get("health", 3))
	radius = float(data.get("radius", 10))
	_t = randf() * 10.0
	add_to_group("creatures")


func _ready() -> void:
	z_index = 2
	if data.get("shape") == "gloomling":
		# Tiny light so the eyes glow in the dark. Spooky!
		_eyes.texture = World.make_light_texture()
		_eyes.texture_scale = 0.09
		_eyes.color = data["accent"]
		_eyes.energy = 0.9
		_eyes.position = Vector2(0, -3)
		add_child(_eyes)


func _process(delta: float) -> void:
	_t += delta
	_hurt = max(0.0, _hurt - delta * 4.0)
	_attack_timer -= delta
	_flee -= delta
	_think -= delta
	if _fading:
		modulate.a -= delta * 0.8
		if modulate.a <= 0.0:
			queue_free()
		return
	if data.get("behaviour") == "hostile":
		_hostile(delta)
	else:
		_passive(delta)
	queue_redraw()


func _passive(delta: float) -> void:
	var speed: float = data.get("speed", 40)
	if _flee > 0.0:
		_dir = (position - player.position).normalized()
		speed = data.get("flee_speed", speed * 2.0)
	elif _think <= 0.0:
		_think = randf_range(1.5, 4.0)
		_dir = Vector2.RIGHT.rotated(randf() * TAU) if randf() < 0.6 else Vector2.ZERO
	position = world.move_body(position, _dir * speed * delta, radius, true)


func _hostile(delta: float) -> void:
	var day_night: DayNight = get_tree().get_first_node_in_group("day_night")
	if data.get("fades_at_day", false) and day_night and not day_night.is_night():
		_fading = true
		return
	var speed: float = data.get("speed", 60)
	var to_player := player.position - position
	var sight: float = float(data.get("sight", 12)) * World.TILE
	var light := world.light_at(position) if data.get("fears_light", false) else 0.0
	if light > 0.02:
		# Too bright! Back away from the light.
		_dir = _away_from_light()
		speed *= 1.2
	elif to_player.length() < sight:
		_dir = to_player.normalized()
	elif _think <= 0.0:
		_think = randf_range(1.0, 3.0)
		_dir = Vector2.RIGHT.rotated(randf() * TAU)
	var next := world.move_body(position, _dir * speed * delta, radius, true)
	# Don't step into light on purpose.
	if light <= 0.02 and data.get("fears_light", false) and world.light_at(next) > 0.02:
		next = position
	position = next
	if to_player.length() < radius + Player.RADIUS + 4.0 and _attack_timer <= 0.0:
		_attack_timer = float(data.get("attack_cooldown", 1.0))
		var dmg := int(round(float(data.get("damage", 1)) * float(GameState.diff()["damage"])))
		player.take_damage(max(1, dmg))


func _away_from_light() -> Vector2:
	var best := Vector2.ZERO
	var lowest := 99.0
	for i in 8:
		var d := Vector2.RIGHT.rotated(TAU * i / 8.0)
		var l := world.light_at(position + d * World.TILE)
		if l < lowest:
			lowest = l
			best = d
	return best


func hurt(amount: int, from: Vector2) -> void:
	health -= amount
	_hurt = 1.0
	_flee = 3.0
	position = world.move_body(position, (position - from).normalized() * 10.0, radius, true)
	if health <= 0:
		for d in data.get("drops", []):
			if randf() <= float(d.get("chance", 1.0)):
				var n := randi_range(int(d.get("min", 1)), int(d.get("max", 1)))
				player.inventory.add(d["item"], n)
				Events.item_collected.emit(d["item"], n)
				Events.toast.emit("+%d %s" % [n, Registry.item_name(d["item"])])
		Events.creature_defeated.emit(id)
		queue_free()


func _draw() -> void:
	Painter.draw_creature(self, data, _dir if _dir != Vector2.ZERO else Vector2.RIGHT, _t, _hurt)
	if data.get("shape") == "gloomling":
		var look := (player.position - position).normalized() * 2.0
		draw_circle(Vector2(-3.5, -3) + look, 2.4, data["accent"])
		draw_circle(Vector2(3.5, -3) + look, 2.4, data["accent"])
