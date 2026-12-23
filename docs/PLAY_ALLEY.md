# First alley: how to play and build it

| | Keyboard | Gamepad | Phone |
|---|---|---|---|
| Drive | W A S D | sticks / triggers | on-screen buttons |
| Arms up / down | Up / Down, or E / Q | RB / LB, or right stick | LIFT / LOWER |
| Brake | Space | | |
| Front view | C | | VIEW |
| Horn, start over | H, R | | AGAIN |
| Look around | drag the mouse | | |

Watch the bot play: `godot --path game -- --bot`.
Tune the feel in `game/data/front_loader.json` and `game/data/alley.json`.

## Web build
```
cd game && mkdir -p export/web && godot --headless --export-release Web export/web/index.html && cd ..
python tools/web/pack_web.py game/export/web OUT --cover some_screenshot.jpg
```
`OUT` is a plain static site. The page itself is `web/index.html`.
