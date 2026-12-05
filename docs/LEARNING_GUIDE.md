# INFINITE LANDS — Learning Guide

A guide for building and changing Infinite Lands together. Each part
explains one idea in plain words, shows where it lives in the game, and
ends with **challenges** you can try. Stars show how hard they are:

⭐ easy (change a number) · ⭐⭐ medium (copy and edit) · ⭐⭐⭐ tricky (write some code)

**Golden rule:** before changing anything, make a copy (or commit in git).
If something breaks, the Output panel at the bottom of Godot will tell you
which file and line. Breaking things is part of learning!

---

## Getting started

1. Install **Godot 4.5** (free) from godotengine.org. The normal version,
   not ".NET".
2. Open Godot → **Import** → pick the `project.godot` file in this folder.
3. Press **F5** (or the ▶ Play button) to play.
4. Controls: **WASD** walk · **hold left-click** to chop/mine/attack ·
   **right-click** to place or eat · **1–9** pick hotbar slot ·
   **E** crafting · **J** journal · **Esc** pause.

---

## Part 1: Data — the game's recipe book

**The idea:** Most of what's *in* the game isn't code at all. It's lists
written in a format called **JSON**. JSON is just labels and values:

```json
"rock": { "name": "Rock", "hardness": 4.0, "drops": [ { "item": "stone", "min": 2, "max": 3 } ] }
```

That says: a thing called `rock`, its name is "Rock", it takes 4 seconds
to break by hand, and it drops 2 or 3 stone.

**Where:** the `data/` folder. Open the files in Godot (double-click) or
any text editor.

**Watch out:** JSON is fussy. Every `{` needs a `}`, items in a list need
commas between them, and the last item must **not** have a comma after
it. If the game shows a red error saying "not valid JSON", look for a
missing or extra comma.

### Challenges
* ⭐ Make trees drop **10 wood** instead of 2–4 (`blocks.json` → `oak_tree` → `drops`).
* ⭐ Make the Workbench cost only 2 wood (`recipes.json`).
* ⭐ Berries are pretty filling. Change `"food": 3` to `"food": 10` in `items.json`.
* ⭐⭐ Make rocks sometimes drop coal: add `{ "item": "coal", "min": 1, "max": 1, "chance": 0.3 }` to the rock's `drops`.
* ⭐⭐ Invent a recipe: "Stone Floor" — hint: copy the `wooden_floor` block, item and recipe and change the names and colours.

---

## Part 2: Variables — boxes with labels

**The idea:** A **variable** is a labelled box that holds a value. The
value can change while the game runs.

```gdscript
var health := 20        # a box called "health" holding the number 20
health -= 2             # take 2 away; now it holds 18
```

`const` is a box that never changes: `const SPEED := 120.0`.

**Where:** top of `scripts/entities/player.gd`.

### Challenges
* ⭐ Make the Wayfinder faster: change `SPEED` from `120.0` to `200.0`.
* ⭐ Make your arms longer: change `REACH` from `3.6` to `6.0`.
* ⭐ Give yourself 20 hearts: `MAX_HEALTH := 40`. (Each heart is 2 points. Does the HUD still look right? See Part 8.)

---

## Part 3: Functions — instructions with a name

**The idea:** A **function** is a set of steps with a name, so you can run
all the steps by saying the name. Like a recipe card called "make toast".

```gdscript
func take_damage(amount: int) -> void:
	health -= amount
	if health <= 0:
		_die()
```

`amount` is an **input** (a "parameter"). `-> void` means it gives nothing
back. Some functions give an answer back with `return`.

**Where:** `player.gd` has `take_damage`, `_die`, `_use_item`...

### Challenges
* ⭐⭐ When you faint, you respawn with full health. Find `_die()` and make
  you respawn with only half health.
* ⭐⭐ Find `_use_item()`. Add a toast (a pop-up message) that says
  "Placed it!" whenever you place a block. Hint: look how other lines use
  `Events.toast.emit("...")`.

---

## Part 4: If / else — making decisions

**The idea:** Games constantly ask questions: *Is it night? Is the player
close? Do I have enough wood?* `if` runs code only when the answer is yes.

```gdscript
if day_night.is_night():
	spawn_gloomlings()
else:
	spawn_puffhares()
```

**Where:** `scripts/systems/creature_spawner.gd`, `_try_spawn()`.

### Challenges
* ⭐ Gloomlings only appear at night. In `creatures.json`, change the
  gloomling's `"time": "night"` to `"any"`. Scary!
* ⭐⭐ In `creature.gd`, Gloomlings back away from light when
  `light > 0.02`. What happens if you change it to `0.5`?

---

## Part 5: Loops — doing things many times

**The idea:** A **loop** repeats steps. `for i in 10:` runs ten times,
with `i` counting 0, 1, 2 ... 9.

```gdscript
for i in 10:
	draw_heart(i)      # draws 10 hearts in a row
```

**Where:** `scripts/ui/status_bars.gd` draws the hearts with a loop.
`scripts/world/chunk_layer.gd` draws 256 tiles with two loops (one inside
the other: rows and columns).

### Challenges
* ⭐ In `status_bars.gd`, change `28` (the gap between hearts) to `34`.
* ⭐⭐ The title screen has 60 twinkling stars (`menu_background.gd`,
  `for i in 60:`). Make it 300!

---

## Part 6: Noise — how the world invents itself

**The idea:** Real randomness looks like TV static. **Noise** is a
*smooth* kind of random, like clouds or hills. The game reads three noise
maps (height, temperature, wetness) at every tile and picks a biome.
The **seed** is the starting number for the noise. Same seed = same
world, always.

**Where:** `scripts/world/world_generator.gd` and `data/biomes.json`.

### Challenges
* ⭐ Make the world a giant forest: in `biomes.json`, change the forest's
  oak tree `"chance": 0.20` to `0.6`.
* ⭐ Make lots of diamonds... er, **Skystone**: raise `skystone_ore`'s chance in the hills.
* ⭐⭐ Make islands: in `world_generator.gd`, change `_elevation.frequency`
  from `0.011` to `0.03`. What changes? Why?
* ⭐⭐ Create a new biome "Mushroom Marsh" with wet ground (moisture above
  0.6). Put it **before** forest in the list. Why does the order matter?
* ⭐⭐⭐ Add a new block "Mushroom" with shape `bush`, a red accent colour,
  and scatter it in your marsh.

---

## Part 7: Signals — the radio station

**The idea:** When something happens (a tree is chopped), the code
**emits a signal** — like shouting news on a radio. Other parts of the
game **listen** and react. The chopper doesn't need to know who's
listening!

```gdscript
Events.block_broken.emit("oak_tree", cell)     # shout
Events.block_broken.connect(_on_block_broken)  # listen
```

**Where:** all signals are listed in `autoload/events.gd`. The journal
(`journal.gd`) is a great example of a listener.

### Challenges
* ⭐⭐ In `journal.gd` `_ready()`, add a listener that shows a toast every
  time you defeat a creature: connect to `Events.creature_defeated`.
* ⭐⭐⭐ Count how many trees you've chopped and show it in the toast:
  "Trees chopped: 7".

---

## Part 8: Drawing with code

**The idea:** There are no pictures in the game yet! Everything is drawn
with circles, rectangles, lines and shapes, using commands like
`draw_circle(position, radius, colour)`. Positions are `Vector2(x, y)`:
x goes right, y goes **down**.

**Where:** `scripts/world/painter.gd` (blocks, items, creatures),
`player.gd` `_draw()` (the Wayfinder), `ui/logo.gd` (the logo).

### Challenges
* ⭐ Change the Wayfinder's cloak colour: in `player.gd` `_draw()`, change
  `Color("#2f8f8a")`. Try `"#c0392b"` (red) or `"#8e44ad"` (purple).
* ⭐ Recolour Gloomlings in `creatures.json` (`color` and `accent`).
* ⭐⭐ Give the Wayfinder a hat: in `_draw()`, after the hair, add
  `draw_rect(Rect2(-7, -16 + bob, 14, 4), Color("#5a3c22"))`.
* ⭐⭐⭐ Design your own creature shape in `Painter.draw_creature` and make a
  new passive creature in `creatures.json` that uses it.

---

## Part 9: The game loop — 60 times a second

**The idea:** Games are like flip-books. About 60 times every second,
Godot calls `_process(delta)` on every node. `delta` is how much time
passed since last time (about 0.016 seconds). Multiplying speeds by
`delta` makes the game run the same speed on fast and slow computers.

**Where:** `player.gd` `_process()`, `day_night.gd` `_process()`.

### Challenges
* ⭐ Make days super short so you can test nights: choose "Short" on the
  world screen, or in `game_state.gd` change `"short"`'s seconds to `60.0`.
* ⭐⭐ Make hunger drop twice as fast: in `player.gd` `_survival()`,
  change `30.0` to `15.0`.

---

## Part 10: Big projects to build together

Pick one when you're ready. Each one teaches something new.

1. ⭐⭐ **A second journal chapter** "Home Sweet Home": build a floor,
   craft 10 walls, place 3 torches. (Only `journal.json`!)
2. ⭐⭐ **Iron tools**: add `iron_ingot`, a Furnace block (station), a recipe
   `raw_iron + coal → iron_ingot` at the furnace, and an Iron Pickaxe with
   `"tier": 2` that can mine gold.
3. ⭐⭐⭐ **Saplings**: oak trees sometimes drop a Sapling that you can plant,
   and after a while it grows into a tree.
4. ⭐⭐⭐ **Sound effects**: add an `AudioStreamPlayer` and play a "chop"
   sound when a block breaks (listen to `Events.block_broken`).
5. ⭐⭐⭐ **A friendly mob**: a creature that follows you if you're holding
   berries.

---

## Glossary

| Word | Meaning |
|---|---|
| Node | A building block in Godot. Everything in a game is made of nodes. |
| Scene | A saved group of nodes (a menu, the game world...). |
| Script | Code attached to a node to give it behaviour. |
| Autoload | A script that is always running, reachable from anywhere by name. |
| Signal | A message one part of the game sends; others can listen. |
| JSON | A simple text format for lists and labels. |
| Seed | The number that decides how a random world is made. |
| Chunk | A 16×16 square of tiles, loaded and drawn together. |
| Vector2 | A pair of numbers (x, y) for positions and directions. |
| delta | Time since the last frame, in seconds. |
