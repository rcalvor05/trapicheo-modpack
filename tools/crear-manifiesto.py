#!/usr/bin/env python3
"""Regenera modpack.json a partir de los jars de ./mods. Ejecutar tras cambiar jars o versiones."""
import hashlib, json, pathlib

root = pathlib.Path(__file__).resolve().parent.parent
old = json.loads((root / "modpack.json").read_text()) if (root / "modpack.json").exists() else {}
base = {
    "version": 1,
    "minecraft": "26.3",
    "loader": "0.20.1",
    "memoria": "6G",
    "modrinth": [
        {"proyecto": "fabric-api", "version": "0.169.0+26.3"},
        {"proyecto": "terrablender", "version": "26.3.0.0.9"},
        {"proyecto": "jei", "version": "31.25.0.136"},
        {"proyecto": "mezzconfig", "version": "0.7.6"},
        {"proyecto": "crawl-on-demand", "version": "26.2-26.x-1.3.6+fabric"},
        {"proyecto": "sodium", "version": "mc26.3-0.9.4-fabric"},
        {"proyecto": "distanthorizons", "version": "3.5.0-26.3"},
    ],
    "strike": {"url": "https://www.curseforge.com/api/v1/mods/1716077/files/9702426/download",
               "archivo": "strike-arsenal-3.3.1-fabric-26.3.jar"},
}
for k in ("modrinth", "strike", "memoria", "minecraft", "loader"):
    if k in old:
        base[k] = old[k]
base["propios"] = [
    {"archivo": j.name, "sha256": hashlib.sha256(j.read_bytes()).hexdigest()}
    for j in sorted((root / "mods").glob("*.jar")) if "strike" not in j.name.lower()
]
(root / "modpack.json").write_text(json.dumps(base, indent=2) + "\n")
print("modpack.json:", ", ".join(p["archivo"] for p in base["propios"]))
