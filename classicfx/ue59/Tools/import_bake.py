"""Run from the UE 5.9 editor to create the native clips, materials and level."""

import os
from pathlib import Path
import re
import sys
import tomllib

import unreal as ue

TOOLS = Path(__file__).resolve().parent
sys.path.insert(0, str(TOOLS))
from materials import build_materials
from showcase import build_showcase
from distortion import build_distortion
from room import build_room


def import_clip(item, path):
    directory = "/Game/ClassicFX/Clips"
    name = "FX_" + item["slug"]
    reference = directory + "/" + name
    if ue.EditorAssetLibrary.does_asset_exist(reference):
        clip = ue.load_asset(reference)
    else:
        factory = ue.DataAssetFactory()
        factory.set_editor_property("data_asset_class", ue.ClassicFXClip.static_class())
        clip = ue.AssetToolsHelpers.get_asset_tools().create_asset(
            name, directory, ue.ClassicFXClip, factory
        )
    if not isinstance(clip, ue.ClassicFXClip) or not clip.import_clip(path.as_posix()):
        raise RuntimeError(f"Could not import {reference}")
    if clip.get_frame_count() != item["frames"]:
        raise RuntimeError(f"Frame count mismatch for {name}")
    if not ue.EditorAssetLibrary.save_loaded_asset(clip, only_if_is_dirty=False):
        raise RuntimeError(f"Could not save {reference}")
    ue.log(f"ClassicFX saved {reference} ({item['frames']} samples)")
    return clip


def main():
    source = Path(os.environ.get("CLASSICFX_BAKE", TOOLS.parent / "Bake")).resolve(strict=True)
    with (source / "manifest.toml").open("rb") as f:
        manifest = tomllib.load(f)
    if manifest["engine"] != "5.9" or not ue.SystemLibrary.get_engine_version().startswith("5.9."):
        raise RuntimeError("Both the editor and the bake must target UE 5.9.")
    entries = manifest["effects"]
    if len(entries) not in (1, 9):
        raise ValueError("Use one effect or a complete showcase")
    for entry in entries:
        slug = entry["slug"]
        if not re.fullmatch(r"[A-Za-z][A-Za-z0-9_]*", slug):
            raise ValueError("Unexpected effect name")
        entry["atlas"] = str((source / f"{slug}.png").resolve(strict=True))
        entry["clip"] = (source / f"{slug}.cfx").resolve(strict=True)
    if "-ClassicFXStageOnly" in ue.SystemLibrary.get_command_line():
        for entry in entries:
            slug = entry["slug"]
            entry["material_asset"] = ue.load_asset(f"/Game/ClassicFX/Materials/MI_{slug}")
            entry["clip_asset"] = ue.load_asset(f"/Game/ClassicFX/Clips/FX_{slug}")
            if not entry["material_asset"] or not entry["clip_asset"]:
                raise RuntimeError(f"Import the {slug} effect before rebuilding the stage")
    else:
        materials = build_materials(manifest)
        for entry in entries:
            entry["material_asset"] = materials[entry["id"]]
            entry["clip_asset"] = import_clip(entry, entry["clip"])
    if len(entries) == 9:
        manifest["distortion_asset"] = build_distortion(manifest)
        build_showcase(manifest)
        build_room(manifest)
    ue.log(f"CLASSICFX_IMPORT_OK {len(entries)}")


main()
