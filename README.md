# INFINITE LANDS

**Explore. Discover. Survive.**

An original open-world survival and crafting adventure, built with
Godot 4 and GDScript as a father-and-son project.

![Title screen](docs/screenshots/01_title.png)

## Play it

1. Install [Godot 4.5](https://godotengine.org/download) (standard
   version, not .NET). Godot 4.4 or newer should work.
2. In Godot, choose **Import**, select this folder's `project.godot`.
3. Press **F5**.

| Action | Key |
|---|---|
| Move | WASD / arrows |
| Gather, mine, attack | Hold left mouse |
| Place block / eat | Right mouse |
| Hotbar | 1–9 / mouse wheel |
| Crafting & backpack | E or Tab |
| Wayfinder's Journal | J |
| Pause / save | Esc |

## Chapter 1: Survive the First Night

Wake up in the Sunny Meadow, chop trees, gather stone, build a Workbench,
craft stone tools, find your first ore, build a shelter with a door, light
a campfire and survive the Gloom until dawn.

| Day | Night |
|---|---|
| ![Day](docs/screenshots/04_day.png) | ![Night](docs/screenshots/06_night.png) |

![Crafting](docs/screenshots/07_crafting.png)

## What's in v0.1

* Title screen with an original logo, main menu (New Game / Continue /
  Settings / Quit), world creation (name, seed, difficulty, day length,
  starting kit), settings (volume, fullscreen, VSync, FPS, UI size).
* Endless procedurally generated world with 7 biomes, trees, rocks,
  berry bushes and coal, copper, iron, gold and Skystone seams.
* Gathering with tool types and tiers, crafting with stations, building
  walls, doors, floors, campfires and torches.
* Day/night cycle with real lighting; Gloomlings hunt in the dark and
  fear light; Puffhares roam by day.
* Health, hunger, food and cooking.
* Wayfinder's Journal guiding the first night.
* Saving and loading worlds (autosaves every 2 minutes and at dawn).

## Docs

* [Game Design Document](docs/GAME_DESIGN.md): the vision, identity and roadmap
* [Architecture](docs/ARCHITECTURE.md): how the code fits together and how to extend it
* [Learning Guide](docs/LEARNING_GUIDE.md): programming ideas explained simply, with challenges

## Tests

```
godot --headless --path . res://tests/smoke_test.tscn
```

## Add your own stuff

Almost all content lives in `data/*.json`. Add a recipe, ore, biome or
creature there, no code required. See the Learning Guide.
