"""Build the shared practice room with a matte basalt floor and calibrated walls."""

from pathlib import Path

import unreal as ue

from showcase import ROOM_SCALE, effect_transform


HALF_WIDTH = 1600.0 * ROOM_SCALE
FRONT = -3500.0 * ROOM_SCALE
BACK = 2000.0 * ROOM_SCALE
HEIGHT = 1300.0 * ROOM_SCALE


def room_material(name):
    path = "/Game/ClassicFX/Materials"
    reference = f"{path}/{name}"
    if ue.EditorAssetLibrary.does_asset_exist(reference):
        material = ue.load_asset(reference)
    else:
        material = ue.AssetToolsHelpers.get_asset_tools().create_asset(
            name, path, ue.Material, ue.MaterialFactoryNew()
        )
    if not isinstance(material, ue.Material):
        raise RuntimeError(f"Cannot create {reference}")
    ue.MaterialEditingLibrary.delete_all_material_expressions(material)
    return material


def basalt_material():
    material = room_material("M_MatteBasalt")
    material.set_editor_property("shading_model", ue.MaterialShadingModel.MSM_DEFAULT_LIT)
    material.set_editor_property("tangent_space_normal", False)
    mel = ue.MaterialEditingLibrary

    def node(cls, x, y, **params):
        expr = mel.create_material_expression(material, cls, x, y)
        for key, value in params.items():
            expr.set_editor_property(key, value)
        return expr

    def wire(src, dest, pin):
        if not mel.connect_material_expressions(src, "", dest, pin):
            raise RuntimeError(f"Could not connect basalt material input {pin}")

    pos = node(ue.MaterialExpressionWorldPosition, -1350, -60)
    pin = ue.CustomInput()
    pin.set_editor_property("input_name", "FloorPosition")
    shader = node(ue.MaterialExpressionCustom, -1060, -60, inputs=[pin],
                  description="Basalt relief and slab tone",
                  code=Path(__file__).with_name("Basalt.hlsl").read_text(encoding="utf-8"),
                  output_type=ue.CustomMaterialOutputType.CMOT_FLOAT4)
    wire(pos, shader, "FloorPosition")
    normal = node(ue.MaterialExpressionComponentMask, -610, 210, r=True, g=True, b=True, a=False)
    tone = node(ue.MaterialExpressionComponentMask, -610, -100, r=False, g=False, b=False, a=True)
    wire(shader, normal, "")
    wire(shader, tone, "")
    tint = node(ue.MaterialExpressionVectorParameter, -640, -355, parameter_name="Stone tint",
                default_value=ue.LinearColor(0.043, 0.049, 0.060, 1.0))
    color = node(ue.MaterialExpressionMultiply, -300, -150)
    wire(tint, color, "A")
    wire(tone, color, "B")
    rough = node(ue.MaterialExpressionScalarParameter, -290, 100,
                 parameter_name="Roughness", default_value=0.82)
    specular = node(ue.MaterialExpressionConstant, -285, -15, r=0.16)
    for expr, prop in ((color, ue.MaterialProperty.MP_BASE_COLOR),
                       (specular, ue.MaterialProperty.MP_SPECULAR),
                       (rough, ue.MaterialProperty.MP_ROUGHNESS),
                       (normal, ue.MaterialProperty.MP_NORMAL)):
        if not mel.connect_material_property(expr, "", prop):
            raise RuntimeError(f"Could not connect basalt material output {prop}")
    if mel.recompile_material(material) or not ue.EditorAssetLibrary.save_loaded_asset(material, False):
        raise RuntimeError("Failed to save the matte basalt material")
    return material


def wall_material():
    material = room_material("M_PracticeWall")
    mel = ue.MaterialEditingLibrary
    material.set_editor_property("shading_model", ue.MaterialShadingModel.MSM_UNLIT)
    pos = mel.create_material_expression(material, ue.MaterialExpressionWorldPosition, -900, -80)
    code = mel.create_material_expression(material, ue.MaterialExpressionCustom, -465, -80)
    pin = ue.CustomInput()
    pin.set_editor_property("input_name", "WallPosition")
    code.set_editor_property("inputs", [pin])
    code.set_editor_property("output_type", ue.CustomMaterialOutputType.CMOT_FLOAT3)
    source = Path(__file__).with_name("PracticeWall.hlsl").read_text(encoding="utf-8")
    code.set_editor_property("code", f"const float SideLimit = {HALF_WIDTH:.4f};\n" + source)
    if not mel.connect_material_expressions(pos, "", code, "WallPosition"):
        raise RuntimeError("Could not bind wall coordinates")
    if not mel.connect_material_property(code, "", ue.MaterialProperty.MP_EMISSIVE_COLOR):
        raise RuntimeError("Could not bind wall shading")
    if mel.recompile_material(material) or not ue.EditorAssetLibrary.save_loaded_asset(material, False):
        raise RuntimeError("Failed to save the wall material")
    return material


def build_room(manifest):
    actors = ue.get_editor_subsystem(ue.EditorActorSubsystem)
    existing = {str(tag): actor for actor in actors.get_all_level_actors()
                for tag in actor.get_editor_property("tags") if str(tag).startswith("PracticeRoom_")}

    def place(cls, name, xyz, rotation=None):
        tag = "PracticeRoom_" + name
        point = ue.Vector(*xyz)
        rotation = rotation or ue.Rotator()
        actor = existing.get(tag)
        if actor is None:
            actor = actors.spawn_actor_from_class(cls, point, rotation)
            actor.set_editor_property("tags", [ue.Name(tag)])
        if not isinstance(actor, cls):
            raise RuntimeError(f"Unexpected object in practice room {tag}")
        actor.set_actor_label(name)
        actor.set_actor_location_and_rotation(point, rotation, False, True)
        return actor

    cube = ue.load_asset("/Engine/BasicShapes/Cube")
    floor = basalt_material()
    walls = wall_material()
    if not cube or not floor:
        raise RuntimeError("Missing UE engine floor assets")

    def box(name, xyz, size, material, label=None):
        actor = place(ue.StaticMeshActor, name, xyz)
        if label:
            actor.set_actor_label(label)
        part = actor.get_component_by_class(ue.StaticMeshComponent)
        part.set_static_mesh(cube)
        part.set_material(0, material)
        part.set_cast_shadow(False)
        actor.set_actor_scale3d(ue.Vector(*(d / 100.0 for d in size)))

    center = 0.5 * (BACK + FRONT)
    length = BACK - FRONT
    # Keep the original tag to update the existing floor in place.
    box("Checker Floor", (center, 0, -5), (length, 2 * HALF_WIDTH, 10), floor, "Matte Basalt Floor")
    box("Back Wall", (BACK + 5, 0, HEIGHT / 2), (10, 2 * HALF_WIDTH, HEIGHT), walls)
    for sign, label in ((-1, "Left Wall"), (1, "Right Wall")):
        box(label, (center, sign * (HALF_WIDTH + 5), HEIGHT / 2), (length, 10, HEIGHT), walls)

    sun = place(ue.DirectionalLight, "Practice Room Key", (0, 0, HEIGHT - 20),
                ue.Rotator(pitch=-68, yaw=25, roll=0))
    key = sun.get_component_by_class(ue.DirectionalLightComponent)
    key.set_mobility(ue.ComponentMobility.MOVABLE)
    key.set_cast_shadows(False)
    key.set_light_color(ue.LinearColor(0.78, 0.88, 1.0, 1.0))
    key.set_intensity(2.65)

    # Soft pools of light attach the sustained effects to the same checker floor.
    accents = {
        "whirlwind": (0.03, 0.73, 0.90), "fireball": (1.0, 0.19, 0.035),
        "chain-lightning": (0.11, 0.22, 1.0), "healing-light": (0.08, 1.0, 0.35),
        "ice-spikes": (0.09, 0.53, 1.0), "poison-mist": (0.32, 0.85, 0.04),
    }
    for entry in manifest["effects"]:
        color = accents.get(entry["id"])
        if color is None:
            continue
        (x, y, _), scale = effect_transform(entry)
        actor = place(ue.PointLight, entry["slug"] + " Fill", (x, y, 90 * scale))
        light = actor.get_component_by_class(ue.PointLightComponent)
        light.set_mobility(ue.ComponentMobility.MOVABLE)
        light.set_cast_shadows(False)
        light.set_light_color(ue.LinearColor(*color, 1.0))
        light.set_attenuation_radius(310 * scale)
        light.set_intensity(1.4 * scale * scale)
    actors.select_nothing()
    if not ue.get_editor_subsystem(ue.LevelEditorSubsystem).save_current_level():
        raise RuntimeError("Failed to save the practice room")
    ue.log("CLASSICFX_ROOM_OK")
