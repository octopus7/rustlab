float TimeSeconds = Playhead >= 0.0 ? Playhead : Elapsed;
int TrackIndex = ParticleNumber;
bool InRange;
int LayerIndex, KindIndex, ModelIndex, BlendFlags;
float3 PointCm, EndCm, SizeOrScale;
float4 Orientation, Tint, Params;
float RollRad, AtlasFrame;
// READER
float layerGain=1;
// LAYER_WEIGHTS
Tint *= max(float4(0,0,0,0), ColourMultiplier);
Tint.a *= saturate(layerGain);
bool show = InRange && Tint.a > 0.0001 && (SelectLayer < 0 || SelectLayer == LayerIndex);
int glow = BlendFlags & 1;
DrawGroup = -1;
LocationCm = PointCm;
Colour = Tint;
Colour.rgb = Colour.rgb * max(0.0, Brightness);
Dimensions = SizeOrScale.xy;
Tile = 0.0;
SpinDegrees = -RollRad * 57.2957795;
// System State ends the one-shot even if a fixed playhead was supplied.
Keep = Elapsed < 4.0 || Playhead >= 0;
AxisUp = float3(0,0,1);
AxisFacing = float3(0,1,0);
ObjectModel = ModelIndex;
ObjectRotation = Orientation;
ObjectScale = SizeOrScale;
FxControl = Params;
CenterTime = float4(PointCm,TimeSeconds);
ModelPose = Orientation;
ModelShape = float4(SizeOrScale,float(ModelIndex));
if (show) {
    if (KindIndex == 0) {
        DrawGroup = glow;
    }
    else if (KindIndex == 1) {
        float3 delta = EndCm - PointCm;
        float lengthCM = length(delta);
        if(lengthCM > 0.0001) {
            LocationCm = (PointCm + EndCm)*0.5;
            Dimensions = float2(lengthCM, max(SizeOrScale.x,SizeOrScale.y));
            AxisUp = delta / lengthCM;
            SpinDegrees = 0;
            DrawGroup = 2+glow;
        }
    }
    else if (KindIndex == 2) {
        float3 axis = Orientation.xyz;
        AxisUp += 2.0 * cross(axis,cross(axis,AxisUp)+Orientation.w*AxisUp);
        AxisFacing += 2.0 * cross(axis,cross(axis,AxisFacing)+Orientation.w*AxisFacing);
        SpinDegrees = 0;
        DrawGroup = 4+glow;
    }
    else if (KindIndex == 3 && ModelIndex >= 0) {
        DrawGroup = glow != 0 ? 8 : ((Tint.a >= 0.999 && (BlendFlags & 2) == 0) ? 6 : 7);
    }
}
// Shared alpha-composite sheet preserves sorting across sprites, beams and planes.
if (DrawGroup >= 0 && DrawGroup < 6) {
    DrawGroup = 0;
    FxControl = float4(float(KindIndex),float(glow),AtlasFrame,0);
    if(KindIndex == 1) ModelPose = float4(EndCm - PointCm,0);
}
if (DrawGroup < 0) {
    Colour = 0;
    ObjectScale = float3(1,1,1);
    Dimensions = 0;
}
