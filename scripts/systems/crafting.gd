class_name Crafting
extends RefCounted
## CRAFTING — checks recipes and turns ingredients into new things.

const STATION_RANGE := 4   # tiles


static func station_ok(recipe: Dictionary, world: World, pos: Vector2) -> bool:
	var station: String = recipe.get("station", "")
	return station == "" or world.find_block_near(pos, station, STATION_RANGE)


static func has_ingredients(recipe: Dictionary, inv: Inventory) -> bool:
	var ingredients: Dictionary = recipe.get("ingredients", {})
	for id in ingredients:
		if not inv.has(id, int(ingredients[id])):
			return false
	return true


static func can_craft(recipe: Dictionary, inv: Inventory, world: World, pos: Vector2) -> bool:
	return has_ingredients(recipe, inv) and station_ok(recipe, world, pos)


static func craft(recipe: Dictionary, inv: Inventory, world: World, pos: Vector2) -> bool:
	if not can_craft(recipe, inv, world, pos):
		return false
	var ingredients: Dictionary = recipe.get("ingredients", {})
	for id in ingredients:
		inv.remove(id, int(ingredients[id]))
	var result: String = recipe["result"]
	var count := int(recipe.get("count", 1))
	var left := inv.add(result, count)
	if left > 0:
		Events.toast.emit("Inventory full! Some items were lost.")
	Events.item_crafted.emit(result, count)
	Events.toast.emit("Crafted %s x%d" % [Registry.item_name(result), count])
	return true
