"""Create the UE 5.9 post process for the moving showcase cameras."""

import math
from pathlib import Path

import unreal as ue


def _shader(manifest):
    from showcase import LOOP_SECONDS, effect_transform

    # The stages are static. The director supplies the view and clock per frame.
    constants = []

    def define(name, *values):
        if not all(math.isfinite(x) for x in values):
            raise ValueError(f"Non-finite distortion input {name}")
        literals = ", ".join(f"{x:.9f}" for x in values)
        kind = "float" if len(values) == 1 else f"float{len(values)}"
        constants.append(f"const {kind} {name} = {kind}({literals});")

    define("FxLoop", LOOP_SECONDS)
    for key, prefix, controls in (
        ("fireball", "FxFire", ("speed", "radius", "blast_radius")),
        ("ground-slam", "FxSlam", ("wave_speed",)),
        ("whirlwind", "FxWind", ("spin", "top_ratio")),
    ):
        effect = next(e for e in manifest["effects"] if e["id"] == key)
        origin, scale = effect_transform(effect)
        define(prefix + "Transform", *origin, 1.0 / (100.0 * scale))
        define(prefix + "Clock", effect["duration"], effect["repeats"], effect["frames"])
        define(prefix + "Param", *(effect["params"][p] for p in controls))
    source = Path(__file__).with_name("Distortion.hlsl").read_text(encoding="utf-8")
    return "\n".join(constants) + "\n" + source


def build_distortion(manifest):
    """Return the saved master material. The director creates a per-camera MID."""
    from showcase import camera_pose

    code = _shader(manifest)
    folder = "/Game/ClassicFX/Materials"
    name = "M_ClassicFXDistortion"
    path = f"{folder}/{name}"
    if ue.EditorAssetLibrary.does_asset_exist(path):
        material = ue.load_asset(path)
    else:
        material = ue.AssetToolsHelpers.get_asset_tools().create_asset(
            name, folder, ue.Material, ue.MaterialFactoryNew()
        )
    if not isinstance(material, ue.Material):
        raise RuntimeError(f"Expected a post process material at {path}")
    mel = ue.MaterialEditingLibrary
    mel.delete_all_material_expressions(material)
    material.set_editor_property("material_domain", ue.MaterialDomain.MD_POST_PROCESS)
    material.set_editor_property("blendable_location", ue.BlendableLocation.BL_SCENE_COLOR_AFTER_TONEMAPPING)

    def node(cls, x, y, **values):
        result = mel.create_material_expression(material, cls, x, y)
        for key, value in values.items():
            result.set_editor_property(key, value)
        return result

    # Show the same placement in the material editor before a MID is active.
    eye, pitch_degrees, fov = camera_pose()
    pitch = math.radians(pitch_degrees)
    camera = {
        "CamPosition": eye,
        "CamForward": (math.cos(pitch), 0.0, math.sin(pitch)),
        "CamRight": (0.0, 1.0, 0.0),
        "CamUp": (-math.sin(pitch), 0.0, math.cos(pitch)),
    }
    # Feeding the original scene color through the graph both declares the
    # post-process input to UE and preserves pixels outside the local effects.
    inputs = {
        "FxOriginal": node(
            ue.MaterialExpressionSceneTexture, -1000, -900,
            scene_texture_id=ue.SceneTextureId.PPI_POST_PROCESS_INPUT0,
        ),
        "FxSeconds": node(
            ue.MaterialExpressionScalarParameter, -1000, -620, parameter_name="LoopSeconds", default_value=0.0
        ),
        "FxStrength": node(
            ue.MaterialExpressionScalarParameter, -1000, -460, parameter_name="Strength", default_value=1.0
        ),
        "FxFocal": node(
            ue.MaterialExpressionScalarParameter, -1000, -300, parameter_name="CamFocal",
            default_value=640.0 / math.tan(math.radians(fov * 0.5)),
        ),
        **{
            "Fx" + key: node(
                ue.MaterialExpressionVectorParameter, -1000, -130 + i * 260,
                parameter_name=key, default_value=ue.LinearColor(*value, 1.0),
            )
            for i, (key, value) in enumerate(camera.items())
        },
    }
    pins = []
    for key in inputs:
        pin = ue.CustomInput()
        pin.set_editor_property("input_name", key)
        pins.append(pin)
    shader = node(
        ue.MaterialExpressionCustom, -440, -110, inputs=pins, code=code,
        description="Heat, pressure wave and rotating air", output_type=ue.CustomMaterialOutputType.CMOT_FLOAT3,
    )
    for key, expression in inputs.items():
        if not mel.connect_material_expressions(expression, "", shader, key):
            raise RuntimeError(f"Could not connect {key} to {name}")
    if not mel.connect_material_property(shader, "", ue.MaterialProperty.MP_EMISSIVE_COLOR):
        raise RuntimeError(f"Could not connect {name} to the post process output")
    errors = mel.recompile_material(material)
    if errors:
        raise RuntimeError(f"{name} compilation failed {errors}")
    if not ue.EditorAssetLibrary.save_loaded_asset(material, only_if_is_dirty=False):
        raise RuntimeError(f"Could not save {path}")
    return material
