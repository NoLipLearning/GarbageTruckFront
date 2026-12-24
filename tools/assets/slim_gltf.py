"""Split a .glb/.gltf into a texture-free .glb plus small shared JPEG maps.

The game picks materials by name (see game/world/art_kit.gd), so models carry only
geometry and material names. Keeps downloads small enough to play in a browser.

Usage: slim_gltf.py SRC OUT_MODEL_DIR OUT_TEX_DIR [--size 512] [--nodes a,b,c]
"""
from __future__ import annotations

import argparse
import io
import json
import struct
from pathlib import Path

from PIL import Image


def read_gltf(path: Path) -> tuple[dict, list[bytes]]:
    if path.suffix == ".glb":
        data = path.read_bytes()
        json_len = struct.unpack_from("<I", data, 12)[0]
        doc = json.loads(data[20 : 20 + json_len])
        return doc, [data[28 + json_len :]]
    doc = json.loads(path.read_text())
    return doc, [(path.parent / b["uri"]).read_bytes() for b in doc["buffers"]]


def view_bytes(doc: dict, buffers: list[bytes], index: int) -> bytes:
    view = doc["bufferViews"][index]
    start = view.get("byteOffset", 0)
    return buffers[view["buffer"]][start : start + view["byteLength"]]


def save_maps(doc: dict, buffers: list[bytes], src: Path, out: Path, size: int) -> None:
    def image_of(ref: dict | None) -> Image.Image | None:
        if ref is None:
            return None
        texture = doc["textures"][ref["index"]]
        info = doc["images"][texture["source"]]
        raw = (
            view_bytes(doc, buffers, info["bufferView"])
            if "bufferView" in info
            else (src.parent / info["uri"]).read_bytes()
        )
        return Image.open(io.BytesIO(raw)).convert("RGB")

    for material in doc.get("materials", []):
        pbr = material.get("pbrMetallicRoughness", {})
        maps = {
            "diff": pbr.get("baseColorTexture"),
            "nor": material.get("normalTexture"),
            "orm": pbr.get("metallicRoughnessTexture"),
        }
        for suffix, ref in maps.items():
            image = image_of(ref)
            if image is None:
                continue
            image.thumbnail((size, size), Image.LANCZOS)
            image.save(out / f"{material['name'].split('.')[0]}_{suffix}.jpg", quality=86)


def slim(doc: dict, buffers: list[bytes], keep: set[str] | None) -> bytes:
    if keep is not None:
        chosen = [n for n in doc["nodes"] if n.get("name") in keep]
        for node in chosen:
            node.pop("children", None)
        doc["nodes"] = chosen
        doc["scenes"] = [{"nodes": list(range(len(chosen)))}]
        doc["scene"] = 0
    mesh_ids = sorted({n["mesh"] for n in doc["nodes"] if "mesh" in n})
    for node in doc["nodes"]:
        if "mesh" in node:
            node["mesh"] = mesh_ids.index(node["mesh"])
    doc["meshes"] = [doc["meshes"][i] for i in mesh_ids]

    accessors: list[dict] = []
    views: list[dict] = []
    blob = bytearray()
    remap: dict[int, int] = {}

    def keep_accessor(index: int) -> int:
        if index in remap:
            return remap[index]
        accessor = dict(doc["accessors"][index])
        view = dict(doc["bufferViews"][accessor["bufferView"]])
        payload = view_bytes(doc, buffers, accessor["bufferView"])
        while len(blob) % 4:
            blob.append(0)
        view.update(buffer=0, byteOffset=len(blob), byteLength=len(payload))
        blob.extend(payload)
        accessor["bufferView"] = len(views)
        views.append(view)
        remap[index] = len(accessors)
        accessors.append(accessor)
        return remap[index]

    for mesh in doc["meshes"]:
        for prim in mesh["primitives"]:
            prim["attributes"] = {
                k: keep_accessor(v)
                for k, v in prim["attributes"].items()
                if k in ("POSITION", "NORMAL", "TANGENT", "TEXCOORD_0")
            }
            prim["indices"] = keep_accessor(prim["indices"])
    for material in doc.get("materials", []):
        name = material["name"].split(".")[0]
        material.clear()
        material["name"] = name
    for key in ("images", "textures", "samplers", "animations", "skins", "cameras",
                "extensionsUsed", "extensionsRequired", "extensions"):
        doc.pop(key, None)
    for node in doc["nodes"]:
        node.pop("extensions", None)
    doc["accessors"], doc["bufferViews"] = accessors, views
    while len(blob) % 4:
        blob.append(0)
    doc["buffers"] = [{"byteLength": len(blob)}]
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    total = 12 + 8 + len(text) + 8 + len(blob)
    return (
        struct.pack("<III", 0x46546C67, 2, total)
        + struct.pack("<II", len(text), 0x4E4F534A) + text
        + struct.pack("<II", len(blob), 0x004E4942) + bytes(blob)
    )


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("src", type=Path)
    parser.add_argument("models", type=Path)
    parser.add_argument("tex", type=Path)
    parser.add_argument("--size", type=int, default=512)
    parser.add_argument("--nodes", default="")
    parser.add_argument("--name", default="")
    args = parser.parse_args()
    doc, buffers = read_gltf(args.src)
    save_maps(doc, buffers, args.src, args.tex, args.size)
    name = args.name or args.src.stem.removesuffix("_1k")
    keep = set(args.nodes.split(",")) if args.nodes else None
    (args.models / f"{name.lower()}.glb").write_bytes(slim(doc, buffers, keep))


if __name__ == "__main__":
    main()
