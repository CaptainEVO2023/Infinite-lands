extends Node
## SMOKE TEST — runs the game without a window and checks the basics work.
## Run it with:  godot --headless --path . res://tests/smoke_test.tscn

var _failures := 0


func _check(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		print("  FAIL ", what)
		_failures += 1


func _ready() -> void:
	print("== Infinite Lands smoke test ==")
	await get_tree().process_frame
	var reg = get_node("/root/Registry")
	_check(reg.blocks.size() > 10, "registry loaded blocks")
	_check(reg.recipes.size() > 5, "registry loaded recipes")

	# Every menu scene loads and runs a few frames.
	for path in ["res://scenes/menus/title_screen.tscn", "res://scenes/menus/main_menu.tscn", "res://scenes/menus/world_create.tscn"]:
		var packed: PackedScene = load(path)
		_check(packed != null, "load " + path)
		var inst = packed.instantiate()
		get_tree().root.add_child(inst)
		for i in 3:
			await get_tree().process_frame
		inst.queue_free()
		await get_tree().process_frame

	# Start a new world.
	var gs = get_node("/root/GameState")
	gs.new_world("Smoke Test World", 12345, "explorer", "short", true)
	var game = load("res://scenes/world/game.tscn").instantiate()
	get_tree().root.add_child(game)
	for i in 10:
		await get_tree().process_frame
	var player = game.player
	var world = game.world
	_check(player != null and world != null, "game started")
	_check(not world.is_blocked(World.cell_of(player.position), false), "spawn is walkable")
	_check(player.inventory.count_of("wood") == 12, "starting kit given")
	print("  spawn at ", World.cell_of(player.position), " in ", world.biome_name_at(World.cell_of(player.position)))

	# Find a tree near spawn and chop it.
	var tree_cell = _find_near(world, World.cell_of(player.position), "oak_tree", 40)
	_check(tree_cell != null, "found an oak tree nearby")
	if tree_cell != null:
		var res := {}
		for i in 100:
			res = world.hit_cell(tree_cell, {}, 0.1)
			if res["status"] == "broken":
				break
		_check(res.get("status") == "broken", "tree breaks by hand")
		_check(world.get_object(tree_cell) == 0, "tree removed from world")

	# Ore should need a pickaxe.
	var ore = _find_near(world, World.cell_of(player.position), "coal_ore", 120)
	if ore != null:
		_check(world.hit_cell(ore, {}, 0.1)["status"] == "too_weak", "coal needs a pickaxe")
		var pick: Dictionary = reg.item("stone_pickaxe")
		var r2 := {}
		for i in 200:
			r2 = world.hit_cell(ore, pick, 0.1)
			if r2["status"] == "broken":
				break
		_check(r2.get("status") == "broken", "pickaxe mines coal")
	else:
		print("  (no coal within 120 tiles for this seed)")

	# Crafting: workbench needs 6 wood, we have 12.
	var wb_recipe: Dictionary = reg.recipes[0]
	_check(Crafting.craft(wb_recipe, player.inventory, world, player.position), "craft workbench")
	_check(player.inventory.has("workbench"), "workbench in inventory")

	# Place it next to the player and craft an axe at it.
	var place_cell: Vector2i = World.cell_of(player.position) + Vector2i(2, 0)
	world.set_object(place_cell, reg.block_num("workbench"))
	_check(world.find_block_near(player.position, "workbench", 4), "workbench detected nearby")
	var axe_recipe := {}
	for r in reg.recipes:
		if r["result"] == "stone_axe":
			axe_recipe = r
	_check(Crafting.craft(axe_recipe, player.inventory, world, player.position), "craft stone axe at workbench")

	# Build a 5x5 ring of walls with a door around the player: sheltered?
	var c: Vector2i = World.cell_of(player.position) + Vector2i(20, 0)
	for y in range(-2, 3):
		for x in range(-2, 3):
			world.set_cell(c + Vector2i(x, y), reg.block_num("grass"), 0)
	for y in range(-2, 3):
		for x in range(-2, 3):
			if abs(x) == 2 or abs(y) == 2:
				world.set_object(c + Vector2i(x, y), reg.block_num("wooden_wall"))
	world.set_object(c + Vector2i(0, 2), reg.block_num("wooden_door"))
	var s: Dictionary = world.check_shelter(c)
	_check(s["enclosed"] and s["has_door"], "shelter detected (5x5 walls + door)")
	world.set_object(c + Vector2i(2, 0), 0)
	_check(not world.check_shelter(c)["enclosed"], "gap in wall = not a shelter")

	# Lights
	world.set_object(c, reg.block_num("campfire"))
	_check(world.light_at(World.cell_center(c) + Vector2(32, 0)) > 0.5, "campfire makes light")

	# Fast-forward to night and spawn creatures.
	game.day_night.time = 0.8
	for i in 5:
		await get_tree().process_frame
	_check(game.day_night.is_night(), "night time")
	game.spawner._timer = 5.0
	for i in 30:
		game.spawner._timer = 5.0
		await get_tree().process_frame
	var n_gloom := 0
	for cr in game.creatures.get_children():
		if cr.id == "gloomling":
			n_gloom += 1
	_check(n_gloom > 0, "gloomlings spawn at night (%d)" % n_gloom)

	# Save and reload
	game.save_game()
	var save: Dictionary = get_node("/root/SaveSystem").latest_world()
	_check(save.get("meta", {}).get("name") == "Smoke Test World", "save written")
	_check(save.get("changes", {}).size() > 10, "changes saved")
	game.queue_free()
	await get_tree().process_frame
	gs.load_world(save)
	var game2 = load("res://scenes/world/game.tscn").instantiate()
	get_tree().root.add_child(game2)
	for i in 5:
		await get_tree().process_frame
	_check(game2.world.get_object(c + Vector2i(0, 2)) == reg.block_num("wooden_door"), "door still there after load")
	_check(game2.player.inventory.has("stone_axe"), "axe still in inventory after load")
	# Open each panel once
	game2._crafting.show()
	game2._journal_panel.show()
	for i in 3:
		await get_tree().process_frame
	game2._toggle_pause()
	for i in 3:
		await get_tree().process_frame
	game2._toggle_pause()
	game2.queue_free()
	await get_tree().process_frame

	# Clean up the test save
	var dir := DirAccess.open("user://worlds/")
	if dir:
		DirAccess.remove_absolute("user://worlds/smoke_test_world/world.json")
		DirAccess.remove_absolute("user://worlds/smoke_test_world")

	print("== %s (%d failures) ==" % ["PASSED" if _failures == 0 else "FAILED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _find_near(world, center: Vector2i, block_id: String, radius: int):
	var num: int = get_node("/root/Registry").block_num(block_id)
	for r in range(1, radius):
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if abs(x) != r and abs(y) != r:
					continue
				var cell := center + Vector2i(x, y)
				if world.get_object(cell) == num:
					return cell
	return null
