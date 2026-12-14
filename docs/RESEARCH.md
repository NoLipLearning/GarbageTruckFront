# Research: reference games and what we take from them

## Dirt Works (Openclay)
Source: [Steam page](https://store.steampowered.com/app/5600460/Dirt_Works/),
[SteamDB](https://steamdb.info/app/5600460/). Checked 2026-12-14.

- Real-time "dirt physics" sandbox / job sim. Topsoil, sand and gravel pile up,
  slump and leave ruts; getting wet changes how material and vehicles behave.
- Loop: dig, move and dump dirt, do jobs for "the locals", grow your operation.
- Co-op: solo, **2-player** split-screen, **2-player** online (Steam), Remote Play.
- Early Access vehicles: excavator, wheel loader, articulated dump truck, dozer,
  grader, roller, semi, 4x4. Medium-sized map at launch.
- Coming to Early Access Q1 2027. Engine not named. Heavy on hardware
  (RTX 3060 minimum) and they warn heavy digging is demanding.

### What we take
| Dirt Works idea | Our version |
|---|---|
| Material you can feel (weight, slump) | Load weight changes braking, body roll, axle limits; compaction ratio matters |
| Deformable dirt | The **landfill working face** is a deformable heightfield you push and compact with a dozer and compactor |
| Jobs for locals, grow the operation | Routes and commercial contracts, buy trucks, hire AI crews, win city contracts |
| Split-screen + online co-op | Online 1-4 players from day one; split-screen 2 players as a later milestone |
| Wetness changes behaviour | Rain makes bags heavier and roads slick; snow days |

### What we avoid
- Their hardware floor. Our target is GTX 1660 / RX 5600 at 1080p60 on Medium, with
  a streamed city. Trash bags and bins are cheap rigid bodies with sleep and pooling.
- Their 2-player cap. A garbage crew is naturally 2 to 4 people.

## Other genre references (mechanics only, nothing copied)
- Truck and job sims: cockpit driving, delivery deadlines, company growth.
- Garbage-truck sims on Steam already exist (rear loader + side loader, city routes).
  Our difference: real co-op crew roles, a large data-driven city, and the landfill
  as a physical sandbox.
- War of Rights (Campfire Games): the source of the musical, reenactor humour that
  the Front Loader character is built around. We borrow the vibe, not assets.

## Characters the user named
- **TL80 FRONT LOADER**: a YouTube creator who posts War of Rights videos with song
  covers ("Country Roads", "Seven Nation Army", "Party in the CSA", ...). See
  [channel video example](https://www.youtube.com/watch?v=IfGIP-iBhY4).
  We make an **original** character in that spirit (see CHARACTERS.md). Using the
  creator's actual name, voice or face needs their written OK.
- **Garbage-truck Confederate officer from "the Paid Leave PD game"**: Paid Leave PD
  is a separate game that Eric mentioned only as inspiration. The Colonel is an
  original character and nothing in this project depends on or uses that game.

## Real-world sanitation facts to model
- Truck types: rear loader (crew throws bags/tips carts), automated side loader
  (one-person arm), front loader (forks lift commercial dumpsters over the cab),
  roll-off (hook lift swaps 20-40 yd containers), knuckle-boom/grapple for bulky waste.
- Compaction: packer blade cycles squeeze loose trash; typical rear loader body is
  20-25 cubic yards, legal gross weight limits apply per axle.
- Flow: route -> transfer station or landfill -> scale house weigh-in/out ->
  tipping floor -> return. Recycling goes to a MRF and is fined for contamination.
- Day structure: early start, pre-trip inspection, route, dump runs, post-trip.
