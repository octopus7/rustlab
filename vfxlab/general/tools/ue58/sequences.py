"""Bake an editable camera and a four-second Niagara life cycle into Sequencer."""

import csv
import math

import unreal as ue


editor = ue.LevelSequenceEditorBlueprintLibrary
subsystem = ue.get_editor_subsystem(ue.LevelSequenceEditorSubsystem)
assets = ue.AssetToolsHelpers.get_asset_tools()


def section(binding, kind):
    # Adding a CameraActor may already have created transform and lens tracks.
    tracks = binding.find_tracks_by_exact_type(kind)
    track = tracks[0] if tracks else binding.add_track(kind)
    sections = track.get_sections()
    part = sections[0] if sections else track.add_section()
    part.set_range(0, 120)
    return track, part


def spawn(sequence, kind, label):
    binding = subsystem.add_spawnable_from_class(sequence, kind)
    binding.set_display_name(label)
    editor.force_update()
    objects = editor.get_bound_objects(sequence.get_binding_id(binding))
    if len(objects) != 1:
        raise RuntimeError(f"Could not evaluate {label}")
    return binding, binding.get_object_template(), objects[0]


def child(sequence, binding, component):
    for existing in binding.get_child_possessables():
        if component in editor.get_bound_objects(sequence.get_binding_id(existing)):
            return existing
    target = sequence.add_possessable(component)
    if target.get_parent().binding_id != binding.binding_id:
        target.set_parent(binding)
    return target


def linear(channel, index, number):
    channel.add_key(ue.FrameNumber(index), float(number), interpolation=ue.MovieSceneKeyInterpolation.LINEAR)


def add_system(sequence, name, system, placement=None):
    binding, template, actor = spawn(sequence, ue.NiagaraActor, name)
    for instance in (template, actor):
        component = instance.niagara_component
        component.set_asset(system)
        component.set_editor_property("auto_activate", False)
    particle = child(sequence, binding, actor.niagara_component)
    playback, life = section(particle, ue.MovieSceneNiagaraSystemTrack)
    playback.set_display_name("General VFX")
    life.set_allow_scalability(False)
    life.set_age_update_mode(ue.NiagaraAgeUpdateMode.DESIRED_AGE)
    if placement is None:
        return
    delay, scale, yaw, x, y, z = [float(placement[k]) for k in (
        "StartS", "Scale", "YawDeg", "Xcm", "Ycm", "Zcm",
    )]
    if not all(math.isfinite(v) for v in (delay, scale, yaw, x, y, z)) or scale <= 0 or abs(delay) >= 4:
        raise ValueError(f"Invalid transform for {name}")
    # Seconds are converted at Sequencer tick resolution, preserving sub-frame offsets.
    life.set_range_seconds(delay, delay + 4.0)
    life.set_section_end_behavior(ue.NiagaraSystemSpawnSectionEndBehavior.DEACTIVATE)
    _, transform = section(binding, ue.MovieScene3DTransformTrack)
    channels = transform.get_channels_by_type(ue.MovieSceneScriptingDoubleChannel)
    if len(channels) < 9:
        raise RuntimeError(f"Incomplete actor transform for {name}")
    for channel, value in zip(channels, (x, y, z, 0.0, 0.0, yaw, scale, scale, scale)):
        channel.set_default(value)
        linear(channel, 0, value)


def add_camera(sequence, rows):
    binding, template, actor = spawn(sequence, ue.CameraActor, "Director")
    for instance in (template, actor):
        component = instance.camera_component
        component.set_editor_property("constrain_aspect_ratio", True)
        component.set_editor_property("aspect_ratio", 16.0 / 9.0)
        component.set_field_of_view(float(rows[0]["HorizontalFov16x9Deg"]))

    _, transform = section(binding, ue.MovieScene3DTransformTrack)
    channels = transform.get_channels_by_type(ue.MovieSceneScriptingDoubleChannel)
    if len(channels) < 9:
        raise RuntimeError("Incomplete camera transform")
    for channel in channels[6:9]:
        channel.set_default(1.0)
    lens = child(sequence, binding, actor.camera_component)
    fov, fov_part = section(lens, ue.MovieSceneFloatTrack)
    fov.set_property_name_and_path("FieldOfView", "FieldOfView")
    fov_channel = fov_part.get_channels_by_type(ue.MovieSceneScriptingFloatChannel)[0]
    previous = None
    for i, row in enumerate(rows):
        rotation = ue.Quat(*[float(row["Quat" + s]) for s in "XYZW"]).rotator()
        angles = [rotation.roll, rotation.pitch, rotation.yaw]
        if previous:
            # Stay on the nearest branch when crossing the +/-180 degree seam.
            angles = [ref + (a - ref + 180) % 360 - 180 for a, ref in zip(angles, previous)]
        previous = angles
        loc = [float(row["Eye" + s + "cm"]) for s in "XYZ"]
        for channel, value in zip(channels[:6], loc + angles):
            linear(channel, i, value)
        linear(fov_channel, i, row["HorizontalFov16x9Deg"])
    _, cut = section(sequence, ue.MovieSceneCameraCutTrack)
    cut.set_camera_binding_id(sequence.get_binding_id(binding))


def load_system(name):
    system = ue.load_asset(f"/Game/GeneralVFX/Systems/{name}/NS_{name}")
    if not system or not ue.GeneralFXBuilder.verify_system(name):
        raise RuntimeError(f"Niagara compilation failed for {name}")
    return system


def create(directory, name, overlay=None):
    path = f"/Game/GeneralVFX/Systems/{name}"
    label = f"LS_{name}"
    system = load_system(name)
    if overlay:
        path = "/Game/GeneralVFX/Mixes"
        label = f"LS_{name}_{overlay['Component']}"
        extra = load_system(overlay["Component"])
    with (directory / f"{name}_camera.csv").open(encoding="utf-8", newline="") as stream:
        rows = list(csv.DictReader(stream))
    if len(rows) != 121:
        raise ValueError(f"Expected 121 camera samples for {name}")
    seq = assets.create_asset(label, path, ue.LevelSequence, ue.LevelSequenceFactoryNew())
    if not seq:
        raise RuntimeError(f"Could not create {label}")
    seq.set_display_rate(ue.FrameRate(30, 1))
    seq.set_playback_start(0)
    seq.set_playback_end(120)
    seq.set_view_range_start(-0.1)
    seq.set_view_range_end(4.1)
    seq.set_work_range_start(-0.5)
    seq.set_work_range_end(4.5)
    if not editor.open_level_sequence(seq):
        raise RuntimeError(f"Could not open {label}")
    try:
        add_system(seq, name, system)
        if overlay:
            add_system(seq, overlay["Component"], extra, overlay)
        add_camera(seq, rows)
        editor.force_update()
        if not ue.EditorAssetLibrary.save_loaded_asset(seq, False):
            raise RuntimeError(f"Could not save {label}")
    finally:
        editor.close_level_sequence()


def create_mix(export, ids):
    """Build an extra editable sequence only when both components were requested."""
    recipe = export / "composition.csv"
    if not recipe.is_file():
        return 0
    with recipe.open(encoding="utf-8", newline="") as stream:
        rows = list(csv.DictReader(stream))
    if [row["Role"] for row in rows] != ["Primary", "Overlay"]:
        raise ValueError("Expected one primary and one overlay in composition.csv")
    main, second = [row["Component"] for row in rows]
    if main not in ids or second not in ids:
        return 0
    create(export / main, main, rows[1])
    return 1
