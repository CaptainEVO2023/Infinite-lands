extends Node
## REGISTRY — the game's "encyclopedia".
##
## When the game starts, the Registry reads every JSON file in res://data/
## and keeps it in memory. Any script can then ask things like
## Registry.block("oak_tree") or Registry.item("stone_axe").
##
## Because content lives in data files, you can add a new ore, recipe or
## creature WITHOUT changing any code. Try it! (See docs/LEARNING_GUIDE.md)

const DATA_DIR := "res://data/"

var blocks: Dictionary = {}      # id (String) -> Dictionary
var items: Dictionary = {}
var creatures: Dictionary = {}
var recipes: Array = []
var biomes: Array = []
var chapters: Array = []

# Blocks also get a small number (a "numeric id") so the world can store
# millions of tiles cheaply. 0 always means "nothing here".
var _block_ids: Array[String] = [""]
var _block_numbers: Dictionary = {"": 0}


func _ready() -> void:
	reload()


func reload() -> void:
	blocks = _strip_comments(_load_json("blocks.json"))
	items = _strip_comments(_load_json("items.json"))
	creatures = _strip_comments(_load_json("creatures.json"))
	recipes = _load_json("recipes.json").get("recipes", [])
	biomes = _load_json("biomes.json").get("biomes", [])
	chapters = _load_json("journal.json").get("chapters", [])

	_block_ids = [""]
	_block_numbers = {"": 0}
	for id in blocks.keys():
		var b: Dictionary = blocks[id]
		b["id"] = id
		b["num"] = _block_ids.size()
		# Fill in sensible defaults so other code never has to check.
		b["color"] = Color(b.get("color", "#ff00ff"))
		b["accent"] = Color(b.get("accent", b["color"].darkened(0.25)))
		_block_numbers[id] = _block_ids.size()
		_block_ids.append(id)

	for id in items.keys():
		var it: Dictionary = items[id]
		it["id"] = id
		# An item that places a block borrows that block's colours by default.
		if it.has("places") and blocks.has(it["places"]):
			var pb: Dictionary = blocks[it["places"]]
			if not it.has("color"):
				it["color"] = pb["color"]
			if not it.has("accent"):
				it["accent"] = pb["accent"]
		it["color"] = Color(it.get("color", "#ff00ff"))
		it["accent"] = Color(it.get("accent", "#000000"))

	for id in creatures.keys():
		var c: Dictionary = creatures[id]
		c["id"] = id
		c["color"] = Color(c.get("color", "#ff00ff"))
		c["accent"] = Color(c.get("accent", "#ffffff"))

	_validate()
	print("[Registry] Loaded %d blocks, %d items, %d recipes, %d creatures, %d biomes" % [
		blocks.size(), items.size(), recipes.size(), creatures.size(), biomes.size()])


# ---------- Lookups ----------

func block(id: String) -> Dictionary:
	return blocks.get(id, {})


func block_by_num(num: int) -> Dictionary:
	if num <= 0 or num >= _block_ids.size():
		return {}
	return blocks[_block_ids[num]]


func block_num(id: String) -> int:
	return _block_numbers.get(id, 0)


func block_id(num: int) -> String:
	if num < 0 or num >= _block_ids.size():
		return ""
	return _block_ids[num]


func item(id: String) -> Dictionary:
	return items.get(id, {})


func item_name(id: String) -> String:
	return item(id).get("name", id.capitalize())


func stack_size(id: String) -> int:
	return int(item(id).get("stack", 99))


func creature(id: String) -> Dictionary:
	return creatures.get(id, {})


func has_tag(block_data: Dictionary, tag: String) -> bool:
	return tag in block_data.get("tags", [])


# ---------- Helpers ----------

func _load_json(file_name: String) -> Dictionary:
	var path := DATA_DIR + file_name
	var text := FileAccess.get_file_as_string(path)
	if text == "":
		push_error("[Registry] Could not read %s" % path)
		return {}
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("[Registry] %s is not valid JSON (check commas and brackets!)" % path)
		return {}
	return parsed


func _strip_comments(d: Dictionary) -> Dictionary:
	for key in d.keys():
		if str(key).begins_with("_"):
			d.erase(key)
	return d


## Catches typos in the data files early, with a friendly message.
func _validate() -> void:
	for id in blocks:
		for drop in blocks[id].get("drops", []):
			if not items.has(drop.get("item", "")):
				push_warning("[Registry] Block '%s' drops unknown item '%s'" % [id, drop.get("item")])
	for id in items:
		var p: String = items[id].get("places", "")
		if p != "" and not blocks.has(p):
			push_warning("[Registry] Item '%s' places unknown block '%s'" % [id, p])
	for r in recipes:
		if not items.has(r.get("result", "")):
			push_warning("[Registry] Recipe makes unknown item '%s'" % r.get("result"))
		for ing in r.get("ingredients", {}):
			if not items.has(ing):
				push_warning("[Registry] Recipe for '%s' needs unknown item '%s'" % [r.get("result"), ing])
	for b in biomes:
		if not blocks.has(b.get("ground", "")):
			push_warning("[Registry] Biome '%s' uses unknown ground '%s'" % [b.get("id"), b.get("ground")])
		for f in b.get("features", []):
			if not blocks.has(f.get("block", "")):
				push_warning("[Registry] Biome '%s' scatters unknown block '%s'" % [b.get("id"), f.get("block")])
