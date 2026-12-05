class_name Journal
extends Node
## WAYFINDER'S JOURNAL — the list of goals that guides the player.
## Goals come from journal.json. Each step has a "type" and this script
## knows how to check each type. Steps are done in order.

var player: Player
var world: World
var day_night: DayNight

var chapter_index := 0
var step_index := 0
var crafted: Dictionary = {}   # item ids crafted during this step
var finished := false
var _sheltered := false
var _night_seen := false
var _start_cell := Vector2i.ZERO


func _ready() -> void:
	Events.item_crafted.connect(_on_crafted)
	Events.block_placed.connect(_on_placed)
	Events.block_broken.connect(_on_broken)
	Events.shelter_changed.connect(func(v): _sheltered = v)
	Events.night_started.connect(func(_d): _night_seen = true)
	Events.day_started.connect(_on_day)


func begin(start_cell: Vector2i) -> void:
	_start_cell = start_cell
	Events.journal_updated.emit()


func chapter() -> Dictionary:
	if chapter_index < Registry.chapters.size():
		return Registry.chapters[chapter_index]
	return {}


func current_step() -> Dictionary:
	var steps: Array = chapter().get("steps", [])
	if finished or step_index >= steps.size():
		return {}
	return steps[step_index]


## Text like "Gather wood (4/10)" for the HUD.
func progress_text() -> String:
	var s := current_step()
	if s.is_empty():
		return "Journal complete! Keep exploring."
	var t: String = s.get("title", "")
	match s.get("type"):
		"have_item":
			t += " (%d/%d)" % [min(player.inventory.count_of(s["target"]), int(s["count"])), int(s["count"])]
		"craft":
			var done := 0
			for id in s.get("targets", []):
				if crafted.has(id):
					done += 1
			t += " (%d/%d)" % [done, s.get("targets", []).size()]
		"survive_night":
			if not day_night.is_night():
				t += " (night in %ds)" % int(day_night.seconds_until_night())
	return t


func _process(_delta: float) -> void:
	var s := current_step()
	if s.is_empty():
		return
	match s.get("type"):
		"distance":
			if Vector2(World.cell_of(player.position) - _start_cell).length() >= float(s.get("count", 10)):
				_complete()
		"have_item":
			if player.inventory.count_of(s["target"]) >= int(s.get("count", 1)):
				_complete()
		"craft":
			var all := true
			for id in s.get("targets", []):
				if not crafted.has(id) and not player.inventory.has(id):
					all = false
			if all:
				_complete()
		"shelter":
			if _sheltered:
				_complete()


func _on_crafted(id: String, _n: int) -> void:
	crafted[id] = true


func _on_placed(block_id: String, _cell: Vector2i) -> void:
	var s := current_step()
	match s.get("type"):
		"place":
			if block_id in s.get("targets", []):
				_complete()
		"light":
			if Registry.block(block_id).has("light"):
				_complete()


func _on_broken(block_id: String, _cell: Vector2i) -> void:
	var s := current_step()
	if s.get("type") == "mine_tag" and Registry.has_tag(Registry.block(block_id), s.get("target", "")):
		_complete()


func _on_day(_day: int) -> void:
	var s := current_step()
	if s.get("type") == "survive_night" and _night_seen:
		_complete()


func _complete() -> void:
	var s := current_step()
	Events.toast.emit("Journal: %s - done!" % s.get("title", ""))
	step_index += 1
	crafted.clear()
	var steps: Array = chapter().get("steps", [])
	if step_index >= steps.size():
		Events.chapter_completed.emit(chapter().get("title", ""))
		chapter_index += 1
		step_index = 0
		if chapter().is_empty():
			finished = true
	Events.journal_updated.emit()


func to_save() -> Dictionary:
	return {"chapter": chapter_index, "step": step_index, "finished": finished,
		"night_seen": _night_seen, "start_x": _start_cell.x, "start_y": _start_cell.y}


func from_save(d: Dictionary) -> void:
	chapter_index = int(d.get("chapter", 0))
	step_index = int(d.get("step", 0))
	finished = bool(d.get("finished", false))
	_night_seen = bool(d.get("night_seen", false))
	_start_cell = Vector2i(int(d.get("start_x", 0)), int(d.get("start_y", 0)))
	Events.journal_updated.emit()
