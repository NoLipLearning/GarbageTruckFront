# CLAUDE.md: working rules for this repo

## What this is
A Godot 4 co-op garbage-truck simulator. Design lives in `docs/`. Read
`docs/ROADMAP.md` first and work on the lowest unfinished milestone only.

## Stack (do not change without a written decision in docs/DECISIONS.md)
- Godot 4.6+ stable, Jolt physics (the 4.6 default), Forward+ renderer.
- GDScript with static typing everywhere (`var speed: float`). C++ GDExtension only
  after a profiler capture proves GDScript is the bottleneck.
- Tests: GUT (Godot Unit Test) run headless in CI.
- Tools (city pipeline): Python 3.12 in `tools/`, with `pytest`.
- Networking: Godot high-level multiplayer. ENet for dev/LAN, Steam (GodotSteam)
  peer for release. Same game code for both.

## Layout
```
game/                 Godot project (project.godot lives here)
  autoload/           Singletons: Net, Session, Economy, Save
  vehicles/           Truck scenes + shared VehicleCore
  pickup/             Bins, bags, dumpsters, pickup interactions
  world/              Chunk streaming, generated city data loaders
  sites/              Transfer station, landfill, depot, scale house
  characters/         Player controller, crew characters
  ui/
  tests/              GUT tests mirror the folders above
tools/citygen/        OSM + elevation -> baked chunk data
docs/
```

## Rules
1. Every gameplay rule (pay, weights, times) is data in `game/data/*.tres` or JSON,
   never a magic number in code.
2. Every networked object declares its authority model in a comment at the top of
   the script: `# NET: server-auth` / `# NET: owner-auth (driver)` / `# NET: local-only`.
3. A task is done only when its acceptance checks in ROADMAP.md pass and the GUT
   suite passes headless: `godot --headless -s addons/gut/gut_cmdln.gd -gexit`.
4. Keep scenes text (`.tscn`/`.tres`) so diffs are reviewable. No binary scenes.
5. Placeholder art is fine. Never block gameplay work on art.
6. Characters based on real creators: use only the original designs in
   `docs/CHARACTERS.md`. Do not use a real person's name, voice or likeness without
   written permission recorded in docs/DECISIONS.md.
7. Music: public-domain tunes only (pre-1929) or original compositions.
8. Map data from OpenStreetMap must keep the ODbL attribution in credits.
