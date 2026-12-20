// UE custom material expression. Match src/scene.wgsl's premultiplied output.
// UV1..3 retain HDR emission and three material parameters. Vertex RGB contains
// the primitive kind and the high and low bytes of the last parameter (Q6.10).
uint3 cfxBytes = (uint3)round(saturate(CfxPacked.rgb) * 255.0);
uint cfxKind = cfxBytes.r;
float cfxW = float((cfxBytes.g << 8u) | cfxBytes.b) / 1024.0;
float4 cfxP = float4(CfxData2.y, CfxData3.xy, cfxW);
float3 cfxEmission = float3(CfxData1.xy, CfxData2.x) * CfxGain;
float2 cfxUV = CfxData0.xy;
float2 cfxFootprint = max(fwidth(cfxUV), 1e-6);

if (cfxKind == 7u)
{
    float2 d = abs(frac(2.0 * cfxUV + 0.5) - 0.5) / (2.0 * cfxFootprint);
    float grid = 1.0 - smoothstep(0.0, 1.05, min(d.x, d.y));
    float fade = 1.0 - smoothstep(1.2, 6.6, length(cfxUV));
    return float4(cfxEmission * grid * fade, 0.0);
}
if (cfxKind == 10u)
{
    float coverage = saturate(cfxP.x);
    return float4(cfxEmission * coverage, coverage);
}

uint cfxWidth, cfxHeight;
CfxAtlas.GetDimensions(cfxWidth, cfxHeight);
float2 cfxTexel = 1.0 / float2(cfxWidth, cfxHeight);
if (cfxKind >= 3u && cfxKind <= 6u)
{
    // Slide inside the chosen quadrant while keeping the blade on a fixed fan.
    float2 blade = cfxUV * 2.0;
    uint tile = cfxKind - 3u;
    float2 startUV = float2(tile & 1u, tile >> 1u) * 0.5 + cfxTexel * 0.5;
    float2 uv = startUV + float2(frac(blade.x - cfxP.x), saturate(blade.y)) * (0.5 - cfxTexel);
    float gate = smoothstep(cfxP.z, cfxP.y, blade.x)
        * (1.0 - smoothstep(cfxP.y - cfxP.w, cfxP.y, blade.x));
    float dy = cfxFootprint.y / 3.0;
    float2 lo = float2(uv.x, max(uv.y - dy, startUV.y));
    float2 hi = float2(uv.x, min(uv.y + dy, startUV.y + 0.5 - cfxTexel.y));
    float3 taps = float3(CfxAtlas.SampleLevel(CfxAtlasSampler, lo, 0).r,
                         CfxAtlas.SampleLevel(CfxAtlasSampler, uv, 0).r,
                         CfxAtlas.SampleLevel(CfxAtlasSampler, hi, 0).r);
    return float4(cfxEmission * (dot(taps, taps) / 3.0) * gate, 0.0);
}

float cfxDensity;
if (cfxKind == 8u || cfxKind == 9u)
{
    // Two 16-frame flames and one 32-frame smoke animation occupy the
    // upper-left quadrant. Never interpolate across animation boundaries.
    uint frameA = (uint)cfxW;
    uint lastFrame = frameA >= 32u ? 63u : (frameA >= 16u ? 31u : 15u);
    uint frameB = min(frameA + 1u, lastFrame);
    float2 inset = 4.5 * cfxTexel;
    float2 localUV = inset + saturate(cfxUV * 2.0) * (1.0 / 16.0 - 2.0 * inset);
    float2 coordA = float2(frameA & 7u, frameA >> 3u) / 16.0 + localUV;
    float2 coordB = float2(frameB & 7u, frameB >> 3u) / 16.0 + localUV;
    float a = CfxAtlas.SampleLevel(CfxAtlasSampler, coordA, 0).r;
    float b = CfxAtlas.SampleLevel(CfxAtlasSampler, coordB, 0).r;
    cfxDensity = lerp(a * a, b * b, frac(cfxW));
}
else
{
    float m = CfxAtlas.SampleLevel(CfxAtlasSampler, cfxUV, 0).r;
    cfxDensity = m * m;
    if (cfxKind == 0u)
        return float4(cfxEmission * cfxDensity, 0.0);
}

if (cfxKind == 1u || cfxKind == 8u)
{
    // Reconstruct the two neighboring UNORM8 samples of render.rs::heat_ramp.
    float heat = saturate(cfxP.x - cfxP.z * (1.0 - cfxDensity));
    float coord = clamp(heat * 256.0 - 0.5, 0.0, 255.0);
    const float4 cold = float4(0.05, 0.001, 0.002, 0.00);
    const float4 red = float4(0.74, 0.006, 0.007, 0.25);
    const float4 orange = float4(1.00, 0.095, 0.003, 0.50);
    const float4 amber = float4(1.00, 0.600, 0.016, 0.72);
    const float4 yellow = float4(1.00, 0.950, 0.480, 0.86);
    const float4 hot = float4(0.28, 0.720, 1.000, 1.00);
    float3 samples[2];
    [unroll]
    for (int tap = 0; tap < 2; ++tap)
    {
        float t = min(floor(coord) + tap, 255.0) / 255.0;
        float4 a, b;
        if (t <= red.w)         { a = cold;   b = red; }
        else if (t <= orange.w) { a = red;    b = orange; }
        else if (t <= amber.w)  { a = orange; b = amber; }
        else if (t <= yellow.w) { a = amber;  b = yellow; }
        else                    { a = yellow; b = hot; }
        // Use glam's weighted sum before rounding to the nearest byte.
        precise float weight = (t - a.w) / (b.w - a.w);
        precise float3 rgb = a.rgb * (1.0 - weight) + b.rgb * weight;
        samples[tap] = floor(rgb * 255.0 + 0.5) / 255.0;
    }
    float3 color = lerp(samples[0], samples[1], frac(coord));
    float coverage = cfxKind == 8u ? saturate(CfxData1.x * cfxDensity) : 0.0;
    return float4(color * cfxDensity * cfxP.y * CfxGain, coverage);
}
float cfxOpacity = saturate(cfxP.x * cfxDensity);
return float4(cfxEmission * cfxOpacity, cfxOpacity);
