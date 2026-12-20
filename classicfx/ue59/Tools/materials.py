"""Rebuild the ClassicFX atlas textures and material graph in UE 5.9."""

import math
import re
from pathlib import Path

import unreal as ue


TEXTURES = "/Game/ClassicFX/Textures"
MATERIALS = "/Game/ClassicFX/Materials"
MEL = ue.MaterialEditingLibrary


def _existing(path, asset_type):
    if not ue.EditorAssetLibrary.does_asset_exist(path):
        return None
    asset = ue.load_asset(path)
    if not isinstance(asset, asset_type):
        raise TypeError(f"Expected {asset_type.__name__} at {path}")
    return asset


def _material_asset(name, asset_type, factory):
    path = f"{MATERIALS}/{name}"
    asset = _existing(path, asset_type)
    if asset is None:
        asset = ue.AssetToolsHelpers.get_asset_tools().create_asset(
            name, MATERIALS, asset_type, factory()
        )
    if not asset:
        raise RuntimeError(f"Could not create {path}")
    return asset


def _import_atlases(effects):
    jobs = {}
    for item in effects:
        source = Path(item["atlas"]).resolve(strict=True)
        name = f"T_{item['slug']}"
        path = f"{TEXTURES}/{name}"
        _existing(path, ue.Texture2D)
        task = ue.AssetImportTask()
        task.set_editor_property("automated", True)
        task.set_editor_property("filename", source.as_posix())
        task.set_editor_property("destination_path", TEXTURES)
        task.set_editor_property("destination_name", name)
        task.set_editor_property("replace_existing", True)
        task.set_editor_property("save", False)
        jobs[item["id"]] = (task, path)

    ue.AssetToolsHelpers.get_asset_tools().import_asset_tasks([task for task, _ in jobs.values()])
    textures = {}
    for key, (task, path) in jobs.items():
        paths = task.imported_object_paths
        if len(paths) != 1 or str(paths[0]).split(".")[0] != path:
            raise RuntimeError(f"Expected {path} from {key}, got {paths}")
        texture = ue.load_asset(paths[0])
        if not isinstance(texture, ue.Texture2D):
            raise TypeError(f"Expected a 2D texture at {path}")
        # Original masks are linear R8. Mips would mix tiles and a gamma
        # conversion here would apply the shader's density curve twice.
        texture.set_editor_property("srgb", False)
        texture.set_editor_property("compression_settings", ue.TextureCompressionSettings.TC_GRAYSCALE)
        texture.set_editor_property("virtual_texture_streaming", False)
        texture.set_editor_property("mip_gen_settings", ue.TextureMipGenSettings.TMGS_NO_MIPMAPS)
        texture.set_editor_property("never_stream", True)
        texture.set_editor_property("address_x", ue.TextureAddress.TA_CLAMP)
        texture.set_editor_property("address_y", ue.TextureAddress.TA_CLAMP)
        texture.set_editor_property("filter", ue.TextureFilter.TF_BILINEAR)
        textures[key] = texture
    return textures


def _master(default_atlas):
    material = _material_asset("M_ClassicFX", ue.Material, ue.MaterialFactoryNew)
    MEL.delete_all_material_expressions(material)
    material.set_editor_property("shading_model", ue.MaterialShadingModel.MSM_UNLIT)
    material.set_editor_property("blend_mode", ue.BlendMode.BLEND_ALPHA_COMPOSITE)
    material.set_editor_property("two_sided", True)

    def node(kind, x, y, **values):
        expression = MEL.create_material_expression(material, kind, x, y)
        if not expression:
            raise RuntimeError(f"Cannot create {kind.__name__} in M_ClassicFX")
        for key, value in values.items():
            expression.set_editor_property(key, value)
        return expression

    def connect(source, target, pin=""):
        if not MEL.connect_material_expressions(source, "", target, pin):
            raise RuntimeError(f"Cannot connect {source} to {target} {pin}")

    inputs = {
        "CfxAtlas": node(
            ue.MaterialExpressionTextureObjectParameter, -1180, -710,
            parameter_name="Atlas", texture=default_atlas,
            sampler_type=ue.MaterialSamplerType.SAMPLERTYPE_LINEAR_GRAYSCALE,
        ),
        **{
            f"CfxData{i}": node(
                ue.MaterialExpressionTextureCoordinate, -1180, -430 + 135 * i, coordinate_index=i
            )
            for i in range(4)
        },
        "CfxPacked": node(ue.MaterialExpressionVertexColor, -1180, 130),
        "CfxGain": node(
            ue.MaterialExpressionScalarParameter, -1180, 420, parameter_name="Gain", default_value=1.0
        ),
    }
    pins = []
    for key in inputs:
        pin = ue.CustomInput()
        pin.set_editor_property("input_name", key)
        pins.append(pin)
    shader = node(
        ue.MaterialExpressionCustom, -690, -200,
        description="ClassicFX premultiplied emission",
        output_type=ue.CustomMaterialOutputType.CMOT_FLOAT4, inputs=pins,
        code=Path(__file__).with_name("ClassicFX.hlsl").read_text(encoding="utf-8"),
    )
    for key, expression in inputs.items():
        connect(expression, shader, key)

    for rgb, prop in ((True, ue.MaterialProperty.MP_EMISSIVE_COLOR), (False, ue.MaterialProperty.MP_OPACITY)):
        mask = node(
            ue.MaterialExpressionComponentMask, -300, -160 if rgb else 90,
            r=rgb, g=rgb, b=rgb, a=not rgb,
        )
        connect(shader, mask)
        if not MEL.connect_material_property(mask, "", prop):
            raise RuntimeError(f"Cannot connect {prop} in M_ClassicFX")
    errors = MEL.recompile_material(material)
    if errors:
        raise RuntimeError(f"M_ClassicFX compilation failed {errors}")
    return material


def build_materials(manifest):
    """Return a material instance for each effect ID, updating generated packages in place."""
    effects = manifest["effects"]
    if not effects or len({item["id"] for item in effects}) != len(effects):
        raise ValueError("Expected unique ClassicFX effect IDs")
    slugs = set()
    gains = {}
    for item in effects:
        slug = item["slug"]
        if not re.fullmatch(r"[A-Za-z0-9_]+", slug) or slug.lower() in slugs:
            raise ValueError(f"Invalid or duplicate asset name {slug}")
        slugs.add(slug.lower())
        gain = float(item.get("gain", manifest.get("gain", 1.0)))
        if not math.isfinite(gain) or gain < 0.0:
            raise ValueError(f"Invalid gain for {slug}")
        gains[item["id"]] = gain

    atlases = _import_atlases(effects)
    master = _master(atlases[effects[0]["id"]])
    instances = {}
    for item in effects:
        key = item["id"]
        instance = _material_asset(
            f"MI_{item['slug']}", ue.MaterialInstanceConstant, ue.MaterialInstanceConstantFactoryNew
        )
        MEL.set_material_instance_parent(instance, master)
        if not MEL.set_material_instance_texture_parameter_value(instance, "Atlas", atlases[key]):
            raise RuntimeError(f"Failed to set {key} atlas")
        if not MEL.set_material_instance_scalar_parameter_value(instance, "Gain", gains[key]):
            raise RuntimeError(f"Failed to set {key} gain")
        if MEL.get_material_instance_texture_parameter_value(instance, "Atlas") != atlases[key]:
            raise RuntimeError(f"Incorrect atlas bound for {key}")
        instances[key] = instance
    assets = [*atlases.values(), master, *instances.values()]
    if not ue.EditorLoadingAndSavingUtils.save_packages([asset.get_outermost() for asset in assets], False):
        raise RuntimeError("Could not save ClassicFX materials and atlases")
    return instances
