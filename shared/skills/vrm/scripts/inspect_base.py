# /// script
# requires-python = ">=3.11"
# ///
"""Prints a VRM file's license, meshes with their materials, shape keys and expressions.

Usage: inspect_base.py <file.vrm>
"""
import json
import struct
import sys

with open(sys.argv[1], "rb") as file:
    head = file.read(20)
    if head[:4] != b"glTF":
        raise SystemExit("inspect_base.py: not a VRM file; ask the user for another base")
    data = json.loads(file.read(struct.unpack("<I", head[12:16])[0]))
extensions = data.get("extensions", {})
old, new = extensions.get("VRM"), extensions.get("VRMC_vrm")
if not old and not new:
    raise SystemExit("inspect_base.py: not a VRM file; ask the user for another base")
if new:
    meta = new["meta"]
    print(f"license\t{meta.get('licenseUrl')}\tmodification {meta.get('modification')}\tcommercial {meta.get('commercialUsage')}")
    names = [*new.get("expressions", {}).get("preset", {}), *new.get("expressions", {}).get("custom", {})]
else:
    meta = old["meta"]
    print(f"license\t{meta.get('licenseName')}\t{meta.get('otherLicenseUrl') or ''}\tcommercial {meta.get('commercialUssageName')}")
    names = [g["name"] for g in old["blendShapeMaster"]["blendShapeGroups"]]
names_of = {n["mesh"]: n.get("name") for n in data["nodes"] if "mesh" in n}
for index, mesh in enumerate(data["meshes"]):
    materials = dict.fromkeys(data["materials"][p["material"]]["name"] for p in mesh["primitives"])
    print(f"mesh\t{names_of.get(index) or mesh['name']}\t{', '.join(materials)}")
    first = mesh["primitives"][0]
    keys = mesh.get("extras", {}).get("targetNames") or first.get("extras", {}).get("targetNames") or []
    if keys:
        print(f"keys\t{', '.join(k.rsplit('.', 1)[-1] for k in keys)}")
print(f"expressions\t{', '.join(names)}")
