"""Entry point for the isolated editor started by Build.ps1."""

import importlib.util
import json
import re
import tomllib
from pathlib import Path

import unreal as ue


def load_module(path):
    spec = importlib.util.spec_from_file_location("general_sfx_" + path.stem, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def system(directory, name, graphs):
    plan = tomllib.loads((directory / f"{name}_niagara.toml").read_text(encoding="utf-8"))
    if plan["sprites"]:
        graphs.sheet(name, *plan["atlas"])
    renderers = []
    if plan["meshes"]:
        source = (directory / f"{name}_material.hlsl").read_text(encoding="utf-8")
        for tag, blend in enumerate(("Solid", "Veil", "Hot"), start=6):
            if plan[blend.lower()]:
                graphs.mesh(name, blend, source)
                renderers.append(tag)
    # Preserve numeric gaps for stage-only lighting layers.
    controls = []
    for idx, label in enumerate(plan["layers"]):
        key = re.sub("[^A-Za-z0-9]+", "_", label).strip("_")[:60]
        controls.append(f"L{idx}_{key or 'Layer'}" if label else "")
    result = ue.GeneralFXBuilder.build_system(
        name, plan["tracks"], plan["meshes"], plan["sprites"], renderers,
        ue.Vector(*plan["min_cm"]), ue.Vector(*plan["max_cm"]), controls,
    )
    if result != "Saved":
        raise RuntimeError(f"{name}: {result}")
    # One module, one system, one camera sequence, and all required materials.
    return 3 + len(renderers) + int(plan["sprites"])


def generate():
    project = Path(ue.Paths.convert_relative_path_to_full(ue.Paths.project_dir()))
    request = json.loads((project / "request.json").read_text(encoding="utf-8-sig"))
    export = Path(request["export"]).resolve()
    ids = request["ids"]
    if not ids or any(not re.fullmatch(r"[a-z0-9][a-z0-9_-]*", name) for name in ids):
        raise ValueError("Expected World component IDs")
    destination = project / "Content" / "GeneralSFX"
    if destination.exists():
        raise FileExistsError(f"Use an empty build directory. Found {destination}")

    importer = load_module(export / "import_world.py")
    graphs = load_module(project / "materials.py")
    sequences = load_module(project / "sequences.py")
    total = importer.import_world(export, ids)
    for name in ids:
        ue.log(f"General SFX / building {name}")
        total += system(export / name, name, graphs)
        sequences.create(export / name, name)

    total += sequences.create_mix(export, ids)
    actual = len(list(destination.rglob("*.uasset")))
    if actual != total:
        raise RuntimeError(f"Expected {total} assets, found {actual}")
    (project / "result.json").write_text(json.dumps({"ids": ids, "assets": total}), encoding="utf-8")
    ue.log(f"General SFX / saved {total} packages")


if __name__ == "__main__":
    generate()
