# Game Design Document: Curb Works (working title)

## 1. Pitch
You and up to three friends run a garbage company in a big, believable city.
Drive real-feeling trucks, ride the step, hit every can before the route clock
runs out, dump at the transfer station, then push and compact the landfill face.
Earn money, buy trucks, win city contracts.

**Pillars**
1. **Weight you can feel.** Every bag adds mass. A full truck brakes long, rolls in
   corners and can be overweight at the scale.
2. **Crew work.** The best play is coordinated: one drives, one rides the step,
   one runs ahead to pull cans out from behind parked cars.
3. **A real city.** Kilometres of streets built from real map data: cul-de-sacs,
   alleys, downtown loading docks, industrial parks, hills.
4. **The landfill is the sandbox.** Our version of Dirt Works' dirt: a deformable
   pile you shape with heavy machines.

## 2. Core loop
```
Clock in at depot -> pre-trip check -> pick route/contract
  -> drive to stops -> collect (truck-specific mechanic) -> compact
  -> truck full or route done -> transfer station / landfill
  -> scale in -> tip -> scale out -> paid per tonne + stops - penalties
  -> back to route or end shift -> spend money (trucks, upgrades, crews, contracts)
```
A shift is 20-40 real minutes. One in-game day = one shift.

## 3. Trucks (each is its own mini-game)
| Truck | Crew | Mechanic | Unlock |
|---|---|---|---|
| Rear loader | 1-3 | Ride the step; grab bags and throw into the hopper; hook carts on the tipper; hit the packer cycle | Start |
| Automated side loader (ASL) | 1 | Line up with cart, drive the arm with stick: reach, grip, lift, shake, return | Tier 1 |
| Front loader | 1-2 | Line the forks up with dumpster pockets, lift over the cab, dump, set it back square | Tier 1 |
| Roll-off | 1-2 | Hook lift swaps 20-40 yd containers at construction sites | Tier 2 |
| Grapple / bulky | 2 | Knuckle-boom claw for couches, fridges, branches | Tier 2 |
| Recycling (split body) | 1-3 | Two compartments; wrong stream = contamination fine | Tier 2 |
| Landfill dozer + compactor | 1 each | Push tipped trash into the cell, compact for airspace | Tier 1 (landfill contract) |
| Pickup / supervisor truck | 1 | Fast scout, can carry a few overflow bags | Start |

Truck systems (all trucks): engine + automatic transmission, air brakes with
pressure, hydraulic pressure (arms slow down when the engine idles), fuel or CNG,
body capacity (yd³) and mass, per-axle load, damage to mirrors/arm, warning beeper
in reverse, cab and third-person cameras.

## 4. Collecting garbage
- **Service points** come from the city data: every address gets 0-3 containers on
  its collection day (trash cart, recycling cart, bags, bulky item, dumpster).
- Containers are physical (rigid bodies, sleep when still). Bags can split if
  dragged (litter penalty, pick up the mess).
- **Hopper volume vs mass**: loose trash fills volume; the packer cycle trades time
  for compaction. Running the packer while someone is in the hopper zone is blocked
  (safety interlock) and the game says so.
- **Obstacles**: parked cars blocking carts, a can tipped by wind, a dog, a locked
  enclosure (call the resident), narrow alleys, low wires (front loader).

## 5. Routes, time and score
- Route = ordered list of streets for a day. Dispatcher shows a map with stops.
- Route clock: finishing early pays a bonus; missed stops become "call-ins" that
  cost reputation.
- Grades per route: stops served, missed, damage, litter, overweight, safety.
- Weather: rain (heavier bags, slick roads), snow (chains, slow), heat (smell
  meter, flies, nothing mechanical).

## 6. Economy and progression
- Income: per stop (residential), per lift (commercial), per tonne (landfill tip
  fee is a cost; landfill contract earns per tonne received).
- Costs: fuel, wages for AI crews, truck lease/purchase, repairs, fines.
- Progression: company reputation unlocks bigger contracts (city district bids),
  new trucks and the landfill. Cosmetic unlocks: uniforms, horn sounds, truck
  liveries, the Colonel's hat collection.
- AI crews: hire NPC crews to run routes you own for passive income (late game).

## 7. Co-op (1-4 players, online first)
- Host runs the session; friends join through Steam invite or LAN code.
- Seats per truck: driver, step riders (rear loader), arm operator (some trucks
  let a passenger run the arm from the cab).
- Roles emerge, not enforced: driver, thrower, runner/scout, landfill operator.
- Shared money, shared reputation. Host owns the save.
- Proximity voice later; text + pings at launch. The Colonel's "orders" pings and
  Lou's morale songs are co-op toys.
- Late join and drop-out supported mid-shift; seats free up automatically.

## 8. World
- Fictional city "Port Ashby". Early Access: **hand-made**, dense (many stops per
  100 m), up to 4 km². Post-EA: `tools/citygen` grows it from OpenStreetMap data.
- Districts: suburbs (carts), old town (bags + alleys), downtown (dumpsters,
  loading docks, night routes), industrial (roll-offs), hills (steep, slow).
- Size targets: Vertical slice = gray-box street; Old Town 1 km²; Early Access
  up to 4 km²; post-EA 16 km²+ via citygen. Stop density beats map size.
- Sites: depot, fuel/CNG station, transfer station, MRF, landfill with scale
  house, repair shop.
- Traffic: simple lane-following AI cars and pedestrians that react to the truck.

## 9. Modes
- Career (co-op or solo).
- Free Roam (all trucks, no money).
- Landfill Sandbox (Dirt Works style: just push and compact).
- Later: split-screen 2 players, weekly challenge routes, workshop routes.

## 10. Out of scope for Early Access
Early Access trucks are frozen to rear loader, front loader and landfill dozer (see ROADMAP.md).
Full manual gearbox, VR, mod tools beyond data files, consoles.
