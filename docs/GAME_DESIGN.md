# INFINITE LANDS — Game Design Document

**Explore. Discover. Survive.**

Version 0.1 (First Playable) · Engine: Godot 4 · Language: GDScript

---

## 1. Identity

| | |
|---|---|
| **Title** | INFINITE LANDS |
| **Subtitle** | Explore. Discover. Survive. |
| **Genre** | Open-world survival and crafting adventure |
| **Camera** | Top-down, slightly tilted "storybook map" view |
| **Players** | Single player first; architecture ready for co-op later |
| **Tone** | Hopeful wonder by day, quiet tension by night |

### The pitch

You wake on the shore of a land that never ends. Every hill hides another,
every forest holds something new, and somewhere under your feet are glowing
seams of copper, iron, gold and rarer things still. By day the world is
bright, generous and full of discovery. When the sun sets, the **Gloom**
rolls in from the edges of the map, and the creatures that live in it come
looking for anyone without a fire and a roof.

### What makes Infinite Lands its own game

Infinite Lands sits in the sandbox survival genre, but it is deliberately not
a copy of any existing game. These are our identity pillars:

1. **The Gloom.** Night is not just "darker". It is a living fog that spreads
   from the shadows. Light pushes it back. (v0.1 shows the Gloom as a deep
   indigo darkness; the drifting fog effect comes with the weather phase.) Shelter and fire are the player's
   answer to it, which makes building feel meaningful from the first minute.
2. **Storybook top-down world.** Instead of a first-person block world, we
   use a hand-painted, top-down map look: soft colours, gentle outlines,
   readable shapes. Easy to read for kids, pleasant for adults.
3. **Wayfinder's Journal.** Progress is guided by a journal of goals
   ("chapters") rather than a hard tutorial. The first chapter is
   *Survive the First Night*.
4. **Everything is data.** Blocks, items, recipes, creatures, biomes and
   journal goals live in simple JSON files. Adding a new ore or creature is
   editing a text file, not rewriting code. This is the engine of the
   father-and-son learning goal.

### Original names (our world's vocabulary)

| Thing | Infinite Lands name |
|---|---|
| The night fog | **The Gloom** |
| Night creatures | **Gloomlings** (shadow blobs with glowing eyes) |
| Friendly critter | **Puffhare** (round, fluffy, hops away) |
| Crafting table | **Workbench** |
| Starting zone | **Driftwood Shore** |
| Progress log | **Wayfinder's Journal** |
| Rare gem | **Skystone** (our "diamond" tier) |

---

## 2. Visual identity

* **Logo:** the words INFINITE LANDS in bold, outlined letters over a
  horizon of layered hills, with a rising sun and a looping "∞" trail
  drawn as a path winding toward the horizon. The loop says "endless",
  the path says "journey", the sun says "hope".
* **Palette:** sunrise orange and gold (adventure), deep teal and forest
  green (nature), indigo and violet (the Gloom).
* **UI:** rounded dark-teal panels with gold accents. Large, readable text.
* **Art for v0.1** is drawn in code (shapes and colours) so we have no
  copyrighted assets and can restyle anything later by swapping in
  sprites.

---

## 3. Core loop

```
Explore → Gather → Craft → Build → Survive → (new day) → Explore further
```

* **Explore:** walk the procedurally generated world, find biomes and
  resources.
* **Gather:** hit trees, rocks, ore and bushes to collect materials.
* **Craft:** turn materials into tools, stations and building pieces.
* **Build:** place walls, floors, doors, campfires and torches.
* **Survive:** keep health and hunger up, stay in the light at night.

---

## 4. First Playable: "Survive the First Night"

The first chapter of the Wayfinder's Journal. Each step unlocks the next.

| # | Journal goal | How it's completed |
|---|---|---|
| 1 | Look around | Walk a short distance from where you woke |
| 2 | Gather wood | Collect 10 Wood (hit trees) |
| 3 | Gather stone | Collect 6 Stone (hit rocks) |
| 4 | Make a Workbench | Craft and place a Workbench |
| 5 | Craft tools | Craft a Stone Axe and a Stone Pickaxe |
| 6 | Discover a resource | Mine any ore (coal or copper near the surface) |
| 7 | Build a shelter | Stand inside a fully walled area with a door |
| 8 | Light the dark | Place a Campfire or Torch |
| 9 | Survive the night | Be alive when the sun rises |

### Day/night timing (default "Normal" day length)

* A full day lasts **10 minutes**: ~6 min day, ~1 min dusk, ~2.5 min
  night, ~0.5 min dawn. The player starts in the morning.
* At dusk, the screen warms to orange, then cools to indigo.
* At night, Gloomlings spawn in darkness **away from light sources** and
  move toward the player. Light within a few tiles makes them flee.
* Walls block Gloomlings. A closed shelter with a light inside is safe.

### Survival stats

* **Health** (10 hearts). Gloomlings deal damage on contact. Regenerates
  slowly when hunger is above half.
* **Hunger** drains slowly. Eat berries (from Berry Bushes) or cooked meat
  (Puffhare meat cooked at a Campfire). At zero hunger, health drains.
* Dying respawns you at the start point, keeping the world but dropping
  nothing (v0.1 is forgiving; harder rules can be a difficulty option).

### Difficulty (chosen on World Creation)

| Setting | Effect |
|---|---|
| Peaceful | No Gloomlings, no hunger drain |
| Explorer (default) | Normal Gloomlings, slow hunger |
| Survivor | More Gloomlings, faster hunger, more damage |

---

## 5. Content in v0.1

### Ground / terrain
Grass, Sand, Water (impassable), Dirt, Stone Floor, Snow (rare cold patches).

### World objects (breakable)
| Object | Drops | Tool | Notes |
|---|---|---|---|
| Oak Tree | Wood ×2–4, sometimes Berries | Axe (hand works slowly) | Forests, meadows |
| Frostpine | Wood ×3–4 | Axe | Frostpine Woods (snow) |
| Rock | Stone ×2 | Pickaxe (hand works slowly) | Everywhere |
| Coal Seam | Coal ×2 | Pickaxe tier 1 | Near rocky ground |
| Copper Seam | Raw Copper | Pickaxe tier 1 | Hills |
| Iron Seam | Raw Iron | Pickaxe tier 2 | Deeper hills (future tier) |
| Gold Seam | Raw Gold | Pickaxe tier 3 | Rare |
| Skystone Seam | Skystone | Pickaxe tier 3 | Very rare |
| Berry Bush | Berries ×2 | Hand | Food |

### Craftable (v0.1 recipes)
Workbench, Stone Axe, Stone Pickaxe, Wooden Wall, Wooden Door, Wooden
Floor, Campfire, Torch, Cooked Meat. (Iron/gold tiers are defined in data
but locked behind future smelting.)

### Creatures
* **Puffhare** (passive): wanders, flees when hit, drops Raw Meat.
* **Gloomling** (hostile, night only): chases the player, fears light,
  fades away at sunrise, sometimes drops a Gloom Shard (a future crafting
  material).

---

## 6. Controls (keyboard + mouse)

| Action | Key |
|---|---|
| Move | WASD / arrow keys |
| Hit / gather / attack | Left mouse (hold) |
| Place block / use item / eat | Right mouse |
| Select hotbar slot | 1–9 or mouse wheel |
| Crafting & inventory | E or Tab |
| Journal | J |
| Pause menu (save, settings, quit) | Esc |

Controller support is a planned addition (input map already uses actions,
so adding pads is a settings change).

---

## 7. Menus and screens

1. **Title screen:** animated logo over a slowly drifting landscape, sun
   rising, "Press any key".
2. **Main menu:** New Game, Continue (enabled when a save exists),
   Settings, Quit.
3. **World creation:** World name, Seed (type one or roll random),
   Difficulty, Day length (Short 6 min / Normal 10 min / Long 16 min),
   Starting kit (none / basic).
4. **Settings:** Master volume, Fullscreen, VSync, Show FPS, UI scale.
   Saved between sessions.
5. **In-game HUD:** hearts, hunger, hotbar, clock/sun indicator, current
   journal goal.
6. **Pause menu:** Resume, Save, Settings, Save & Quit to menu.

---

## 8. Long-term roadmap

Each phase must be playable before the next one starts.

| Phase | Theme | Highlights |
|---|---|---|
| **0.1** (now) | First Night | Menus, world gen, gathering, crafting, building, day/night, Gloomlings, save/load |
| 0.2 | Home | Chests, more building pieces, farming plots, saplings regrow forests |
| 0.3 | Below | Cave entrances leading to underground layers, iron & smelting (Furnace), lanterns |
| 0.4 | Wild | More biomes (Desert, Frost Peaks, Marsh), more wildlife, friendly & hostile mobs by biome |
| 0.5 | Skies | Weather (rain, snow, storms), temperature, seasons |
| 0.6 | Wayfinder | Journal chapters as quests, landmarks, maps, exploration rewards |
| 0.7 | Mastery | Gold & Skystone tiers, equipment upgrades, armour |
| 1.0 | Together | Co-op multiplayer, polish, sound & music, real sprite art |

### Features the architecture already plans for
Multiple biomes · procedural generation · trees, plants, wildlife · friendly
and hostile mobs · caves (as additional world layers) · coal, copper, iron,
gold, Skystone · tool tiers · crafting stations · farming · building ·
day/night · weather · quests · save/load · multiplayer (see
ARCHITECTURE.md §9).

---

## 9. Design rules we keep

* **Original first.** We are inspired by the genre, never copying a
  specific game's names, art, music or levels.
* **Readable over realistic.** A kid should understand any object at a
  glance.
* **Fair nights.** The player always has a way to be safe if they used the
  day well.
* **Data, not code, for content.**
* **Small steps.** Every change keeps the game playable.
