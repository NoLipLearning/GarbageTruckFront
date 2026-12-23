# Roadmap for Claude Code (v2, after the panel debate in DEBATE.md)

Work top to bottom. A milestone is done only when every acceptance check passes.
Each task should fit in one Claude Code session (about one PR).
**Everything is networked from M0.5 on.** Never build a single-player-only path.

## Early Access scope (frozen; changes need a DECISIONS.md entry)
Rear loader, front loader, landfill dozer. Hand-made map up to 4 km².
1-4 player online co-op. Everything else in GDD.md is post-EA.

## M0. Foundation
- [x] M0.1 Create `game/` Godot 4.6 project, Forward+, Jolt, **physics tick 120 Hz**, folder layout from CLAUDE.md.
- [x] M0.2 GUT addon, one passing test, `scripts/test.sh` headless runner.
- [x] M0.3 GitHub Actions: Godot headless + GUT, `pytest tools/`, Linux export artifact.
- [x] M0.4 `docs/DECISIONS.md` with D-001..D-004 from TECH_ARCHITECTURE.md and the D-002 numeric trigger (fails the Slice Gate fps or net criteria twice).
**Accept:** CI green on a PR; `scripts/test.sh` exits 0.

## M0.4b Solo lift test (D-007, asked for by Eric 2026-12-23)
- [x] One front loader, one alley, three dumpsters: drive, spear, throw over the cab, set back down. Main scene of the project.
- [x] A bot clears the alley with the player's own inputs in `tests/unit/test_route.gd`.
- [x] A whole solo shift (D-008): six blocks, twelve stops, light traffic, route arrows and map, load gauge, landfill with a scale and a dump. A bot works it start to finish in the same test file.
**Accept:** GUT green. Human: Eric plays it and says the lift feels great.

## M0.5 Netcode spike (throwaway, 1-2 sessions)
- [ ] Two peers over ENet with a 150 ms simulated-latency option. Cube "truck" (driver owns physics), a seat slot on its back step.
- [ ] Rider attaches to the slot (no physics while riding), detaches with physics on step-off.
- [ ] Rider throws a bag; **server** decides "bag in hopper" and applies mass once; clients only predict the visual.
**Accept:** headless test: server + 2 clients, 150 ms lag, 50 throws while moving at 30 km/h -> hopper count exactly 50 on all peers; rider never detaches unintentionally. Human: Eric rides on a friend's cube truck over the internet and it doesn't feel broken.

## M1. One networked truck that feels heavy (gray-box)
- [ ] M1.1a `VehicleCore`: raycast suspension springs/dampers, simple grip curve, brakes.
- [ ] M1.1b Engine torque curve + auto gearbox. (Diff, air-pressure brakes, Pacejka only if the feel gate asks.)
- [ ] M1.2 Gray-box test track: flat, 8% hill, 12 m cul-de-sac, speed bumps.
- [ ] M1.3 Rear loader scene on top of the M0.5 netcode: cab, body, hopper, tipper, 2 step slots. Chase + cab camera.
- [ ] M1.4 Runtime mass/COM from load.
- [ ] M1.5 `HydraulicSystem` + packer cycle tied to RPM.
**Accept:** GUT: stopping distance from 50 km/h empty vs 10 t differs by >= 30%; 12 m cul-de-sac turn; packer 15-25 s at idle. **Feel gate:** a human drives empty and full and records a 30 s clip; Eric signs off in DECISIONS.md.

## M2. Picking up garbage + the party layer
- [ ] M2.1 Player controller, grab/carry/throw, climb on/off step (uses seat slots).
- [ ] M2.2 Containers: bag, 96 gal cart, 3 yd dumpster. Pooled, sleeping.
- [ ] M2.3 Hopper volume/mass + compaction; cart tipper; safety interlock.
- [ ] M2.4 Hand-made gray-box street, **dense** (>= 6 stops per 100 m), 20 stops, route clock + score.
- [ ] M2.5 Party layer: falling off the step (ragdoll-lite), bags burst, horn, Lou's morale song (one public-domain tune), the Colonel's ping, 5 Dot/Sal voice lines (placeholder TTS), one random street event per shift (dog, blocked can, couch).
**Accept:** headless: 2 bots finish the 20-stop route; score identical on all peers. Penalties are light; mess is recoverable.

## M3. Dump cycle + landfill spike
- [ ] M3.1 Gray-box transfer/landfill: scale in, tip, scale out, pay.
- [ ] M3.2 Heightfield spike: 128 m at 0.5 m cells, **integer heights**, slump only on dirty tiles, collision rebuild per dirty tile. GDScript first, C++ GDExtension allowed if it misses budget.
- [ ] M3.3 Dozer pushes into the heightfield; replicate dirty tiles.
**Accept:** 10 min of tipping + dozing at 60 fps on the target machine; peers' heightfields match by integer hash over a real internet link.

## M3.6 VERTICAL SLICE GATE (write results in DECISIONS.md; do not start M4 without a pass)
- [ ] fps: >= 60 at 1080p Medium on a named physical machine (record which).
- [ ] Net: truck position error < 0.5 m after extrapolating both peers to the same timestamp; tested over a real internet link with 2 machines.
- [ ] Feel: >= 3 outside playtesters say the truck's weight is noticeable.
- [ ] Fun: 3 friends play two 10-minute shifts and ask to keep playing.
If any fails: fix or cut scope first. Two fails trigger D-002 (engine revisit).

## M4. Port Ashby Old Town (hand-made)
- [ ] M4.1 Modular kit: road pieces with curbs, alleys, building shells, props.
- [ ] M4.2 Hand-author 1 km² dense Old Town (suburb loop, alley, hill, downtown block).
- [ ] M4.3 `ChunkStreamer` + floating origin (needed once map > 2 km).
**Accept:** 1 km² at 60 fps; every building with a door has a service point.

## M5. Routes and economy
Route generator from service points, dispatcher UI + minimap, money/wages/fuel, depot, buy trucks, save/load. **Accept:** scripted 3-day career saves and reloads identically.

## M6. Front loader + landfill polish
Front loader (forks over cab; acceptance: lift and replace a dumpster within 20 cm). Compactor, airspace metric, Landfill Sandbox mode.

## M7. Characters, audio, life
Final Lou Loader and Colonel models (Colonel: full Confederate look, per CHARACTERS.md), dispatcher voice, simple traffic AI, pedestrians, rain.

## M8. Early Access prep
GodotSteam lobbies/invites, settings, performance pass, map up to 4 km², credits, store page.

## Post-EA stretch
`tools/citygen` (OSM -> chunks, with snap-to-nearest-road fallback for missing addresses), ASL, roll-off, grapple, recycling, AI crews, split-screen.
