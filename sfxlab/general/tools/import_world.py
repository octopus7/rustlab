"""Run from an exported folder in Unreal Editor with Python enabled.

    py "D:/SFX/import_world.py" meteor smoke

With no IDs, import every World component next to this file. Existing assets
are left alone. Includes two Niagara sprite materials per component.
"""

import re
import sys
from pathlib import Path

import unreal


DESTINATION = "/Game/GeneralSFX/World"


def configure_texture(texture, role):
    is_data = role == "motion"
    compression = unreal.TextureCompressionSettings
    texture.set_editor_property(
        "compression_settings",
        compression.TC_VECTOR_DISPLACEMENTMAP if is_data else compression.TC_BC7,
    )
    texture.set_editor_property("srgb", False)
    texture.set_editor_property("virtual_texture_streaming", False)
    if role != "surface":
        # Atlas tiles must not mix, and the motion map contains exact float bytes.
        texture.set_editor_property("mip_gen_settings", unreal.TextureMipGenSettings.TMGS_NO_MIPMAPS)
        texture.set_editor_property("never_stream", True)
        texture.set_editor_property("address_x", unreal.TextureAddress.TA_CLAMP)
        texture.set_editor_property("address_y", unreal.TextureAddress.TA_CLAMP)
        texture.set_editor_property(
            "filter", unreal.TextureFilter.TF_NEAREST if is_data else unreal.TextureFilter.TF_BILINEAR
        )
    if is_data and texture.blueprint_get_size_x() != 1024:
        raise RuntimeError(f"Motion map was resized on import: {texture.get_path_name()}")


def configure_mesh(mesh):
    # Preserve the complete triangle set for translucent and deforming meshes.
    nanite = mesh.get_editor_property("nanite_settings")
    if nanite.get_editor_property("enabled"):
        nanite.set_editor_property("enabled", False)
        mesh.set_editor_property("nanite_settings", nanite)
    body = mesh.get_editor_property("body_setup")
    if body:
        instance = body.get_editor_property("default_instance")
        instance.set_editor_property("collision_profile_name", "NoCollision")
        body.set_editor_property("default_instance", instance)
    if mesh.get_num_triangles(0) == 0:
        raise RuntimeError(f"Empty mesh: {mesh.get_path_name()}")


def sprite_material(destination, name, atlas, additive):
    """A local SubUV material keeps each component independently migratable."""
    stem = f"M_{name}_{'Add' if additive else 'Alpha'}"
    if unreal.EditorAssetLibrary.does_asset_exist(f"{destination}/{stem}"):
        return None
    material = unreal.AssetToolsHelpers.get_asset_tools().create_asset(
        stem, destination, unreal.Material, unreal.MaterialFactoryNew()
    )
    if not material:
        raise RuntimeError(f"Could not create {destination}/{stem}")
    modes = unreal.BlendMode
    material.set_editor_property("two_sided", True)
    material.set_editor_property("blend_mode", modes.BLEND_ADDITIVE if additive else modes.BLEND_TRANSLUCENT)
    material.set_editor_property("shading_model", unreal.MaterialShadingModel.MSM_UNLIT)
    material.set_editor_property("used_with_niagara_sprites", True)
    lib = unreal.MaterialEditingLibrary
    texture = lib.create_material_expression(
        material, unreal.MaterialExpressionTextureSampleParameterSubUV, -730, -250
    )
    texture.set_editor_property("texture", atlas)
    texture.set_editor_property("parameter_name", "SpriteAtlas")
    texture.set_editor_property("sampler_type", unreal.MaterialSamplerType.SAMPLERTYPE_LINEAR_COLOR)
    texture.set_editor_property("blend", True)
    color = lib.create_material_expression(material, unreal.MaterialExpressionParticleColor, -730, 115)
    for channel, output, y in [
        ("RGB", unreal.MaterialProperty.MP_EMISSIVE_COLOR, -205),
        ("A", unreal.MaterialProperty.MP_OPACITY, 40),
    ]:
        product = lib.create_material_expression(material, unreal.MaterialExpressionMultiply, -275, y)
        connected = (
            lib.connect_material_expressions(texture, channel, product, "A")
            and lib.connect_material_expressions(color, channel, product, "B")
            and lib.connect_material_property(product, "", output)
        )
        if not connected:
            raise RuntimeError(f"Failed to connect {stem} channel {channel}")
    errors = lib.recompile_material(material)
    if errors:
        raise RuntimeError(f"Material compilation failed for {stem}: {errors}")
    return material.get_outermost()


def import_component(folder):
    name = folder.name
    destination = f"{DESTINATION}/{name}"
    files = [(folder / f"{name}_{role}.png", role) for role in ("surface", "sprite", "motion")]
    files.extend((path, "mesh") for path in sorted(folder.glob(f"{name}_mesh*_Zup_cm.obj")))
    jobs = []
    for source, role in files:
        if not source.is_file():
            raise FileNotFoundError(source)
        if unreal.EditorAssetLibrary.does_asset_exist(f"{destination}/{source.stem}"):
            continue
        task = unreal.AssetImportTask()
        task.set_editor_property("automated", True)
        task.set_editor_property("filename", source.as_posix())
        task.set_editor_property("destination_path", destination)
        task.set_editor_property("replace_existing", False)
        task.set_editor_property("save", False)
        jobs.append((task, role, source.stem))
    if jobs:
        unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks([job[0] for job in jobs])
    packages = []
    atlas = None
    for task, role, expected in jobs:
        paths = task.imported_object_paths
        if len(paths) != 1:
            raise RuntimeError(f"Expected one asset for {expected}, got {paths}")
        asset = unreal.load_asset(paths[0])
        if not asset or asset.get_name() != expected:
            raise RuntimeError(f"Unexpected asset for {expected}: {paths[0]}")
        if role == "mesh" and isinstance(asset, unreal.StaticMesh):
            configure_mesh(asset)
        elif role != "mesh" and isinstance(asset, unreal.Texture2D):
            configure_texture(asset, role)
            if role == "sprite":
                atlas = asset
        else:
            raise RuntimeError(f"Unexpected asset type: {paths[0]}")
        packages.append(asset.get_outermost())
    if atlas is None:
        atlas = unreal.load_asset(f"{destination}/{name}_sprite")
    if not isinstance(atlas, unreal.Texture2D):
        raise RuntimeError(f"No sprite texture for {name}")
    for additive in (False, True):
        package = sprite_material(destination, name, atlas, additive)
        if package:
            packages.append(package)
    if not packages:
        return 0
    if not unreal.EditorLoadingAndSavingUtils.save_packages(packages, False):
        raise RuntimeError(f"Failed to save assets in {destination}")
    return len(packages)


def import_world(root, ids=()):
    root = Path(root).resolve()
    folders = {
        d.name: d for d in root.iterdir()
        if d.is_dir() and re.fullmatch(r"[a-z0-9][a-z0-9_-]*", d.name)
        and (d / f"{d.name}_motion.png").is_file()
    }
    targets = list(dict.fromkeys(ids)) or sorted(folders)
    if not targets:
        raise FileNotFoundError(f"No exported World components in {root}")
    missing = set(targets).difference(folders)
    if missing:
        raise ValueError(f"Unknown components: {sorted(missing)}")
    count = 0
    for name in targets:
        n = import_component(folders[name])
        unreal.log(f"General SFX / {name} / {n} new assets")
        count += n
    unreal.log(f"General SFX / saved {count} assets under {DESTINATION}")
    return count


if __name__ == "__main__":
    import_world(Path(__file__).parent, sys.argv[1:])
