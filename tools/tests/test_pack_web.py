import gzip
import json

from tools.web import pack_web


def _join(out, entry):
    data = b"".join((out / part).read_bytes() for part in entry["parts"])
    assert len(data) == entry["bytes"]
    return gzip.decompress(data) if entry["gzip"] else data


def test_parts_rebuild_the_original_files(tmp_path, monkeypatch):
    monkeypatch.setattr(pack_web, "PART", 1000)
    source = tmp_path / "in"
    source.mkdir()
    wasm, pck = bytes(range(256)) * 20, b"garbage" * 700
    (source / "index.wasm").write_bytes(wasm)
    (source / "index.pck").write_bytes(pck)
    for plain in (False, True):
        out = tmp_path / f"out{plain}"
        pack_web.pack(source, out, plain)
        listing = json.loads((out / "files.json").read_text())
        assert _join(out, listing["game.wasm"]) == wasm
        assert _join(out, listing["game.pck"]) == pck
        assert all(part.stat().st_size <= 1000 for part in out.glob("*.bin"))
