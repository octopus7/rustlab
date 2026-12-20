// Project the same ruler onto all three walls. Distances are centimetres.
float3 p = WallPosition.xyz;
float h = max(0.0, p.z);
float u = abs(p.y) > SideLimit - 0.4 ? p.x : p.y;
float2 uv = float2(u, h);
float2 aa = max(fwidth(uv), 0.01);
float2 gridDist = abs(frac(uv / 50.0 + 0.5) - 0.5) * 50.0;
float2 majorDist = abs(frac(uv / 200.0 + 0.5) - 0.5) * 200.0;
float2 fine = 1.0 - smoothstep(0.04, 0.38 + aa * 0.68, gridDist);
float2 mainLines = 1.0 - smoothstep(0.18, 0.68 + aa * 0.65, majorDist);
float2 mark = (1.0 - smoothstep(0.14, 0.55 + aa, gridDist))
            * (1.0 - smoothstep(2.9, 3.6 + aa.yx, gridDist.yx));
float3 wall = lerp(float3(0.046,0.059,0.078),float3(0.115,0.143,0.169),smoothstep(0.0,200.0,h));
wall *= 1.0 - 0.18 * smoothstep(400.0,635.0,abs(u));
wall += max(fine.x,fine.y) * float3(0.050,0.064,0.074);
wall += max(mainLines.x,mainLines.y) * float3(0.085,0.096,0.109);
wall += max(mark.x,mark.y) * float3(0.20,0.23,0.26);

// A continuous centreline, a survey scale and a low, recessed kick plate.
float3 red = float3(0.69,0.066,0.037);
float axis = 1.0 - smoothstep(0.67,1.0 + aa.x,abs(u));
float tick = abs(frac(h / 10.0 + 0.5) - 0.5) * 10.0;
float span = gridDist.y < 2.0 ? 8.0 : 4.3;
float ticks = (1.0 - smoothstep(span,span + aa.x,abs(u)))
            * (1.0 - smoothstep(0.19,0.38 + aa.y,tick));
wall = lerp(wall, red, max(axis,ticks));
float toe = 1.0 - smoothstep(7.5,8.0 + aa.y,h);
wall = lerp(wall,float3(0.012,0.018,0.028),toe);
float led = 1.0 - smoothstep(0.22,0.52 + aa.y,abs(h-5.2));
float segmented = smoothstep(1.5,3.2,gridDist.x);
wall += led * segmented * float3(0.30,0.45,0.52);
float caution = smoothstep(0.42,0.52,frac((u-h) / 10.0));
float band = smoothstep(1.2,1.8,h) * (1.0-smoothstep(4.0,4.6,h));
wall += band * caution * (1.0 - smoothstep(9.0,10.0,majorDist.x)) * float3(0.40,0.155,0.022);
return wall;
