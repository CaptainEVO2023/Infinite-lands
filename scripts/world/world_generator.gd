class_name WorldGenerator
extends RefCounted
## WORLD GENERATOR — invents the land from a single number (the seed).
##
## It uses "noise": smooth random patterns, like clouds. We read three
## noise maps at every tile:
##   elevation   -> sea, shore, land or hills
##   temperature -> snowy or sandy
##   moisture    -> forest or meadow
## Then biomes.json says what ground and objects go where.
## Same seed = same world, every single time. That's why saves are tiny!

var seed_value: int
var _elevation := FastNoiseLite.new()
var _temperature := FastNoiseLite.new()
var _moisture := FastNoiseLite.new()


func _init(p_seed: int) -> void:
	seed_value = p_seed
	_elevation.seed = p_seed
	_elevation.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_elevation.frequency = 0.011
	_elevation.fractal_type = FastNoiseLite.FRACTAL_FBM
	_elevation.fractal_octaves = 4

	_temperature.seed = p_seed + 1013
	_temperature.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_temperature.frequency = 0.0035

	_moisture.seed = p_seed + 7919
	_moisture.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_moisture.frequency = 0.007
	_moisture.fractal_octaves = 2


## Climate numbers for a tile, each roughly between -1 and 1.
func climate_at(cell: Vector2i) -> Dictionary:
	var e := _elevation.get_noise_2d(cell.x, cell.y) * 1.35
	# Gently lift the land around the world's centre so you never start at sea.
	var d := Vector2(cell).length()
	e += clamp(0.35 - d * 0.004, 0.0, 0.35)
	return {
		"elevation": clamp(e, -1.0, 1.0),
		"temperature": clamp(_temperature.get_noise_2d(cell.x, cell.y) * 1.6, -1.0, 1.0),
		"moisture": clamp(_moisture.get_noise_2d(cell.x, cell.y) * 1.5, -1.0, 1.0),
	}


func biome_at(cell: Vector2i) -> Dictionary:
	var c := climate_at(cell)
	for biome in Registry.biomes:
		if _in_range(biome, "elevation", c["elevation"]) \
				and _in_range(biome, "temperature", c["temperature"]) \
				and _in_range(biome, "moisture", c["moisture"]):
			return biome
	return Registry.biomes.back() if not Registry.biomes.is_empty() else {}


func _in_range(biome: Dictionary, key: String, value: float) -> bool:
	if not biome.has(key):
		return true
	var r: Array = biome[key]
	return value >= float(r[0]) and value < float(r[1])


## Returns [ground_num, object_num] for one tile.
func generate_cell(cell: Vector2i) -> Array:
	var biome := biome_at(cell)
	var ground := Registry.block_num(biome.get("ground", "grass"))
	var obj := 0
	var roll := cell_random(cell, 1)
	var total := 0.0
	for feature in biome.get("features", []):
		total += float(feature.get("chance", 0.0))
		if roll < total:
			obj = Registry.block_num(feature.get("block", ""))
			break
	return [ground, obj]


## A random number 0..1 that is always the same for the same tile and seed.
func cell_random(cell: Vector2i, salt: int = 0) -> float:
	var h := hash(Vector3i(cell.x, cell.y, seed_value + salt * 7477))
	return float(h & 0xFFFFFF) / float(0x1000000)


## Finds a nice open grassy place near the middle to start.
func find_spawn() -> Vector2i:
	for radius in range(0, 400, 3):
		for i in range(max(1, radius * 2)):
			var angle := TAU * float(i) / float(max(1, radius * 2))
			var cell := Vector2i(roundi(cos(angle) * radius), roundi(sin(angle) * radius))
			var biome := biome_at(cell)
			if biome.get("ground", "") != "grass":
				continue
			var ok := true
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					var g := generate_cell(cell + Vector2i(dx, dy))
					var gb := Registry.block_by_num(g[0])
					if g[1] != 0 or gb.get("solid", false):
						ok = false
			if ok:
				return cell
	return Vector2i.ZERO
