# 3D asset spec (cheap placeholder models)

Goal: cheap, low-poly, flat-colour models that drop straight into Godot and pass
`game/tests/unit/test_asset_contracts.gd`. Realistic art comes later.

## Format and units
- **glTF binary `.glb`**, one model per file, exported from Blender 4.x.
- **1 Blender unit = 1 metre.** Apply all transforms before export (scale 1, rotation 0).
- **Axes:** Blender is Z-up; export with "+Y Up" on (Blender's default), so Godot sees Y-up.
  The vehicle's **front faces Blender -Y**, which becomes Godot -Z (Godot's forward).
- **Origin:** vehicles at ground level, centred between the axles. Props at the bottom centre.
- **Materials:** Principled BSDF, base colour only (no image textures needed). Max 4 materials per model.
  Colour names: `Paint_Primary`, `Paint_Secondary`, `Metal_Dark`, `Rubber`, `Glass`, `Hivis`.
- **Poly budget (triangles):** truck <= 8,000; dozer <= 6,000; prop <= 800; character <= 3,000.

## Naming rules (the game finds parts by name)
- Moving parts are **separate objects** with their own origins at the pivot
  (hinge or axle), parented to `Chassis` (or `Body`).
- `Wheel_*` origin at the wheel centre, local X axis = axle.
- `Col_*` objects are simple box/convex collision shells. Godot imports a name ending in
  `-colonly` as collision only, so name them `Col_Chassis-colonly` in Blender
  (Godot strips the suffix, leaving `Col_Chassis`).
- `Seat_*`, `Step_*`, `Grip`, `Attach`, `ForkPocket_*`, `TipperBar` are **Empties**
  (plain axes) marking where players sit/stand/hold or where things attach.

## Folder layout (inside `game/assets/models/`)
| File | Real-world size (L x W x H) | Required objects |
|---|---|---|
| `vehicles/rear_loader.glb` | 9.5 x 2.5 x 3.6 m, 2 axles | Chassis, Cab, Body, Hopper, Tailgate (hinge at top), PackerBlade, Tipper (hinge at bottom rear), Wheel_FL/FR/RL/RR (1.05 m dia), Step_L/Step_R (rear, 0.45 m up), Seat_Driver, Col_Chassis |
| `vehicles/front_loader.glb` | 10 x 2.5 x 3.8 m | Chassis, Cab, Body, Arms (pivot behind cab), Forks (pivot at arm tip), Wheel_FL/FR/RL/RR, Seat_Driver, Col_Chassis |
| `vehicles/dozer.glb` | 5.5 x 3.2 x 3.2 m | Chassis, Cab, Blade (pivot at push arms), Track_L, Track_R, Seat_Driver, Col_Chassis |
| `props/trash_bag.glb` | 0.5 x 0.4 x 0.7 m | Mesh, Col_Body, Grip (knot on top) |
| `props/cart_96gal.glb` | 0.85 x 0.7 x 1.1 m | Body, Lid (hinge at back), Wheel_L/R, Col_Body, Grip (handle), TipperBar (front lip) |
| `props/dumpster_3yd.glb` | 1.8 x 1.2 x 1.4 m | Body, Lid_L, Lid_R, Col_Body, ForkPocket_L/R (side sleeves) |
| `characters/crew_base.glb` | 1.8 m tall | Armature (simple humanoid rig), Body, Head, Hand_R, Hand_L |
| `characters/hat_kepi.glb` | fits crew head | Mesh, Attach (empty at hat base) for Lou Loader |
| `characters/hat_officer.glb` | fits crew head | Mesh, Attach, for the Colonel |

Contracts live in `game/data/asset_contracts.json`. Adding a model = add a row there
and here.

## How a model gets into the game
1. Paste the ChatGPT prompt (see `docs/PROMPTS.md`) into ChatGPT, ask for one model.
2. Save its Python as `tools/blender/make_<name>.py`.
3. Run: `blender --background --python tools/blender/make_<name>.py`
   (the script writes the `.glb` into `game/assets/models/...`).
4. Run `scripts/test.sh`. The contract test fails with the missing part names if
   something is wrong. Paste that error back into ChatGPT to fix.
