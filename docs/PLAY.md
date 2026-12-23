# First shift: how to play and build it

Follow the yellow arrows to each dumpster, empty all twelve, then dump the load at the landfill.

| | Keyboard | Gamepad | Phone |
|---|---|---|---|
| Drive | W A S D | left stick and triggers | on-screen buttons |
| Arms up / down | Up / Down, or E / Q | RB / LB, or right stick | LIFT / LOWER |
| Brake | Space | X | |
| Dump at the landfill | hold F | hold B | DUMP |
| Front view | C | Y | VIEW |
| Unstick | T | Back | UNSTICK |
| Horn | H | press left stick | |
| Start over | R twice | Start twice | AGAIN twice |
| Next look, next crew (trying out styles) | L, K | | tap the labels |
| Look around | drag the mouse | | drag |

Watch the bot work a shift: `godot --path game -- --bot`.

| Change | File |
|---|---|
| Truck and arm feel, load capacity | `game/data/front_loader.json` |
| Stops, loads, pay and fines | `game/data/route.json` |
| Streets, stop spots, traffic, landfill | `game/data/city.json` |

## Web build
```
cd game && mkdir -p export/web && godot --headless --export-release Web export/web/index.html && cd ..
python tools/web/pack_web.py game/export/web OUT --cover some_screenshot.jpg
```
`OUT` is a plain static site. The page itself is `web/index.html`.
