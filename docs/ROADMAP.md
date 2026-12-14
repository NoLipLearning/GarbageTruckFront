# Roadmap for Claude Code

Work top to bottom. A milestone is done only when every acceptance check passes.
Each task should fit in one Claude Code session (about one PR).

## M0. Foundation
- [ ] M0.1 Create `game/` Godot 4.6 project, Forward+, Jolt, folder layout from CLAUDE.md.
- [ ] M0.2 Add GUT addon, one passing sample test, headless runner script `scripts/test.sh`.
- [ ] M0.3 GitHub Actions: setup Godot headless, run GUT, run `pytest tools/`, export Linux build artifact.
- [ ] M0.4 `docs/DECISIONS.md` with D-001..D-004 from TECH_ARCHITECTURE.md.
**Accept:** CI green on a PR; `scripts/test.sh` exits 0 locally.

## M1. One truck that feels heavy (gray-box)
- [ ] M1.1 `VehicleCore`: raycast suspension, tire curve, engine + auto gearbox, air brakes.
- [ ] M1.2 Gray-box test track: flat, 8% hill, tight cul-de-sac, speed bumps.
- [ ] M1.3 Rear loader scene: cab, body, hopper, tipper. Chase + cab camera.
- [ ] M1.4 Runtime mass/COM from load (debug slider 0-12 t).
- [ ] M1.5 `HydraulicSystem` + packer blade cycle tied to RPM.
**Accept:** GUT tests: stopping distance from 50 km/h grows with load (empty < full);
truck turns a 12 m radius cul-de-sac; packer cycle completes in 15-25 s at idle,
faster at high RPM. A short recorded clip shows body roll empty vs full.

## M2. Picking up garbage
- [ ] M2.1 Player controller (first/third person), climb on/off the step, grab/carry/throw.
- [ ] M2.2 Containers: bag, 96 gal cart, 3 yd dumpster. Pooled, sleeping.
- [ ] M2.3 Hopper volume/mass + compaction; tipper for carts; interlock.
- [ ] M2.4 Gray-box street with 20 service points and a route clock + score screen.
**Accept:** tests: throwing a bag into hopper adds its mass/volume once; packer
blocked when a player is in hopper zone; route of 20 stops scores correctly in a
scripted bot run.

## M3. Co-op
- [ ] M3.1 `Net` autoload: host/join over ENet, lobby UI, 4 players.
- [ ] M3.2 Player spawning + sync; seat system (driver, 2 step riders).
- [ ] M3.3 Owner-authoritative truck with interpolation for others.
- [ ] M3.4 Container authority handoff on grab; server-auth stop/score state.
- [ ] M3.5 Late join snapshot; disconnect frees seats.
**Accept:** headless test spins up server + 2 clients in one process, bot driver
drives 200 m, bot rider throws 5 bags, all peers agree on score and truck position
within 0.5 m. Manual: 2 real machines over LAN finish the gray-box route.
**Vertical slice = M1 + M2 + M3. Stop and playtest with real friends here.**

## M4. City pipeline
- [ ] M4.1 `tools/citygen` parse OSM fixture -> roads, buildings, addresses (pytest).
- [ ] M4.2 Street renaming, district tagging.
- [ ] M4.3 Chunk bake: road meshes with curbs, building shells, service points.
- [ ] M4.4 `ChunkStreamer` in Godot + floating origin.
- [ ] M4.5 Build 1 km² slice of Port Ashby and drive it.
**Accept:** deterministic output (same input = same hash); 1 km² streams at 60 fps
on target hardware; every residential building has >= 1 service point at a curb.

## M5. Routes and economy
- [ ] M5.1 Route generator from service points by district/day.
- [ ] M5.2 Dispatcher UI + minimap; money, wages, fuel, fines.
- [ ] M5.3 Depot, fuel, repair; buy/lease trucks; save/load.
**Accept:** scripted 3-day career run saves and reloads identically.

## M6. Dump sites and landfill
- [ ] M6.1 Transfer station + scale house weigh in/out, tipping floor.
- [ ] M6.2 Landfill heightfield with slump; tipping adds material.
- [ ] M6.3 Dozer + compactor writing into heightfield; airspace metric.
- [ ] M6.4 Replicate dirty tiles; Landfill Sandbox mode.
**Accept:** 10 min of tipping + dozing keeps 60 fps; peers' heightfields match by hash.

## M7. More trucks
ASL arm, front loader (forks over cab), roll-off hook lift, grapple, split
recycling body. Each with its own acceptance test (e.g. front loader can lift
and replace a dumpster within 20 cm of its start spot).

## M8. Characters, audio, life
Lou Loader and the Colonel models and emotes, morale songs, orders pings,
dispatcher voice lines, traffic AI and pedestrians, weather.

## M9. Early Access prep
Steam integration (GodotSteam lobbies, invites, achievements), settings menu,
performance pass, 16 km² map, credits with ODbL attribution, store page.
