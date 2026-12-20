// Body of a GPU Custom HLSL node. MotionMap is a Niagara Texture data interface.
// Inputs:  MotionMap, TrackIndex (int), TimeSeconds (float)
// Outputs: InRange (bool), LayerIndex, KindIndex, ModelIndex, BlendFlags (int),
//          PointCm, EndCm, SizeOrScale (float3), Orientation, Tint, Params (float4),
//          RollRad, AtlasFrame (float).
// Keep TrackIndex stable throughout the clip. Inactive tracks may start later.
InRange = false;
LayerIndex = -1;
KindIndex = -1;
ModelIndex = -1;
BlendFlags = 0;
PointCm = EndCm = SizeOrScale = float3(0, 0, 0);
Orientation = float4(0, 0, 0, 1);
Tint = Params = float4(0, 0, 0, 0);
RollRad = AtlasFrame = 0;

int gsTracks = 0;
int gsCurveKeys = 0;
int gsKey = 0;
precise float gsSample = 0;
float gsWeight = 0;
float gsMaster = 1;
float2 gsPrev = float2(0, 0);
float3 gsK[7];
[unroll] for (int gsInit = 0; gsInit < 7; ++gsInit) gsK[gsInit] = 0;

// One header, three descriptor groups, two seven-group keys and the master curve.
// 256 groups per row. Each group is four adjacent RGB8 texels, low bytes first.
[loop] for (int gsStep = 0; gsStep < 18 + gsCurveKeys; ++gsStep)
{
    int gsGroup = 0;
    if (gsStep >= 18) gsGroup = 1 + 3 * gsTracks + gsStep - 18;
    else if (gsStep >= 4) gsGroup = gsKey + gsStep - 4;
    else if (gsStep >= 1) gsGroup = 3 * TrackIndex + gsStep;
    int gsX = (gsGroup & 255) * 4;
    int gsY = gsGroup >> 8;
    uint3 gsBits = 0;
    [unroll] for (int gsByte = 0; gsByte < 4; ++gsByte)
    {
        float4 gsTexel;
        MotionMap.LoadTexture2D(gsX + gsByte, gsY, 0, gsTexel);
        gsBits |= uint3(round(saturate(gsTexel.rgb) * 255.0)) << (8 * gsByte);
    }
    float3 gsV = asfloat(gsBits);
    if (gsStep == 0)
    {
        if (gsV.x != 1979.25 || !(gsV.y >= 1 && gsV.y <= 8192) ||
            !(gsV.z >= 0 && gsV.z <= 4096) || TrackIndex < 0 || TrackIndex >= gsV.y) break;
        gsTracks = int(gsV.y);
        gsCurveKeys = int(gsV.z);
    }
    else if (gsStep == 1)
    {
        if (!(gsV.x <= TimeSeconds && TimeSeconds <= gsV.y && gsV.x < gsV.y)) break;
        // Refine the hardware reciprocal before multiplying by the sample count.
        precise float gsNum = TimeSeconds - gsV.x;
        precise float gsDen = gsV.y - gsV.x;
        precise float gsInv = rcp(gsDen);
        precise float gsApprox = gsNum * gsInv;
        precise float gsResidual = mad(-gsApprox, gsDen, gsNum);
        gsSample = saturate(mad(gsResidual, gsInv, gsApprox));
        gsKey = int(gsV.z);
    }
    else if (gsStep == 2)
    {
        int gsCount = int(gsV.x);
        if (gsCount < 2 || gsCount > 513) break;
        precise float gsCursor = gsSample * (gsCount - 1);
        int gsBase = min(int(gsCursor), gsCount - 2);
        gsWeight = gsCursor - gsBase;
        gsKey += gsBase * 7;
        LayerIndex = int(gsV.y);
        KindIndex = int(gsV.z);
    }
    else if (gsStep == 3)
    {
        ModelIndex = int(gsV.x);
        BlendFlags = int(gsV.y) + 2 * int(gsV.z);
    }
    else if (gsStep < 11) gsK[gsStep - 4] = gsV;
    else if (gsStep < 18)
    {
        int gsChannel = gsStep - 11;
        gsK[gsChannel] = lerp(gsK[gsChannel], gsV, gsWeight);
        InRange = gsStep == 17;
    }
    else
    {
        gsMaster = gsV.y;
        if (TimeSeconds <= gsV.x)
        {
            if (gsStep > 18)
                gsMaster = lerp(gsPrev.y, gsV.y, saturate((TimeSeconds - gsPrev.x) / (gsV.x - gsPrev.x)));
            break;
        }
        gsPrev = gsV.xy;
    }
}

if (InRange)
{
    PointCm = gsK[0];
    EndCm = gsK[1];
    SizeOrScale = gsK[2];
    // Interpolate unwrapped source angles first. In Z-up space Q = Qy * Qz * Qx.
    float3 gsS, gsC;
    sincos(-0.5 * gsK[3].xzy, gsS, gsC);
    float4 gsZX = float4(gsC.z * gsS.x, gsS.z * gsS.x, gsS.z * gsC.x, gsC.z * gsC.x);
    Orientation = gsC.y * gsZX + gsS.y * float4(gsZX.z, gsZX.w, -gsZX.x, -gsZX.y);
    RollRad = gsK[3].z;
    Tint = float4(gsK[4], gsK[5].x * gsMaster);
    AtlasFrame = gsK[5].y;
    Params = float4(gsK[5].z, gsK[6]);
}
