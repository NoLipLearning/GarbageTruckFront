# Technical architecture

## Engine choice: Godot 4.6+ (decision D-001)
| Option | For | Against |
|---|---|---|
| **Godot 4.6+** | All scenes/resources are text, so Claude Code can read, write and diff everything; headless CLI for tests and exports; Jolt physics is the default 3D engine in 4.6; free, no royalties; GodotSteam exists | Smaller asset store; large open worlds need our own streaming; renderer less photoreal than UE5 |
| Unreal Engine 5 | Best visuals, Chaos vehicles, World Partition for huge maps, replication built in | Blueprints and maps are binary (Claude Code can't edit them well); C++ compile loops are slow; 5% royalty over $1M |
| Unity 6 | Big ecosystem, DOTS for scale, Netcode for GameObjects | Scenes are YAML but noisy; licensing history; editor needed for much work |

Godot wins because **Claude Code is the main builder**: every file is text and
every check can run headless. Revisit only if the vertical slice cannot hit
performance targets (see D-002 trigger in DECISIONS.md).

## Project shape
- `game/` Godot project, GDScript with static types.
- `tools/citygen/` Python pipeline, offline. Output is committed only as small
  test chunks; full city builds go to Git LFS or a release artifact.
- CI: GitHub Actions runs `pytest tools/`, GUT headless, and a headless Linux
  export on every push.

## Networking (decision D-003)
- Godot high-level multiplayer (`MultiplayerAPI`, `MultiplayerSpawner`,
  `MultiplayerSynchronizer`, RPCs).
- Transport: `ENetMultiplayerPeer` for dev and LAN; `SteamMultiplayerPeer`
  (GodotSteam) for release with lobbies and invites. Game code never knows which.
- Topology: **listen server** (host plays). Max 4 players.
- Authority model:
  - `server-auth`: economy, routes, stop state, scale house, save data, spawning.
  - `owner-auth (driver)`: each truck's physics is simulated by the peer in the
    driver seat; others interpolate with a 100 ms buffer. No input lag for the
    driver, which matters most in a driving game. Server sanity-checks speed and
    teleports.
  - Containers: authority hands over to the peer that grabs it; returns to server
    when it sleeps. **The server alone decides "container in hopper"** and applies
    mass/volume once; clients only predict the visual.
  - Step riders have **no physics while riding**: they attach to a seat slot on
    the truck and get physics back on step-off.
  - Arm/tipper hydraulics follow the truck's authority.
- Bandwidth budget: <= 64 kbit/s per client at 4 players. Sleeping bodies send
  nothing. Truck state at 30 Hz, containers at 15 Hz when awake.
- Late join: server sends a snapshot of awake objects + stop state per chunk.

## Vehicle physics (decision D-004)
- Physics tick 120 Hz (heavy trucks on stiff springs jitter at 60 Hz).
- Custom raycast-suspension vehicle on a `RigidBody3D` (not `VehicleBody3D`):
  per-wheel spring/damper, Pacejka-lite tire curve, engine torque curve, auto
  gearbox, differential, air brake model.
- Mass changes at runtime with load; centre of mass shifts with body fill level
  and arm position. That's the core "weight you feel" pillar.
- Hydraulics: one `HydraulicSystem` component with flow limited by engine RPM;
  arms, tippers, packer blades and forks are `HydraulicActuator`s driven by it.
- Tuning data per truck in `game/data/trucks/*.tres`.

## Garbage simulation
- Containers: `RigidBody3D` with simple convex collision, sleeping enabled,
  pooled. Hard cap of awake bodies per chunk (default 64).
- Contents are **abstract** (mass, volume, stream: trash/recycle/organic/bulky).
  Dumping into a hopper plays a particle/mesh "spill" and moves numbers.
- Body fill: volume in yd³ + compaction factor from packer cycles.
- Litter: split bags spawn a few pickup-able debris meshes.

## Landfill heightfield (the "dirt" system)
- Working face is a 128x128 m grid at 0.5 m resolution (256x256), stored as
  **integer** height (mm) + material per cell, so peers can compare by hash.
- Tipping adds material in a cone; a cellular-automata slump step runs at 10 Hz
  enforcing angle of repose; dozer blade and compactor drum write into the grid.
- Mesh regen per 16x16 tile only when dirty. Runs on server, height deltas
  replicated compressed per dirty tile.
- GDScript first; this is the most likely place for a C++ GDExtension later.

## City pipeline (`tools/citygen`)
1. **Input**: OSM extract (`.osm.pbf`, via Geofabrik/Overpass) + DEM tile (USGS
   3DEP or similar public data).
2. **Parse** with `osmium`/`pyrosm`: roads (class, lanes, width), buildings
   (footprint, levels, use), land use, addresses.
3. **Rename** streets with a fictional name generator (keep layout, drop real names).
4. **Bake** per 256 m chunk: road mesh strips with curbs and sidewalks, building
   shells (extruded footprints + facade kit IDs), props spawn lists, nav lanes for
   traffic, and **service points** (address -> curb position, container types,
   collection day).
5. **Output**: `chunk_x_y.res` + `chunk_x_y.json` metadata, and a `city.json`
   index. Godot loads them via `world/ChunkStreamer`.
- Tests: pytest on tiny fixture extracts (one block), checking road counts,
  service points per building, deterministic output.
- License: OSM is ODbL. Credits screen carries attribution.

## World streaming
- 256 m chunks, load radius 2 (5x5) around each player, unload with hysteresis.
- Server keeps union of all players' radii loaded for physics.
- Large world coordinates: start with a **floating origin** re-centre at 2 km
  (works with standard Godot builds). Switch to a double-precision build only if
  needed.
- LOD: building shells have 3 LODs + impostors past 600 m; HLOD per chunk.

## Performance targets
- 1080p60 Medium on GTX 1660 / RX 5600, 16 GB RAM.
- 4 players, 4 trucks, 64 awake containers, 40 traffic cars within 300 m.
- Chunk load under 50 ms on the main thread (rest threaded).

## Saves
- Server-side JSON save: company, money, trucks, contracts, landfill heightfield
  (compressed), per-address stop history. Versioned with migrations.

## Assets
- Placeholder: Kenney/CC0 kits and primitives.
- Truck and character models: outsource or generate drafts (Meshy) then clean up.
- Audio: engine loops, hydraulics, beepers (CC0 / recorded), voices (see
  CHARACTERS.md).
