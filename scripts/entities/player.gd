class_name Player
extends Node2D
## PLAYER — the Wayfinder. Walks, gathers, builds, eats and (hopefully)
## survives the night.

const SPEED := 120.0
const RADIUS := 10.0
const REACH := 3.6 * World.TILE        # how far you can hit/place
const MAX_HEALTH := 20                 # 10 hearts (each heart = 2)
const MAX_HUNGER := 20.0
const ATTACK_COOLDOWN := 0.45
const PERSONAL_LIGHT := 2.6            # tiles — you can always see a little
const TORCH_LIGHT := 4.5               # tiles — when holding a torch

var world: World
var inventory := Inventory.new()
var selected := 0
var health := MAX_HEALTH
var hunger := MAX_HUNGER
var spawn_point := Vector2.ZERO
var input_enabled := true

var facing := Vector2.DOWN
var _walk_time := 0.0
var _swing := 0.0
var _attack_timer := 0.0
var _hurt_flash := 0.0
var _hunger_timer := 0.0
var _regen_timer := 0.0
var _last_hit_time := -100.0
var _clock := 0.0
var _target_cell := Vector2i.ZERO
var _target_ok := false
var _light := PointLight2D.new()
var light_strength := 1.0      # Game turns your glow down in daylight


func _ready() -> void:
	z_index = 3
	_light.texture = World.make_light_texture()
	_light.color = Color(1.0, 0.92, 0.78)
	_light.energy = 0.75
	add_child(_light)
	inventory.changed.connect(_refresh_light)
	_refresh_light()


# ---------------------------------------------------------------- per frame

func _process(delta: float) -> void:
	_clock += delta
	_attack_timer -= delta
	_hurt_flash = max(0.0, _hurt_flash - delta * 3.0)
	_swing = max(0.0, _swing - delta * 4.0)
	_light.energy = 0.75 * light_strength
	_move(delta)
	_survival(delta)
	if input_enabled:
		_interact(delta)
	queue_redraw()


func _move(delta: float) -> void:
	var dir := Vector2.ZERO
	if input_enabled:
		dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir != Vector2.ZERO:
		facing = dir.normalized()
		_walk_time += delta
		position = world.move_body(position, dir * SPEED * delta, RADIUS, false)
	else:
		_walk_time = 0.0


func _survival(delta: float) -> void:
	var diff := GameState.diff()
	# Hunger slowly goes down. Peaceful mode has no hunger.
	_hunger_timer += delta * float(diff["hunger"])
	if _hunger_timer >= 30.0:
		_hunger_timer = 0.0
		hunger = max(0.0, hunger - 1.0)
	# Starving hurts; a full belly heals.
	_regen_timer += delta
	if hunger <= 0.0 and _regen_timer >= 5.0:
		_regen_timer = 0.0
		take_damage(1, false)
	elif hunger >= MAX_HUNGER * 0.5 and _clock - _last_hit_time > 5.0 and _regen_timer >= 4.0:
		_regen_timer = 0.0
		if health < MAX_HEALTH:
			health += 1


# ---------------------------------------------------------------- hands

func selected_item_id() -> String:
	var s = inventory.get_slot(selected)
	return s["id"] if s != null else ""


func selected_item() -> Dictionary:
	return Registry.item(selected_item_id())


func select_slot(i: int) -> void:
	selected = wrapi(i, 0, Inventory.HOTBAR)
	_refresh_light()


func carried_light_radius() -> float:
	return TORCH_LIGHT * 0.6 if selected_item_id() == "torch" else 0.0


func _refresh_light() -> void:
	var r := TORCH_LIGHT if selected_item_id() == "torch" else PERSONAL_LIGHT
	_light.texture_scale = r * World.TILE * 2.0 / 256.0


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	for i in Inventory.HOTBAR:
		if event.is_action_pressed("hotbar_%d" % (i + 1)):
			select_slot(i)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			select_slot(selected - 1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			select_slot(selected + 1)
	if event.is_action_pressed("use"):
		_use_item()


func _interact(delta: float) -> void:
	var mouse := get_global_mouse_position()
	_target_cell = World.cell_of(mouse)
	_target_ok = World.cell_center(_target_cell).distance_to(position) <= REACH
	if not Input.is_action_pressed("hit"):
		return
	_swing = 1.0 if _swing <= 0.0 else _swing
	# Creatures first: are we clicking on one?
	for c in get_tree().get_nodes_in_group("creatures"):
		if c.position.distance_to(mouse) < c.radius + 8.0 and c.position.distance_to(position) <= REACH:
			if _attack_timer <= 0.0:
				_attack_timer = ATTACK_COOLDOWN
				_swing = 1.0
				c.hurt(int(selected_item().get("damage", 1)), position)
			return
	if not _target_ok:
		return
	var result := world.hit_cell(_target_cell, selected_item(), delta)
	match result["status"]:
		"too_weak":
			if fmod(_clock, 1.5) < delta:
				Events.toast.emit("%s needs a better pickaxe!" % result["block"].get("name", "This"))
		"broken":
			var b: Dictionary = result["block"]
			for d in result["drops"]:
				var left := inventory.add(d[0], d[1])
				Events.item_collected.emit(d[0], d[1] - left)
				Events.toast.emit("+%d %s" % [d[1] - left, Registry.item_name(d[0])])
			Events.block_broken.emit(b["id"], _target_cell)


func _use_item() -> void:
	var it := selected_item()
	if it.is_empty():
		return
	# Food: eat it!
	if it.has("food") and hunger < MAX_HUNGER:
		hunger = min(MAX_HUNGER, hunger + float(it["food"]))
		inventory.remove_from_slot(selected, 1)
		Events.toast.emit("Ate %s. Yum!" % it["name"])
		return
	# Placeable: put the block in the world.
	if it.has("places") and _target_ok:
		var b := Registry.block(it["places"])
		var cell := _target_cell
		var ground := world.get_ground_block(cell)
		if ground.get("solid", false):
			Events.toast.emit("You can't build on water.")
			return
		if b.get("layer") == "ground":
			if ground.get("id") == b["id"]:
				return
			world.set_ground(cell, b["num"])
		else:
			if world.get_object(cell) != 0:
				return
			if b.get("solid", false) and _overlaps_cell(cell):
				Events.toast.emit("Step aside first!")
				return
			for c in get_tree().get_nodes_in_group("creatures"):
				if World.cell_of(c.position) == cell and b.get("solid", false):
					return
			world.set_object(cell, b["num"])
		inventory.remove_from_slot(selected, 1)
		_refresh_light()
		Events.block_placed.emit(b["id"], cell)


func _overlaps_cell(cell: Vector2i) -> bool:
	var r := Rect2(Vector2(cell) * World.TILE, Vector2(World.TILE, World.TILE)).grow(-1)
	var closest := Vector2(clamp(position.x, r.position.x, r.end.x), clamp(position.y, r.position.y, r.end.y))
	return closest.distance_to(position) < RADIUS * 0.85


# ---------------------------------------------------------------- health

func take_damage(amount: int, from_enemy: bool = true) -> void:
	if amount <= 0 or health <= 0:
		return
	health -= amount
	_hurt_flash = 1.0
	_last_hit_time = _clock
	Events.player_damaged.emit(amount)
	if health <= 0:
		_die()
	elif from_enemy:
		Events.toast.emit("Ouch!")


func _die() -> void:
	Events.player_died.emit()
	Events.toast.emit("You fainted... and woke up back at the start.")
	health = MAX_HEALTH
	hunger = max(hunger, MAX_HUNGER * 0.75)
	position = spawn_point


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	# Target highlight (drawn in world space, so subtract our position).
	if input_enabled:
		var r := Rect2(Vector2(_target_cell) * World.TILE - position, Vector2(World.TILE, World.TILE))
		var col := Color(1, 1, 1, 0.55) if _target_ok else Color(1, 0.4, 0.4, 0.35)
		draw_rect(r, col, false, 2.0)
	# The Wayfinder: a round explorer with a teal cloak and a sun-gold scarf.
	var bob := sin(_walk_time * 14.0) * 1.5 if _walk_time > 0.0 else 0.0
	var body := Color("#2f8f8a").lerp(Color.WHITE, _hurt_flash * 0.7)
	draw_circle(Vector2(1, RADIUS * 0.9), RADIUS * 0.95, Color(0, 0, 0, 0.22))
	var feet := sin(_walk_time * 14.0) * 3.0
	draw_circle(Vector2(-4, 7 + feet * 0.3), 3.2, Color("#3a2a20"))
	draw_circle(Vector2(4, 7 - feet * 0.3), 3.2, Color("#3a2a20"))
	draw_circle(Vector2(0, bob), RADIUS + 1.5, Painter.OUTLINE)
	draw_circle(Vector2(0, bob), RADIUS, body)
	draw_circle(Vector2(0, -6 + bob), 6.5, Color("#f1c9a0"))                       # face
	draw_arc(Vector2(0, -6 + bob), 7.0, PI * 1.05, PI * 1.95, 10, Color("#5a3c22"), 4.0)  # hair
	draw_line(Vector2(-7, 0 + bob), Vector2(7, 0 + bob), Color("#f2b33d"), 3.0)    # scarf
	var eye := facing * 2.5
	draw_circle(Vector2(-2.2, -6 + bob) + eye, 1.2, Color("#1d1d1d"))
	draw_circle(Vector2(2.2, -6 + bob) + eye, 1.2, Color("#1d1d1d"))
	# Item in hand, swinging when you work.
	var id := selected_item_id()
	if id != "":
		var hand := facing.rotated(-0.6 + (1.0 - _swing) * 1.2 if _swing > 0.0 else 0.0) * 13.0
		draw_set_transform(hand + Vector2(0, bob), (facing.angle() + PI * 0.25) if _swing > 0.0 else 0.0, Vector2(0.55, 0.55))
		Painter.draw_item(self, id, Rect2(-16, -16, 32, 32))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---------------------------------------------------------------- saving

func to_save() -> Dictionary:
	return {"x": position.x, "y": position.y, "health": health, "hunger": hunger,
		"selected": selected, "spawn_x": spawn_point.x, "spawn_y": spawn_point.y,
		"inventory": inventory.to_save()}


func from_save(d: Dictionary) -> void:
	position = Vector2(d.get("x", 0.0), d.get("y", 0.0))
	spawn_point = Vector2(d.get("spawn_x", position.x), d.get("spawn_y", position.y))
	health = int(d.get("health", MAX_HEALTH))
	hunger = float(d.get("hunger", MAX_HUNGER))
	selected = int(d.get("selected", 0))
	inventory.from_save(d.get("inventory", []))
