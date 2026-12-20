"""Arrange nine UE 5.9 effects at different depths on a single practice floor."""


MAP = "/Game/ClassicFX/Maps/Showcase"
LOOP_SECONDS = 2.5
ROOM_SCALE = 0.38

# World X (depth), Y (left/right) in centimetres, and uniform stage scale.
# Keep the hot plume and the funnel against the calibration marks on the wall.
STATIONS = {
    "whirlwind":       (1040.0, -746.0, 1.45),
    "fireball":        (1060.0,   25.0, 1.68),
    "chain-lightning": (1100.0,  719.0, 1.25),
    "crescent-slash":  (-110.0, -470.0, 0.92),
    "healing-light":   (-110.0,    0.0, 0.83),
    "impact-flash":    (-130.0,  441.0, 1.10),
    "ice-spikes":      (-615.0, -305.0, 0.66),
    "ground-slam":     (-600.0,    0.0, 0.66),
    "poison-mist":     (-620.0,  335.0, 0.68),
}


def camera_pose():
    """Editor framing. The game camera follows the selected five-second shot."""
    return (-1740.0 * ROOM_SCALE, 0.0, 495.0 * ROOM_SCALE), -13.7, 49.0


def effect_transform(entry):
    """Shared by the level builder and the world-to-screen distortion pass."""
    x, y, stage_scale = STATIONS[entry["id"]]
    return (x * ROOM_SCALE, y * ROOM_SCALE, 2.0 * ROOM_SCALE), stage_scale * ROOM_SCALE * entry.get("scale", 1.0)


def build_showcase(manifest):
    import unreal

    effects = manifest["effects"]
    if len(effects) != 9 or {entry["id"] for entry in effects} != STATIONS.keys():
        raise ValueError("The showcase requires nine distinct baked effects.")

    levels = unreal.get_editor_subsystem(unreal.LevelEditorSubsystem)
    actors = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
    editor = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem)
    assets = unreal.get_editor_subsystem(unreal.EditorAssetSubsystem)
    if editor.get_editor_world().get_path_name().split(".")[0] != MAP:
        open_map = levels.load_level if assets.does_asset_exist(MAP) else levels.new_level
        if not open_map(MAP):
            raise RuntimeError(f"Could not open {MAP}.")

    # A rebuild updates only the tagged showcase actors, preserving other level edits.
    by_tag = {str(tag): actor for actor in actors.get_all_level_actors()
              for tag in actor.get_editor_property("tags") if str(tag).startswith("ClassicFX_")}

    def place(actor_type, key, label, location, rotation):
        tag = "ClassicFX_" + key
        actor = by_tag.get(tag)
        if actor is None:
            actor = actors.spawn_actor_from_class(actor_type, location, rotation)
            if actor is None:
                raise RuntimeError(f"Could not spawn {label}.")
            actor.set_editor_property("tags", [unreal.Name(tag)])
        elif not isinstance(actor, actor_type):
            raise RuntimeError(f"Unexpected actor type for {label}.")
        actor.set_actor_label(label)
        actor.set_actor_location_and_rotation(location, rotation, False, True)
        return actor

    eye, pitch, fov = camera_pose()
    rotation = unreal.Rotator(pitch=pitch, roll=0.0, yaw=0.0)
    camera = place(unreal.ShowcaseDirector, "Camera", "Showcase Camera",
                   unreal.Vector(*eye), rotation)
    distortion = manifest.get("distortion_asset")
    if distortion is not None:
        camera.set_editor_property("distortion_material", distortion)
    component = camera.get_component_by_class(unreal.CameraComponent)
    component.set_field_of_view(fov)
    for index, entry in enumerate(effects):
        position, scale = effect_transform(entry)
        slug = entry["slug"]
        actor = place(unreal.ClassicFXActor, slug, f"{index + 1:02d}  {slug}",
                      unreal.Vector(*position), unreal.Rotator())
        actor.set_actor_scale3d(unreal.Vector(scale, scale, scale))
        actor.set_editor_property("auto_play", False)
        actor.set_editor_property("play_rate", entry["duration"] * entry["repeats"] / LOOP_SECONDS)
        actor.set_editor_property("effect_material", entry["material_asset"])
        actor.set_editor_property("clip", entry["clip_asset"])
        actor.set_time_seconds(0.0)

    editor.set_level_viewport_camera_info(unreal.Vector(*eye), rotation)
    actors.select_nothing()
    if not levels.save_current_level():
        raise RuntimeError(f"Could not save {MAP}.")
    unreal.log(f"Saved {MAP} with one camera and {len(effects)} baked actors.")
    return MAP
