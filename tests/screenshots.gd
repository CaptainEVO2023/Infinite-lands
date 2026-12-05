extends Node
## Takes screenshots of each screen (needs a real or virtual display).
## godot --path . res://tests/screenshots.tscn -- <output_dir>

var out := "user://screenshots/"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0].trim_suffix("/") + "/"
	DirAccess.make_dir_recursive_absolute(out)
	await _frames(1)
	await _shot_scene("res://scenes/menus/title_screen.tscn", "01_title", 90)
	await _shot_scene("res://scenes/menus/main_menu.tscn", "02_main_menu", 30)
	await _shot_scene("res://scenes/menus/world_create.tscn", "03_world_create", 30)

	GameState.new_world("Screenshot World", 12345, "explorer", "normal", true)
	var game = load("res://scenes/world/game.tscn").instantiate()
	get_tree().root.add_child(game)
	await _frames(40)
	_snap("04_day")
	# Build a little camp: walls, a door, a campfire, a workbench.
	var c: Vector2i = World.cell_of(game.player.position) + Vector2i(0, 0)
	for y in range(-2, 3):
		for x in range(-3, 4):
			game.world.set_cell(c + Vector2i(x, y), Registry.block_num("wooden_floor"), 0)
	for y in range(-2, 3):
		for x in range(-3, 4):
			if abs(x) == 3 or abs(y) == 2:
				game.world.set_object(c + Vector2i(x, y), Registry.block_num("wooden_wall"))
	game.world.set_object(c + Vector2i(0, 2), Registry.block_num("wooden_door"))
	game.world.set_object(c + Vector2i(-2, -1), Registry.block_num("workbench"))
	game.world.set_object(c + Vector2i(2, -1), Registry.block_num("campfire"))
	game.world.set_object(c + Vector2i(5, 3), Registry.block_num("torch"))
	game.player.inventory.add("stone_pickaxe", 1)
	game.player.inventory.add("torch", 5)
	game.player.inventory.add("cooked_meat", 3)
	game.day_night.time = 0.68
	await _frames(20)
	_snap("05_dusk_camp")
	game.day_night.time = 0.85
	# Put some gloomlings just outside.
	for i in 3:
		var cr := Creature.new()
		cr.setup("gloomling", game.world, game.player)
		cr.position = World.cell_center(c + Vector2i(-7 + i * 2, 5 + i))
		game.creatures.add_child(cr)
	await _frames(20)
	_snap("06_night")
	game._crafting.show()
	game._update_input()
	await _frames(10)
	_snap("07_crafting")
	game._crafting.close()
	game._journal_panel.show()
	await _frames(10)
	_snap("08_journal")
	game.queue_free()
	DirAccess.remove_absolute("user://worlds/screenshot_world/world.json")
	get_tree().quit()


func _shot_scene(path: String, name: String, frames: int) -> void:
	var inst = load(path).instantiate()
	get_tree().root.add_child(inst)
	await _frames(frames)
	_snap(name)
	inst.queue_free()
	await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(name: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png(out + name + ".png")
	print("saved ", out + name + ".png")
