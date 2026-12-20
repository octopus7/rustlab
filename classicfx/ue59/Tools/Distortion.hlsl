// The director supplies the active lens and world-space basis on every frame.
// Convert UE centimetres to the baked vertices' local metres, including the
// uniform actor scale in Transform.w. The world room scale is already baked in.
#if POST_PROCESS_MATERIAL && NEEDS_SCENE_TEXTURES
const float2 fxSize = float2(1280.0, 720.0);
const float fxTau = 6.28318530718;
float2 fxUV = GetViewportUV(Parameters);
if (FxStrength <= 0.0 || FxFocal <= 0.0)
    return FxOriginal.rgb;

const float3 fxSigns = float3(1.0, 1.0, -1.0);
float3 FxForward = FxCamForward.yzx * fxSigns;
float3 FxRight = FxCamRight.yzx * fxSigns;
float3 FxDown = -FxCamUp.yzx * fxSigns;
float3 FxFireEye = (FxCamPosition.yzx - FxFireTransform.yzx) * fxSigns * FxFireTransform.w;
float3 FxSlamEye = (FxCamPosition.yzx - FxSlamTransform.yzx) * fxSigns * FxSlamTransform.w;
float3 FxWindEye = (FxCamPosition.yzx - FxWindTransform.yzx) * fxSigns * FxWindTransform.w;
float2 fxPixel = (fxUV - 0.5) * fxSize;
float2 fxScreen = fxPixel / FxFocal;
float3 fxRay = FxForward + FxRight * fxScreen.x + FxDown * fxScreen.y;
// Align the plumes with projected world up even when the camera banks.
float2 fxRise = float2(FxRight.y, FxDown.y) - FxForward.y * fxScreen;
fxRise /= max(length(fxRise), 1e-5);
float2 fxAcross = float2(-fxRise.y, fxRise.x);
float2 fxOffset = float2(0.0, 0.0);
float fxCycle = frac(FxSeconds / FxLoop);

// Sample the nearest baked frame, as AClassicFXActor::Sample does.
float3 fxRepeats = float3(FxFireClock.y, FxSlamClock.y, FxWindClock.y);
float3 fxFrames = float3(FxFireClock.z, FxSlamClock.z, FxWindClock.z);
float3 fxPhase = frac(floor(fxCycle * fxRepeats * fxFrames + 0.5) / fxFrames);

{
    // Match the flight path, the 82% initial phase and the overlap of the
    // cooling impact with the next charge from fireball.rs.
    float phase = fxPhase.x;
    float travel = min(3.5 / FxFireParam.x, 0.74 * FxFireClock.x);
    float elapsed = frac(phase + 0.82 * travel / FxFireClock.x) * FxFireClock.x;
    float age = saturate((elapsed - travel) / (FxFireClock.x - travel));
    float u = saturate(elapsed / travel);
    float spread = 1.0 - pow(1.0 - age, 4.0);
    float3 head = float3(-2.2 + 3.5 * u, 1.29 - 0.18 * u - 0.83 * u * u, 0.86 * u - 0.43);
    float intensity = 1.0 - smoothstep(0.0, 0.60, age);
    if (age > 0.60)
    {
        head = float3(-2.2, 1.29, -0.43);
        intensity = smoothstep(0.60, 1.0, age);
        spread = 0.0;
        u = 0.0;
    }
    float3 rel = head - FxFireEye;
    float depth = dot(rel, FxForward);
    float pixelsPerMeter = FxFocal / max(depth, 0.01);
    float2 center = float2(dot(rel, FxRight), dot(rel, FxDown)) * pixelsPerMeter;
    float radius = (FxFireParam.y + 0.48 * FxFireParam.z * spread) * pixelsPerMeter;
    float2 delta = (fxPixel - center) / radius;
    float2 q = float2(dot(delta, fxAcross), -dot(delta, fxRise));
    // Strongest refraction in the air just above the flame. Preserve the hot core.
    float2 plume = float2(q.x + 0.16 * u, (q.y + 0.58) * 0.72);
    float zone = (1.0 - smoothstep(0.95, 1.88, length(plume))) * smoothstep(0.1, 0.75, length(q));
    float t = phase * fxTau;
    float flutter = sin(q.x * 5.4 + q.y * 3.1 + t * 4.0);
    float drift = sin(q.y * 8.3 + t * 6.0 + 1.6 * flutter);
    float2 heat = float2(2.50 * drift + 1.30 * flutter, 1.30 * cos(q.x * 7.0 + t * 3.0 + drift));
    fxOffset += (fxAcross * heat.x - fxRise * heat.y) * (zone * intensity * step(0.01, depth));
}
if (fxRay.y < -1e-4 && FxSlamEye.y > 0.0)
{
    // Intersect the camera ray with the actor's local ground plane. The radial
    // derivative gives the screen normal even far from the optical axis.
    float elapsed = frac(fxPhase.y + 0.22 / FxSlamClock.x) * FxSlamClock.x;
    float radius = min(2.4, elapsed * FxSlamParam);
    float fade = smoothstep(0.0, 0.12, radius) * (1.0 - smoothstep(0.0, 0.23, elapsed - 2.4 / FxSlamParam));
    float2 ground = FxSlamEye.xz - fxRay.xz * (FxSlamEye.y / fxRay.y);
    float2 gradient = float2(
        dot(ground, FxRight.xz - fxRay.xz * (FxRight.y / fxRay.y)),
        dot(ground, FxDown.xz - fxRay.xz * (FxDown.y / fxRay.y)));
    float band = (length(ground) - radius) / 0.18;
    float crest = exp(-0.5 * band * band);
    float wake = exp(-0.5 * (band + 1.8) * (band + 1.8));
    fxOffset -= gradient / max(length(gradient), 1e-5) * (4.9 * fade * (crest - 0.60 * wake));
}
{
    // Find the point of closest approach to the funnel axis, then refine
    // its height with the same swaying centre as the baked wind ribbons.
    float phase = fxPhase.z;
    float invLenSq = 1.0 / max(dot(fxRay.xz, fxRay.xz), 1e-6);
    float t = -dot(FxWindEye.xz, fxRay.xz) * invLenSq;
    float u = saturate((FxWindEye.y + t * fxRay.y) / 2.8);
    float a = 6.0 * u - fxTau * phase;
    float2 axis = float2(sin(a), cos(a)) * (0.26 * u * (1.0 - u));
    t += dot(axis, fxRay.xz) * invLenSq;
    u = saturate((FxWindEye.y + t * fxRay.y) / 2.8);
    float2 radial = FxWindEye.xz + t * fxRay.xz - axis;
    float2 tangent = float2(-fxRay.z, fxRay.x) * sqrt(invLenSq);
    float radius = 0.42 * (1.0 + (FxWindParam.y - 1.0) * u * (0.58 + 0.42 * u));
    float x = dot(radial, tangent) / radius;
    float envelope = smoothstep(0.0, 0.10, u) * (1.0 - smoothstep(0.90, 1.0, u))
        * (1.0 - smoothstep(0.78, 1.32, abs(x)));
    float spin = radians(FxWindParam.x * FxWindClock.x * phase);
    float twist = spin - fxTau * 2.62 * (u + 0.027 * sin(fxTau * u)) - 1.1 * x
        - atan2(FxWindEye.x, FxWindEye.z);
    float2 wind = float2(3.1 * cos(twist) + 0.85 * sin(2.0 * twist), -1.15 * x - 0.90 * sin(twist));
    fxOffset += (fxAcross * wind.x - fxRise * wind.y) * (envelope * step(0.01, t));
}

// Composite overlapping regions in the same world before sampling the scene.
fxOffset *= FxStrength;
float magnitude = length(fxOffset);
if (magnitude < 0.001)
    return FxOriginal.rgb;
fxOffset *= min(1.0, 5.0 / magnitude);
float2 sourceUV = ViewportUVToSceneTextureUV(fxUV + fxOffset / fxSize, PPI_PostProcessInput0);
sourceUV = ClampSceneTextureUV(sourceUV, PPI_PostProcessInput0);
return SceneTextureLookup(Parameters, sourceUV, PPI_PostProcessInput0, true).rgb;
#else
return FxOriginal.rgb;
#endif
