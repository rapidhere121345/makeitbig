"""Check the retained Northstar masters and every delivered texture without writing."""
from __future__ import annotations

import hashlib
import json
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
DOC = ROOT / "docs" / "art-production" / "northstar-v01"
PACK = ROOT / "art" / "production" / "p1" / "northstar_v01"


def check(record: dict) -> Path:
    path = ROOT / record["path"]
    if not path.resolve().is_relative_to(ROOT) or path.suffix != ".png":
        raise ValueError(f"Expected a project PNG, got {path}")
    data = path.read_bytes()
    if data[:8] != b"\x89PNG\r\n\x1a\n" or list(struct.unpack(">II", data[16:24])) != record["size"]:
        raise ValueError(f"Missing or incorrectly sized PNG in {path}")
    if hashlib.sha256(data).hexdigest() != record["sha256"]:
        raise ValueError(f"Art changed since provenance was recorded in {path}")
    return path


def main() -> None:
    recipe = json.loads((DOC / "recipe.json").read_text(encoding="utf-8"))
    masters = recipe["masters"]
    recorded = set()
    for master in masters:
        path = check(master)
        if not master["prompt"].strip() or master["key"] != path.stem:
            raise ValueError(f"Missing source details in {path}")
        for ref in master["references"]:
            check(ref)
        recorded.add(path)
    for product in recipe["derived"]:
        recorded.add(check(product))
    if len(masters) + len(recipe["derived"]) != len(recorded):
        raise ValueError("Duplicate PNG records in the Northstar recipe")
    textures = set(PACK.rglob("*.png"))
    expected = textures | set((DOC / "source").rglob("*.png"))
    if recorded != expected:
        raise ValueError(f"Northstar recipe disagrees with PNG inventory {recorded ^ expected}")
    for path in textures:
        sidecar = path.with_suffix(".png.import")
        required = {
            'importer="texture"',
            "compress/mode=0",
            "mipmaps/generate=false",
            "process/fix_alpha_border=false",
            "process/premult_alpha=false",
            "process/size_limit=0",
        }
        missing = required.difference(sidecar.read_text(encoding="utf-8").splitlines())
        if missing:
            raise ValueError(f"Lossless import settings missing in {sidecar}: {sorted(missing)}")
    print(f"Northstar art PASS  {len(masters)} masters, {len(textures)} runtime PNGs")


if __name__ == "__main__":
    main()
