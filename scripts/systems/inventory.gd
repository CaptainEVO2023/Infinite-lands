class_name Inventory
extends RefCounted
## INVENTORY — a list of slots. Each slot holds one kind of item and a count.
## The first 9 slots are the hotbar you see at the bottom of the screen.

signal changed

const SIZE := 27
const HOTBAR := 9

var slots: Array = []   # each is {"id": String, "count": int} or null


func _init() -> void:
	slots.resize(SIZE)


## Adds items. Returns how many did NOT fit (0 means everything fit).
func add(id: String, count: int) -> int:
	var max_stack := Registry.stack_size(id)
	# First top up stacks we already have...
	for i in SIZE:
		var s = slots[i]
		if s != null and s["id"] == id and s["count"] < max_stack:
			var room: int = max_stack - s["count"]
			var put: int = min(room, count)
			s["count"] += put
			count -= put
			if count == 0:
				break
	# ...then use empty slots.
	for i in SIZE:
		if count == 0:
			break
		if slots[i] == null:
			var put: int = min(max_stack, count)
			slots[i] = {"id": id, "count": put}
			count -= put
	changed.emit()
	return count


func count_of(id: String) -> int:
	var total := 0
	for s in slots:
		if s != null and s["id"] == id:
			total += s["count"]
	return total


func has(id: String, count: int = 1) -> bool:
	return count_of(id) >= count


## Takes items away. Returns false (and takes nothing) if you don't have enough.
func remove(id: String, count: int) -> bool:
	if not has(id, count):
		return false
	for i in range(SIZE - 1, -1, -1):
		var s = slots[i]
		if s != null and s["id"] == id:
			var take: int = min(s["count"], count)
			s["count"] -= take
			count -= take
			if s["count"] <= 0:
				slots[i] = null
			if count == 0:
				break
	changed.emit()
	return true


func remove_from_slot(index: int, count: int = 1) -> void:
	var s = slots[index]
	if s == null:
		return
	s["count"] -= count
	if s["count"] <= 0:
		slots[index] = null
	changed.emit()


func swap(a: int, b: int) -> void:
	var tmp = slots[a]
	slots[a] = slots[b]
	slots[b] = tmp
	changed.emit()


func get_slot(index: int):
	return slots[index]


func to_save() -> Array:
	return slots.duplicate(true)


func from_save(data: Array) -> void:
	slots.clear()
	slots.resize(SIZE)
	for i in min(data.size(), SIZE):
		var s = data[i]
		if s is Dictionary and Registry.items.has(s.get("id", "")):
			slots[i] = {"id": s["id"], "count": int(s.get("count", 1))}
	changed.emit()
