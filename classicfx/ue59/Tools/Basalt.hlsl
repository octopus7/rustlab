// World-space basalt flagstones. Coordinates, grooves and relief are in cm.
struct FBasalt
{
    float2 random2(float2 q)
    {
        float3 v = frac(q.xyx * float3(0.1031, 0.1030, 0.0973));
        v += dot(v, v.yzx + 33.33);
        return frac((v.xx + v.yz) * v.zy);
    }

    float grain(float2 q)
    {
        float2 i = floor(q);
        float2 s = frac(q);
        s = s * s * (3.0 - 2.0 * s);
        float a = lerp(random2(i).x, random2(i + float2(1, 0)).x, s.x);
        float b = lerp(random2(i + float2(0, 1)).x, random2(i + 1).x, s.x);
        return lerp(a, b, s.y) * 2.0 - 1.0;
    }

    // Distance to the nearest fissure in a slightly warped stone grain.
    float fissure(float2 q)
    {
        float2 i = floor(q);
        float2 f = frac(q);
        float2 nearest = float2(8.0, 8.0);
        [unroll] for (int y = -1; y <= 1; ++y)
        {
            [unroll] for (int x = -1; x <= 1; ++x)
            {
                float2 offset = float2(x, y);
                float2 d = offset + random2(i + offset) - f;
                float d2 = dot(d, d);
                nearest.y = min(nearest.y, max(nearest.x, d2));
                nearest.x = min(nearest.x, d2);
            }
        }
        return sqrt(nearest.y) - sqrt(nearest.x);
    }
};

FBasalt stone;
float2 p = FloorPosition.xy;
float2 dx = ddx(p);
float2 dy = ddy(p);
float det = dx.x * dy.y - dx.y * dy.x;
float2 filterSize = max(abs(dx) + abs(dy), 0.01);
float pixelSize = max(sqrt(abs(det)), 0.01);

// Vary the cut of every slab independently. Preserve the metre grid at a distance.
float2 cell = floor(p * 0.01 + 0.5);
float2 edge = 50.0 - abs(p - 100.0 * cell);
float2 seed = stone.random2(cell + 3.72);
float2 q = p + seed * 157.0;
float coarse = stone.grain(q * 0.046);
float flakes = stone.grain(q * 0.16 + coarse * 0.27);
float grit = stone.grain(q * 0.62) * (1.0 - smoothstep(0.9, 2.3, pixelSize));
float roughEdge = 0.12 * flakes + 0.14 * grit;
float2 gap = edge - (0.40 + roughEdge);
float2 joint = saturate(min(0.80 / filterSize, 0.5 - gap / filterSize));
float mortar = max(joint.x, joint.y);
float bevel = 1.0 - smoothstep(0.0, 0.88, min(gap.x, gap.y));

// Break up fine cracks and let the small gas pockets disappear below pixel size.
float vein = stone.fissure((q + float2(flakes, coarse) * 1.7 + 0.52 * grit) * 0.043);
float split = (1.0 - smoothstep(0.0, 0.18 + pixelSize, vein * 11.6))
    * smoothstep(0.02, 0.63, coarse - 0.27 * flakes) * saturate(0.42 / pixelSize);
float2 poreUV = q / 1.75;
float2 poreSeed = stone.random2(floor(poreUV));
float2 poreDelta = frac(poreUV) - 0.20 - poreSeed * 0.60;
float r = length(poreDelta * float2(1.85, 1.55));
float radius = 0.09 + 0.29 * poreSeed.x * poreSeed.x;
float pores = (1.0 - smoothstep(radius * 0.6, radius + 0.44 * pixelSize, r))
    * saturate(1.6 * radius / pixelSize) * (1.0 - smoothstep(0.6, 1.6, pixelSize));

float value = 0.97 + (seed.y - 0.5) * 0.34 + 0.13 * coarse + 0.096 * flakes + 0.12 * grit;
value *= 1.0 - 0.58 * pores - 0.62 * split;
value = lerp(value + 0.08 * bevel, 0.16, mortar);

// Recover a world normal from the same height field used to shade the cut edges.
float height = 0.087 * coarse + 0.048 * flakes + 0.025 * grit
    - 0.10 * pores - 0.085 * split - 0.18 * bevel - 0.16 * mortar;
float2 grad = ddx(height) * float2(dy.y, -dy.x) + ddy(height) * float2(-dx.y, dx.x);
grad *= sign(det) / max(abs(det), 1e-5);
return float4(normalize(float3(-clamp(grad, -0.6, 0.6), 1.0)), value);
