extends Node
## GAME STATE — what world are we playing right now?
##
## The menus fill this in (world name, seed, difficulty...) and then switch
## to the game scene, which reads it. When you press Continue, the saved
## world is loaded into `loaded_save` instead.

const DIFFICULTIES := {
	"peaceful": {"name": "Peaceful", "hostiles": 0.0, "hunger": 0.0, "damage": 0.0},
	"explorer": {"name": "Explorer", "hostiles": 1.0, "hunger": 1.0, "damage": 1.0},
	"survivor": {"name": "Survivor", "hostiles": 1.8, "hunger": 1.6, "damage": 1.5},
}

const DAY_LENGTHS := {
	"short": {"name": "Short (6 min)", "seconds": 360.0},
	"normal": {"name": "Normal (10 min)", "seconds": 600.0},
	"long": {"name": "Long (16 min)", "seconds": 960.0},
}

var world_name: String = "My World"
var world_seed: int = 0
var difficulty: String = "explorer"
var day_length: String = "normal"
var starting_kit: bool = false

## Filled when continuing a saved world; empty for a brand-new world.
var loaded_save: Dictionary = {}


func new_world(p_name: String, p_seed: int, p_difficulty: String, p_day_length: String, p_kit: bool) -> void:
	world_name = p_name.strip_edges() if p_name.strip_edges() != "" else "My World"
	world_seed = p_seed
	difficulty = p_difficulty
	day_length = p_day_length
	starting_kit = p_kit
	loaded_save = {}


func load_world(save: Dictionary) -> void:
	var meta: Dictionary = save.get("meta", {})
	world_name = meta.get("name", "My World")
	world_seed = int(meta.get("seed", 0))
	difficulty = meta.get("difficulty", "explorer")
	day_length = meta.get("day_length", "normal")
	starting_kit = false
	loaded_save = save


func diff() -> Dictionary:
	return DIFFICULTIES.get(difficulty, DIFFICULTIES["explorer"])


func day_seconds() -> float:
	return DAY_LENGTHS.get(day_length, DAY_LENGTHS["normal"])["seconds"]


## Turns any text ("banana") into a seed number, so friends can share worlds.
static func seed_from_text(text: String) -> int:
	text = text.strip_edges()
	if text == "":
		return randi()
	if text.is_valid_int():
		return text.to_int()
	return text.hash()
