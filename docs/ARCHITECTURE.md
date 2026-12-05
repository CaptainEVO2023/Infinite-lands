# INFINITE LANDS — Architecture

How the code is organised, why, and how to grow it without rewriting it.
Engine: **Godot 4.5** (works on 4.4+), language: **GDScript**, renderer:
**Compatibility** (runs on older laptops too).

---

## 1. The big idea: content is data, systems are code

```
data/*.json  ──►  Registry (autoload)  ──►  every system asks the Registry
 (what exists)       (encyclopedia)          (how things behave)
```

* **Data** says *what exists*: blocks, items, recipes, biomes, creatures,
  journal goals. Adding an ore, a recipe or a creature is a JSON edit.
* **Code** says *how things behave*: how breaking works, how creatures
  think, how crafting checks ingredients. Code reads properties from the
  data (`hardness`, `tool`, `tier`, `light`, `solid`, `door`...) instead
  of checking for specific names like `"oak_tree"`.

Rule of thumb: **if you're about to write `if id == "something"`, add a
property to the data instead.**

---

## 2. Folder map

```
project.godot              Settings, input map, autoload list
data/                      ALL game content (JSON)
  blocks.json              Ground and object tiles
  items.json               Inventory items, tools, food
  recipes.json             Crafting recipes (+ optional station)
  biomes.json              World generation rules
  creatures.json           Animals & monsters + spawn rules
  journal.json             Wayfinder's Journal chapters (quests)
autoload/                  Global helpers, always loaded
  registry.gd              Loads data/, gives lookups, validates typos
  events.gd                Signal bus ("radio station")
  game_state.gd            Current world's settings (seed, difficulty...)
  save_system.gd           Save/load worlds to user://worlds/
  settings.gd              Player preferences (volume, fullscreen...)
scenes/                    Tiny scene files that point at scripts
  menus/                   title_screen, main_menu, world_create
  world/game.tscn          The playing scene
scripts/
  world/                   world.gd, world_generator.gd, chunk_layer.gd,
                           painter.gd (draws everything), game.gd
  entities/                player.gd, creature.gd
  systems/                 inventory, crafting, day_night,
                           creature_spawner, journal
  ui/                      ui_theme, logo, menu_background, hud,
                           slot_grid, status_bars, sky_dial,
                           crafting_panel, journal_panel, settings_panel
  menus/                   title_screen, main_menu, world_create
tests/                     smoke_test (headless), screenshots
docs/                      GAME_DESIGN, ARCHITECTURE, LEARNING_GUIDE
```

---

## 3. Autoloads (global singletons)

| Name | Job | Example |
|---|---|---|
| `Registry` | Reads `data/`, assigns each block a small number, offers lookups, warns about typos | `Registry.block("rock")["hardness"]` |
| `Events` | Signal bus so systems don't need to know each other | `Events.block_broken.emit(id, cell)` |
| `GameState` | The world being played: name, seed, difficulty, day length, loaded save | `GameState.diff()["hunger"]` |
| `SaveSystem` | JSON saves in `user://worlds/<name>/world.json` | `SaveSystem.latest_world()` |
| `Settings` | `user://settings.cfg` + applying it | `Settings.show_fps` |

---

## 4. Scene flow

```
Title screen ──any key──► Main menu ──New Game──► World creation ──► Game
                              │                                      ▲
                              └──Continue (latest save)──────────────┘
Game ──Esc──► Pause (Resume / Save / Settings / Save & Quit ► Main menu)
```

`game.gd` is the "stage manager". It builds, in order: World → Creatures
container → Player + Camera → CanvasModulate (darkness) → DayNight →
CreatureSpawner → Journal → HUD → overlay panels. The Game node keeps
running while paused (to hear Esc); everything in the world is set to
`PROCESS_MODE_PAUSABLE`.

---

## 5. The world

### Grid, layers and chunks
* Tile size **32 px**. A *cell* is one tile, addressed by `Vector2i`.
* Each cell has two layers: **ground** (grass, sand, water, floor) and
  **object** (tree, rock, ore, wall, door, campfire...; `0` = empty).
* Cells are grouped in **chunks of 16×16**. Chunk data is two
  `PackedInt32Array`s holding block *numbers* (cheap in memory).
* Chunks within 2 of the player are drawn (`ChunkLayer` nodes, one for
  ground, one for objects). Chunks further than 4 are forgotten and
  regenerated on return.

### Generation (`world_generator.gd`)
Three `FastNoiseLite` maps per cell: **elevation**, **temperature**,
**moisture**. The first biome in `biomes.json` whose ranges contain those
values wins. That biome gives the ground block and a list of `features`
(objects with a per-cell chance). Randomness per cell uses a hash of
`(x, y, seed)`, so the same seed always builds the same world.

### Remembering changes
Every edit goes through `World.set_cell()`, which records it in
`_changes`. Saves store **only the changes**, keyed `"x,y"` with block
*ids* (strings), so renumbering blocks never breaks saves.

### Breaking blocks (`World.hit_cell`)
Uses block data: `hardness` (seconds by hand), `tool` (`axe`/`pickaxe`),
`tier` (minimum tool tier), `drops`. Ground blocks with `hardness` (like
Wooden Floor) can be broken too and turn into their `becomes` block.

### Collision
No physics engine for tiles. Bodies are circles; `World.move_body()`
moves X then Y and refuses a step that would overlap a blocked cell
(sliding along walls). `door: true` blocks creatures but not the player.

### Light
Blocks with `light: <radius in tiles>` get a `PointLight2D`. A
`CanvasModulate` tints the world by time of day; lights shine through it.
`World.light_at(pos)` gives 0..1 brightness, used by Gloomlings (fear) and
the spawner (no spawning in light). Holding a Torch also counts as light.

### Shelter
`World.check_shelter(cell)` flood-fills open cells from the player. If the
fill can't escape within 90 cells **and** touches a door, you're
sheltered.

---

## 6. Gameplay systems

| System | File | Reads from data | Talks via Events |
|---|---|---|---|
| Inventory | `systems/inventory.gd` | `stack` | — (own `changed` signal) |
| Crafting | `systems/crafting.gd` | `recipes.json` (`station`) | `item_crafted`, `toast` |
| Day/Night | `systems/day_night.gd` | day length from GameState | `night_started`, `day_started` |
| Spawner | `systems/creature_spawner.gd` | `creatures.json` `spawn`, biome `creatures` | — |
| Creatures | `entities/creature.gd` | `behaviour`, `speed`, `damage`, `fears_light`... | `creature_defeated` |
| Journal | `systems/journal.gd` | `journal.json` step `type`s | listens to many |
| Player | `entities/player.gd` | item `tool`, `damage`, `food`, `places` | `item_collected`, `block_placed`, `block_broken` |

Journal step types available: `distance`, `have_item`, `craft`, `place`,
`mine_tag`, `shelter`, `light`, `survive_night`. New chapters can mix
these with no code changes; a new *type* is one `match` branch.

---

## 7. Drawing (no image files yet)

`painter.gd` draws every block/item/creature from its `shape`/`icon` name
using circles, lines and polygons. This keeps the project 100% original
and tiny. To move to real art later: add a `"sprite": "res://art/x.png"`
field and teach `Painter` to `draw_texture` when it's present — nothing
else changes.

UI is built in code with one shared `Theme` (`ui_theme.gd`). Change the
colours there to restyle all menus.

---

## 8. How to add things (recipes for growth)

| Want to add... | Do this |
|---|---|
| A new ore | Add a block in `blocks.json` (shape `ore`, `tags: ["ore"]`, `tool`, `tier`, `drops`), an item for its drop, and a `features` entry in a biome |
| A new recipe | One line in `recipes.json` |
| A new placeable block | Block in `blocks.json` + item with `"places": "<block>"` + a recipe |
| A new biome | Entry in `biomes.json` with ranges, `ground`, `features`, `creatures` (order matters!) |
| A new creature | Entry in `creatures.json`; reuse `passive`/`hostile` behaviour; add a `shape` in `Painter.draw_creature` for a new look |
| A new journal chapter | Append to `chapters` in `journal.json` |
| A new crafting station | Block with `"station": true`; recipes use `"station": "<block id>"` |

`Registry._validate()` prints a warning if you reference something that
doesn't exist, so typos are caught at startup.

---

## 9. Planned extensions and where they plug in

| Feature | Plan |
|---|---|
| **Caves / underground** | Add a `depth` layer index to `World` (dictionary of layers). Cave entrance blocks teleport between layers. Each layer has its own generator + biomes list (`"layer": "underground"`). |
| **Smelting & tiers** | Furnace block (`station`), recipes like `raw_iron → iron_ingot` with `"time"`. Iron tools set `tier: 2`. Already supported by `tier` checks. |
| **Farming** | Blocks with `"grows_into"` and `"grow_time"`; a small `GrowthSystem` ticking planted cells (store plant time in `_changes`). |
| **Weather** | `WeatherSystem` node next to DayNight, choosing weather per biome (data: `weather` weights). Particles + modifiers (rain puts out campfires?). |
| **More mobs** | New `behaviour` values (e.g. `"neutral"`, `"tamable"`) as extra branches in `creature.gd`, or split into behaviour components when it grows. |
| **Equipment** | `equip_slot` on items + an Equipment component on Player; `armor` reduces damage. |
| **Quests** | Journal already data-driven; add rewards (`"reward": {"item": n}`) and branching chapters. |
| **Multiplayer** | Keep all world edits going through `World.set_cell()` and all inventory edits through `Inventory` — those become the RPC points. Godot's `MultiplayerSynchronizer` for players/creatures; host-authoritative world. The `_changes` dictionary is already a perfect "world diff" to send to joining players. |
| **Save versioning** | `SaveSystem.SAVE_VERSION`; add a migration function when the format changes. |
| **Controller support** | Add joypad events to existing input actions; UI already uses focus. |

---

## 10. Testing

* `tests/smoke_test.tscn`: headless run that checks data loading, menus,
  world generation, gathering, tool tiers, crafting at stations, shelter
  detection, light, night spawning and save/load.
  `godot --headless --path . res://tests/smoke_test.tscn`
* `tests/screenshots.tscn`: captures each screen to PNG (needs a display).

Run the smoke test before every commit.
