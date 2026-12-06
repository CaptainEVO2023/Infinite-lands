class_name CraftingPanel
extends PanelContainer
## The E/Tab screen: your whole inventory on the left, recipes on the right.
## Click two inventory slots to swap them (that's how you fill your hotbar).

var player: Player
var world: World
var _grid: SlotGrid
var _recipes: VBoxContainer
var _info: Label


func build() -> void:
	theme = UITheme.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(1060, 560)
	var bg := UITheme.get_theme().get_stylebox("panel", "PanelContainer").duplicate()
	bg.bg_color = Color(UITheme.TEAL_DARK, 0.97)
	add_theme_stylebox_override("panel", bg)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 24)
	add_child(hb)

	var left := VBoxContainer.new()
	hb.add_child(left)
	left.add_child(UITheme.heading("BACKPACK", 28))
	left.add_child(UITheme.label("Top row = hotbar. Click a slot, then another, to swap.", 15, Color(UITheme.CREAM, 0.7)))
	_grid = SlotGrid.new()
	_grid.inventory = player.inventory
	_grid.count = Inventory.SIZE
	_grid.columns = 9
	_grid.clickable = true
	_grid.slot_clicked.connect(_on_slot)
	left.add_child(_grid)
	_info = UITheme.label("", 16, UITheme.GOLD)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size.x = 500
	left.add_child(_info)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(right)
	right.add_child(UITheme.heading("CRAFTING", 28))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(440, 440)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	_recipes = VBoxContainer.new()
	_recipes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_recipes)
	right.add_child(UITheme.label("Press E or Tab to close", 14, Color(UITheme.CREAM, 0.6)))

	player.inventory.changed.connect(refresh)
	visibility_changed.connect(refresh)


func refresh() -> void:
	if not visible:
		return
	_grid.queue_redraw()
	for c in _recipes.get_children():
		c.queue_free()
	for recipe in Registry.recipes:
		_recipes.add_child(_recipe_row(recipe))


func _recipe_row(recipe: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var icon := ItemIcon.new()
	icon.item_id = recipe["result"]
	row.add_child(icon)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	var count := int(recipe.get("count", 1))
	text.add_child(UITheme.label(Registry.item_name(recipe["result"]) + (" x%d" % count if count > 1 else ""), 18))
	var needs := []
	var ingredients: Dictionary = recipe.get("ingredients", {})
	for id in ingredients:
		needs.append("%s %d/%d" % [Registry.item_name(id), player.inventory.count_of(id), int(ingredients[id])])
	var have := Crafting.has_ingredients(recipe, player.inventory)
	text.add_child(UITheme.label(", ".join(needs), 14, Color("#9df0b0") if have else Color("#f5a3a3")))
	var station: String = recipe.get("station", "")
	if station != "":
		var near := Crafting.station_ok(recipe, world, player.position)
		text.add_child(UITheme.label(("Near a %s" % Registry.block(station).get("name", station)) + (" - yes" if near else " - go stand next to one"),
			13, Color(UITheme.CREAM, 0.6) if near else Color("#f5c26b")))
	var b := UITheme.button("Craft", func(): Crafting.craft(recipe, player.inventory, world, player.position), 100)
	b.disabled = not Crafting.can_craft(recipe, player.inventory, world, player.position)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(b)
	return row


func _on_slot(i: int) -> void:
	if _grid.picked == -1:
		if player.inventory.get_slot(i) != null:
			_grid.picked = i
			_describe(i)
	else:
		player.inventory.swap(_grid.picked, i)
		_grid.picked = -1
		_info.text = ""
	_grid.queue_redraw()


func _describe(i: int) -> void:
	var s = player.inventory.get_slot(i)
	var it := Registry.item(s["id"])
	var bits := [it.get("name", s["id"])]
	if it.has("food"):
		bits.append("Food: +%d hunger (right-click to eat)" % it["food"])
	if it.has("tool"):
		bits.append("Tool: %s, tier %d" % [it["tool"]["type"], it["tool"]["tier"]])
	if it.has("damage"):
		bits.append("Damage: %d" % it["damage"])
	if it.has("places"):
		bits.append("Right-click to place")
	_info.text = " | ".join(bits)


func close() -> void:
	_grid.picked = -1
	_info.text = ""
	hide()


class ItemIcon extends Control:
	var item_id := ""
	func _ready() -> void:
		custom_minimum_size = Vector2(48, 48)
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(UITheme.TEAL, 0.8))
		Painter.draw_item(self, item_id, Rect2(Vector2(4, 4), size - Vector2(8, 8)))
