"""Create the runtime material graphs in an empty UE 5.8 build project."""

import unreal as ue

lib = ue.MaterialEditingLibrary
mp = ue.MaterialProperty
types = ue.CustomMaterialOutputType
destination = "/Game/GeneralVFX/Systems"


class Graph:
    def __init__(self, name, suffix, blend, renderer):
        self.key = f"M_{name}_{suffix}"
        path = f"{destination}/{name}"
        assets = ue.AssetToolsHelpers.get_asset_tools()
        self.mat = assets.create_asset(self.key, path, ue.Material, ue.MaterialFactoryNew())
        if not self.mat:
            raise RuntimeError(f"Could not create {path}/{self.key}")
        self.mat.set_editor_property("two_sided", True)
        self.mat.set_editor_property("blend_mode", blend)
        self.mat.set_editor_property("shading_model", ue.MaterialShadingModel.MSM_UNLIT)
        self.mat.set_editor_property("used_with_niagara_" + renderer, True)

    def node(self, kind, x, y, **settings):
        node_type = getattr(ue, "MaterialExpression" + kind)
        expr = lib.create_material_expression(self.mat, node_type, x, y)
        for key, value in settings.items():
            expr.set_editor_property(key, value)
        return expr

    @staticmethod
    def wire(src, dst, pin="", out=""):
        if not lib.connect_material_expressions(src, out, dst, pin):
            raise RuntimeError(f"Cannot connect {src} {out} to {dst} {pin}")

    @staticmethod
    def emit(src, prop):
        if not lib.connect_material_property(src, "", prop):
            raise RuntimeError(f"Cannot connect {src} to {prop}")

    def vertex(self, src, x, y):
        expr = self.node("VertexInterpolator", x, y)
        self.wire(src, expr)
        return expr

    def custom(self, label, x, y, code, inputs, output):
        pins = []
        for key in inputs:
            pin = ue.CustomInput()
            pin.set_editor_property("input_name", key)
            pins.append(pin)
        node = self.node("Custom", x, y, description=label, output_type=output, inputs=pins, code=code)
        for key, (src, plug) in inputs.items():
            self.wire(src, node, key, plug)
        return node

    def dynamic(self, index, y, labels):
        param = self.node("DynamicParameter", -1450, y, parameter_index=index, param_names=labels)
        return param, "RGBA"

    def texture(self, name, role, parameter, x, y):
        asset = ue.load_asset(f"/Game/GeneralVFX/World/{name}/{name}_{role}")
        if not asset:
            raise FileNotFoundError(f"{name}_{role}")
        return self.node(
            "TextureObjectParameter", x, y, parameter_name=parameter, texture=asset,
            sampler_type=ue.MaterialSamplerType.SAMPLERTYPE_LINEAR_COLOR,
        )

    def save(self, rgba, x, y, opacity=True):
        rgb = self.node("ComponentMask", x, y, r=True, g=True, b=True, a=False)
        self.wire(rgba, rgb)
        self.emit(rgb, mp.MP_EMISSIVE_COLOR)
        if opacity:
            alpha = self.node("ComponentMask", x, y + 240, r=False, g=False, b=False, a=True)
            self.wire(rgba, alpha)
            self.emit(alpha, mp.MP_OPACITY)
        if errors := lib.recompile_material(self.mat):
            raise RuntimeError(f"{self.key} shader {errors}")
        if not ue.EditorLoadingAndSavingUtils.save_packages([self.mat.get_outermost()], False):
            raise RuntimeError(f"Cannot save {self.key}")


def mesh(name, blend, source):
    """Use local, pre-deformation vertex data in the original Y-up shader."""
    mode = {
        "Solid": ue.BlendMode.BLEND_OPAQUE,
        "Veil": ue.BlendMode.BLEND_TRANSLUCENT,
        "Hot": ue.BlendMode.BLEND_ADDITIVE,
    }[blend]
    g = Graph(name, blend, mode, "mesh_particles")
    surface = g.texture(name, "surface", "SurfaceMap", -1490, -700)
    uv = g.node("TextureCoordinate", -1450, -365)
    particle = g.node("ParticleColor", -1450, 1090)
    p = g.node("PreSkinnedPosition", -1800, 1420)
    n = g.node("PreSkinnedNormal", -1800, 1640)
    vertex = g.vertex(p, -1380, 1420)
    normal = g.vertex(n, -1380, 1640)
    camera = g.node("CameraVectorWS", -1450, 1860)
    inputs = {
        "Surface": (surface, ""),
        "TexCoord": (uv, ""),
        "Special": g.dynamic(0, -150, ["Fx0", "Fx1", "Fx2", "Fx3"]),
        "OriginAndTime": g.dynamic(1, 160, ["CenterX", "CenterY", "CenterZ", "Seconds"]),
    }
    shared = """struct FXSurface {
Texture2D surfaceMap;
SamplerState linearFilter;
float3 rotatePoint(float4 q, float3 v) {
    return v + 2 * cross(q.xyz, cross(q.xyz,v) + q.w*v);
}
""" + source + """
};
FXSurface fxGraph;
fxGraph.surfaceMap = Surface;
fxGraph.linearFilter = SurfaceSampler;
float3 localMeters = LocalVertex.xzy * .01;
"""
    warp = "localMeters"
    if "float3 warp(" in source:
        warp = "fxGraph.warp(localMeters,TexCoord,Special,OriginAndTime.w)"
        deformation = shared + f"return TransformLocalVectorToWorld(Parameters, ({warp} - localMeters).xzy * 100.0);"
        offset = g.custom(
            "Local deformation", -715, -590, deformation,
            {**inputs, "LocalVertex": (p, "")}, types.CMOT_FLOAT3,
        )
        g.emit(offset, mp.MP_WORLD_POSITION_OFFSET)
    inputs.update({
        "Spin": g.dynamic(2, 470, ["QuaternionX", "QuaternionY", "QuaternionZ", "QuaternionW"]),
        "Stretch": g.dynamic(3, 780, ["ScaleX", "ScaleY", "ScaleZ", "ModelIndex"]),
        "TintRGBA": (particle, "RGBA"),
        "LocalVertex": (vertex, ""),
        "LocalNormal": (normal, ""),
        "EyeDir": (camera, ""),
    })
    shading = shared + f"float3 deformed = {warp};" + """
float3 place = (fxGraph.rotatePoint(Spin, deformed.xzy * Stretch.xyz) + .01*OriginAndTime.xyz).xzy;
float3 normalWS = normalize(fxGraph.rotatePoint(Spin, LocalNormal/max(abs(Stretch.xyz), 0.00001))).xzy;
float3 ray = normalize(mul(EyeDir,transpose(GetLocalToWorld3x3(Parameters)))).xzy;
float4 lum = fxGraph.shade(place,localMeters,normalWS,ray,TexCoord,TintRGBA,Special,OriginAndTime.w);
return float4(max(lum.rgb,0),saturate(lum.a));"""
    rgba = g.custom("Surface and emission", -680, 430, shading, inputs, types.CMOT_FLOAT4)
    g.save(rgba, -285, 195, opacity=(blend != "Solid"))


def sheet(name, cols, rows):
    """Share one sorted sprite renderer for camera-facing quads, beams and oriented planes."""
    g = Graph(name, "Sheet", ue.BlendMode.BLEND_ALPHA_COMPOSITE, "sprites")
    atlas = g.texture(name, "sprite", "Atlas", -1600, -810)
    uv = g.node("TextureCoordinate", -1600, -500)
    particle = g.node("ParticleColor", -1600, 1130)
    center = g.node("ParticlePositionWS", -2020, 1620)
    point = g.node("WorldPosition", -2020, 1380)
    eye = g.node("CameraPositionWS", -2020, 1820)
    offset = g.node("Subtract", -1530, 1430)
    rel = g.node("Subtract", -1530, 1730)
    g.wire(point, offset, "A")
    g.wire(center, offset, "B")
    g.wire(eye, rel, "A")
    g.wire(center, rel, "B")
    inputs = {
        "TexCoord": (uv, ""),
        "KindModeFrame": g.dynamic(0, -200, ["Kind", "Additive", "Frame", "Sharpness"]),
        "OriginTime": g.dynamic(1, 110, ["CenterX", "CenterY", "CenterZ", "Time"]),
        "VectorQ": g.dynamic(2, 420, ["AxisX", "AxisY", "AxisZ", "AxisW"]),
        "WidthHeight": g.dynamic(3, 730, ["Width", "Height", "Depth", "Model"]),
    }
    placement = """
float mode=KindModeFrame.x;
float3x3 axes=GetLocalToWorld3x3(Parameters);
// Niagara applies local-to-world to sprite centers, but not billboard sizes.
// Use the same uniform scale as the beam, plane and mesh renderers.
if (mode < 0.5) return Initial*(length(axes[0])-1.0);
float2 uv=TexCoord.xy-float2(.5,.5);
if (mode < 1.5) {
    float3 direction=mul(VectorQ.xyz,axes);
    float3 facing=cross(ViewToCenter, direction);
    facing*=rsqrt(max(dot(facing,facing),1e-15));
    float span=lerp(WidthHeight.x,WidthHeight.y,TexCoord.x)*length(axes[0]);
    return uv.x*direction+uv.y*facing*span-Initial;
}
float3 corner=float3(uv.x*WidthHeight.x,0,-uv.y*WidthHeight.y);
corner+=2*cross(VectorQ.xyz,cross(VectorQ.xyz,corner)+VectorQ.w*corner);
return mul(corner,axes)-Initial;
"""
    position = g.custom(
        "Ribbon and plane placement", -820, 1120, placement,
        {**inputs, "Initial": (offset, ""), "ViewToCenter": (rel, "")}, types.CMOT_FLOAT3,
    )
    g.emit(position, mp.MP_WORLD_POSITION_OFFSET)
    uv_code = """
float3x3 axes=GetLocalToWorld3x3(Parameters);
// Initial is the billboard displacement before WPO, in original centimeters.
float h=OriginTime.z+dot(Initial,axes[2])/max(1.e-6,length(axes[2]));
float f=abs(KindModeFrame.x-1)<.5 ? lerp(WidthHeight.x,WidthHeight.y,TexCoord.x) : 1;
return float2((TexCoord.y-.5)*f,h);
"""
    coord_pins = {k: v for k, v in inputs.items() if k != "VectorQ"}
    coord_pins["Initial"] = (offset, "")
    coords = g.custom(
        "Continuous beam UV and elevation", -1120, -500, uv_code, coord_pins, types.CMOT_FLOAT2,
    )
    continuous = g.vertex(coords, -810, -490)
    pixel = f"float2 grid=float2({cols},{rows});" + """
float2 coord=TexCoord.xy;
float k=KindModeFrame.x;
float w=abs(k-1)<.5 ? lerp(WidthHeight.x,WidthHeight.y,coord.x) : 1;
coord.y=Continuous.x/max(w,1e-5)+0.5;
uint dx,dy;
AtlasMap.GetDimensions(dx,dy);
float2 inset=.5*grid/float2(dx,dy);
float2 sampleUV=lerp(inset,1-inset,saturate(coord));
float a=clamp(KindModeFrame.z,0,grid.x*grid.y-1);
float2 frames=min(floor(a)+float2(0,1),grid.x*grid.y-1);
float2 row=floor(frames/grid.x);
float2 col=frames-grid.x*row;
float4 left=AtlasMap.SampleLevel(AtlasMapSampler,(float2(col.x,row.x)+sampleUV)/grid,0);
float4 right=AtlasMap.SampleLevel(AtlasMapSampler,(float2(col.y,row.y)+sampleUV)/grid,0);
left.rgb*=left.a;
right.rgb*=right.a;
float4 value=lerp(left,right,frac(a));
float factor = k < .5 ? smoothstep(0,max(.001,min(.09*WidthHeight.y,60.0)),Continuous.y) : 1;
value*=TintRGBA.a*factor;
return float4(value.rgb*TintRGBA.rgb, value.a*(1-KindModeFrame.y));
"""
    samples = {
        "AtlasMap": (atlas, ""),
        "TexCoord": (uv, ""),
        "Continuous": (continuous, ""),
        "KindModeFrame": inputs["KindModeFrame"],
        "WidthHeight": inputs["WidthHeight"],
        "TintRGBA": (particle, "RGBA"),
    }
    rgba = g.custom("Interleaved SubUV shading", -520, -280, pixel, samples, types.CMOT_FLOAT4)
    g.save(rgba, -240, -160)
