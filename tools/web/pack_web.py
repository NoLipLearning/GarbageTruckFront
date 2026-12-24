"""Turn Godot's web export into a folder that any static host can serve.

Godot's engine file is bigger than some hosts allow for one file, so the big files are
compressed (or cut into plain parts with --plain) and listed in files.json, which
web/index.html reads.

    python tools/web/pack_web.py game/export/web OUT --cover shot.jpg [--plain]
"""

import argparse
import gzip
import json
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PART = 20 * 1024 * 1024
BIG = {"index.wasm": "game.wasm", "index.pck": "game.pck"}


def pack(source: Path, out: Path, plain: bool = False) -> dict:
    """Write the big files as parts and return the listing the page needs."""
    out.mkdir(parents=True, exist_ok=True)
    listing = {}
    for name, served in BIG.items():
        data = (source / name).read_bytes()
        zipped = not plain and name.endswith(".wasm")
        if zipped:
            data = gzip.compress(data, 9, mtime=0)
        parts = []
        for index, start in enumerate(range(0, len(data), PART)):
            part = f"{served}.{index}.bin"
            (out / part).write_bytes(data[start : start + PART])
            parts.append(part)
        listing[served] = {"parts": parts, "bytes": len(data), "gzip": zipped}
    (out / "files.json").write_text(json.dumps(listing, indent=1))
    return listing


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("out", type=Path)
    parser.add_argument("--cover", type=Path, required=True)
    parser.add_argument("--plain", action="store_true")
    args = parser.parse_args()
    if args.out.exists():
        shutil.rmtree(args.out)
    listing = pack(args.source, args.out, args.plain)
    shutil.copy(args.source / "index.js", args.out / "engine.js")
    for worklet in args.source.glob("index.audio*.js"):
        shutil.copy(worklet, args.out / worklet.name.replace("index.", "game."))
    shutil.copy(ROOT / "web/index.html", args.out)
    shutil.copy(ROOT / "game/assets/slice/fonts/LilitaOne-Regular.ttf", args.out)
    shutil.copy(args.cover, args.out / "cover.jpg")
    print(json.dumps(listing))


if __name__ == "__main__":
    main()
