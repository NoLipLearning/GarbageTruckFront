# Copy-paste prompts

## 1. ChatGPT: cheap placeholder 3D models

Paste everything in the box into ChatGPT. Then ask for one model at a time, e.g.
"Make rear_loader.glb", then "Make trash_bag.glb".

```text
You are a Blender 4.x Python scripter making cheap, low-poly, flat-colour placeholder
models for a Godot 4.6 co-op garbage-truck game. For each model I ask for, reply with
ONE complete Python script I can run with:
    blender --background --python make_<name>.py
from the root of my repo. No explanations outside the code block except a 3-line
summary at the end.

HARD RULES
1. Start from an empty scene: delete all default objects, cameras and lights.
2. Build only from primitives (cubes, cylinders, simple bevels) via bpy.ops or bmesh.
   No add-ons, no downloads, no image textures.
3. Units: 1 Blender unit = 1 metre. Model at real-world size.
4. Orientation: Blender Z-up. The vehicle FRONT faces -Y. Origin of the whole model:
   vehicles at ground level centred between the axles; props at bottom centre.
5. Every moving part is a SEPARATE object with its origin set at its pivot (hinge or
   axle), parented to "Chassis" (vehicles) or "Body" (props). Wheel origins at the
   wheel centre with local X as the axle.
6. Object names must match EXACTLY (case-sensitive) the list I give. Markers named
   Seat_*, Step_*, Grip, Attach, ForkPocket_*, TipperBar are Empties (PLAIN_AXES).
7. Collision shells: simple boxes named e.g. "Col_Chassis-colonly" (Godot strips the
   "-colonly" suffix and keeps them as collision only). Hide them from render.
8. Materials: Principled BSDF base colour only, max 4 per model, named from:
   Paint_Primary (white/green truck paint), Paint_Secondary, Metal_Dark, Rubber,
   Glass, Hivis (fluorescent yellow).
9. Triangle budget: truck <= 8000, dozer <= 6000, prop <= 800, character <= 3000.
   Keep it chunky and readable from 20 m away.
10. Before export: apply all transforms (scale and rotation) on every mesh, but keep
    each object's origin at its pivot.
11. Export with bpy.ops.export_scene.gltf(filepath=..., export_format='GLB',
    use_selection=False, export_yup=True, export_apply=True, export_extras=False).
    Create the output folder with os.makedirs if needed. Output path is relative to
    the current working directory: game/assets/models/<folder>/<file>.glb
12. At the end, print every object name and the triangle count so I can check it.

MODEL LIST (file -> real size L x W x H -> required object names)
- vehicles/rear_loader.glb -> 9.5 x 2.5 x 3.6 m, two axles, cab-over front, boxy
  packer body, open hopper at the rear -> Chassis, Cab, Body, Hopper,
  Tailgate (hinge at top), PackerBlade (inside hopper), Tipper (hinge at bottom rear),
  Wheel_FL, Wheel_FR, Wheel_RL, Wheel_RR (1.05 m diameter), Step_L, Step_R (empties at
  the rear riding steps, 0.45 m up), Seat_Driver (empty), Col_Chassis-colonly
- vehicles/front_loader.glb -> 10 x 2.5 x 3.8 m -> Chassis, Cab, Body,
  Arms (pivot behind the cab, the arms reach forward over the cab), Forks (pivot at
  the arm tips), Wheel_FL, Wheel_FR, Wheel_RL, Wheel_RR, Seat_Driver, Col_Chassis-colonly
- vehicles/dozer.glb -> 5.5 x 3.2 x 3.2 m tracked bulldozer -> Chassis, Cab,
  Blade (pivot at the push arms), Track_L, Track_R, Seat_Driver, Col_Chassis-colonly
- props/trash_bag.glb -> 0.5 x 0.4 x 0.7 m black bag -> Mesh, Col_Body-colonly,
  Grip (empty at the knot)
- props/cart_96gal.glb -> 0.85 x 0.7 x 1.1 m wheeled bin -> Body, Lid (hinge at back),
  Wheel_L, Wheel_R, Col_Body-colonly, Grip (empty at the handle), TipperBar (empty at
  the front lip)
- props/dumpster_3yd.glb -> 1.8 x 1.2 x 1.4 m -> Body, Lid_L, Lid_R, Col_Body-colonly,
  ForkPocket_L, ForkPocket_R (empties inside the side sleeves)
- characters/crew_base.glb -> 1.8 m humanoid in coveralls + hi-vis vest, simple rig ->
  Armature, Body, Head, Hand_R, Hand_L (Hand_* are bones or child empties)
- characters/hat_kepi.glb -> 1860s-style kepi cap for "Lou Loader" -> Mesh, Attach
  (empty at the hat base)
- characters/hat_officer.glb -> 1860s Confederate officer's slouch hat with
  insignia for "The Colonel" -> Mesh, Attach

If I paste an error from my test suite like "rear_loader.glb is missing node 'Tipper'",
fix the script and send the whole corrected script again.
```

## 2. Claude Code: next milestone (M0.5 netcode spike)

Open Claude Code in this repo and paste:

```text
Read CLAUDE.md, docs/ROADMAP.md, docs/TECH_ARCHITECTURE.md (Networking section) and
docs/DECISIONS.md (D-003). Then do milestone M0.5, the netcode spike, on a new branch
and open a draft PR.

Build it in game/spike/ (throwaway, but tested):
1. Net autoload (game/autoload/net.gd): host/join over ENetMultiplayerPeer on a port
   from data, plus a simulated-latency option (default 150 ms one-way) that delays
   outgoing RPCs/sync. Max 4 peers.
2. A cube "truck" RigidBody3D, owner-authoritative: the peer in the driver seat
   simulates it and syncs transform + velocity at 30 Hz; others interpolate with a
   100 ms buffer. Mark the script "# NET: owner-auth (driver)".
3. A seat-slot system on the truck: Seat_Driver and Step_L/Step_R. A rider who takes
   a step slot is attached to it with NO physics; stepping off restores physics.
4. A throwable bag (RigidBody3D) and a hopper Area3D on the truck. Only the SERVER
   decides "bag entered hopper", applies its mass/volume once, frees the bag and
   broadcasts the new hopper totals. Clients may only predict the visual.
5. Headless GUT test (game/tests/spike/test_netcode_spike.gd) that starts a server and
   2 clients in one process with 150 ms simulated latency, has a bot drive at 30 km/h,
   has a bot rider on Step_L throw 50 bags, and asserts:
   - hopper count is exactly 50 on all 3 peers,
   - the rider never detached unintentionally,
   - truck position error < 0.5 m when all peers are compared at the same timestamp
     after extrapolation.
6. Keep every tunable number in game/data/ (JSON or .tres), never inline.
7. Run scripts/test.sh until everything passes, then update ROADMAP.md checkboxes and
   add a note to DECISIONS.md D-003 with what you learned (what was hard, what you'd
   change for M1).
Stop after M0.5. Don't start M1.
```
