extends Node
## SAVE SYSTEM — writes worlds to disk and reads them back.
##
## Each world is a folder in user://worlds/ containing world.json.
## (On Windows "user://" is %APPDATA%/Godot/app_userdata/Infinite Lands.)
## We only save what the player CHANGED — the rest of the world can be
## re-generated from the seed, exactly the same every time.

const WORLDS_DIR := "user://worlds/"
const SAVE_VERSION := 1


func folder_for(world_name: String) -> String:
	var safe := ""
	for ch in world_name.to_lower():
		safe += ch if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") else "_"
	return WORLDS_DIR + (safe if safe != "" else "world") + "/"


func save_world(data: Dictionary) -> bool:
	var folder := folder_for(data.get("meta", {}).get("name", "world"))
	DirAccess.make_dir_recursive_absolute(folder)
	data["version"] = SAVE_VERSION
	data["meta"]["last_played"] = Time.get_unix_time_from_system()
	var f := FileAccess.open(folder + "world.json", FileAccess.WRITE)
	if f == null:
		push_error("[Save] Could not write save: %s" % error_string(FileAccess.get_open_error()))
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	return true


func load_world(folder: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(folder + "world.json")
	if text == "":
		return {}
	var parsed = JSON.parse_string(text)
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


## Returns [{folder, name, last_played, day}] newest first.
func list_worlds() -> Array:
	var result: Array = []
	var dir := DirAccess.open(WORLDS_DIR)
	if dir == null:
		return result
	for sub in dir.get_directories():
		var folder := WORLDS_DIR + sub + "/"
		var data := load_world(folder)
		if data.is_empty():
			continue
		var meta: Dictionary = data.get("meta", {})
		result.append({"folder": folder, "name": meta.get("name", sub),
			"last_played": meta.get("last_played", 0), "day": data.get("day", 1)})
	result.sort_custom(func(a, b): return a["last_played"] > b["last_played"])
	return result


func has_any_save() -> bool:
	return not list_worlds().is_empty()


func latest_world() -> Dictionary:
	var worlds := list_worlds()
	if worlds.is_empty():
		return {}
	return load_world(worlds[0]["folder"])
