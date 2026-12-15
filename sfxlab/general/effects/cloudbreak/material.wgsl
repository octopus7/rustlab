// fx.x selects basalt, overcast, a condensation front or the hot bow.
fn warp(local:vec3f, uv:vec2f, fx:vec4f, t:f32) -> vec3f {
    if fx.x == 1.0 {
        let d = (length(local.xz) - fx.y - 12.0) * 0.052;
        return local - vec3f(0.0, (5.0 + 6.0*fx.z) * exp(-d*d), 0.0);
    }
    if fx.x == 3.0 {
        let stream = sin(uv.x * 175.929 + t*12.0 + uv.y*3.0);
        return local * (1.0 + 0.024*stream*uv.y);
    }
    return local;
}

fn shade(p:vec3f, local:vec3f, n:vec3f, v:vec3f, uv:vec2f, c:vec4f, fx:vec4f, t:f32) -> vec4f {
    if fx.x == 1.0 {
        let wind = vec2f(-1.1, 0.78) * t;
        let flow = tile((local.xz + wind) * 0.0056);
        let clump = tile((local.xz + wind*1.5 + flow.rg*12.0) * 0.0164);
        let cloud = dot(vec3f(flow.r, clump.rg), vec3f(0.56, 0.28, 0.16));
        let depth = length(local.xz) - fx.y + 28.0*(cloud-0.5);
        let hole = mix(1.0, smoothstep(-5.0, 8.0, depth), smoothstep(0.0, 9.0, fx.y));
        let rim = exp(-0.038 * abs(depth-5.0));
        let storm = mix(vec3f(0.018,0.026,0.046), vec3f(0.13,0.17,0.24), smoothstep(0.24,0.77,cloud));
        let light = vec3f(1.9,0.66,0.135)*fx.z + vec3f(0.96,1.13,1.36)*fx.w;
        return vec4f(storm + light * rim * (0.29 + cloud), c.a * hole);
    }
    if fx.x == 2.0 {
        let curl = tile(vec2f(uv.x*6.0, uv.y*0.16 - t*0.2));
        let arc = 1.0 - smoothstep(0.0, 0.31, abs(uv.y - 0.61 - (curl.r-0.5)*0.16));
        let vapor = arc*arc*0.78 + 0.22*sin(3.14159*uv.y);
        return vec4f(c.rgb, c.a * vapor * smoothstep(0.14,0.8,curl.g));
    }
    if fx.x == 3.0 {
        let streak = tile(vec2f(uv.x*8.0, uv.y*0.55 - t*1.38));
        let ablation = tile(vec2f(uv.x*4.0, uv.y*0.85 - t*1.95) + streak.r*0.1);
        let edge = pow(1.0 - min(1.0, abs(dot(n,v))), 2.8);
        let gas = smoothstep(0.22,0.84,streak.g*0.55 + ablation.r*0.45);
        let veil = (0.012 + 1.98*edge + 0.34*gas*gas*gas) * (1.0 - smoothstep(0.51,1.0,uv.y));
        let ion = mix(vec3f(1.94,0.21,0.028), vec3f(6.7,2.76,0.65), gas*gas);
        return vec4f(ion * veil, c.a);
    }

    // Triplanar crust follows the tumbling mass. The windward side stays
    // white hot while the pitted lee face cools to a dull red.
    let q = local*0.57;
    let w = pow(abs(local), vec3f(4.0));
    let crust = (tile(q.yz)*w.x + tile(q.zx)*w.y + tile(q.xy)*w.z) / max(0.001,w.x+w.y+w.z);
    let windward = max(0.0, dot(n, normalize(vec3f(40.0,-65.0,13.0))));
    let contour = pow(1.0-min(1.0,abs(dot(n,v))),3.6);
    let bounce = vec3f(0.15,0.2,0.3) * max(0.0,dot(n,normalize(vec3f(-0.6,0.7,-0.4))));
    let stone = (vec3f(0.031,0.037,0.055) + bounce) * (0.2 + crust.b*crust.b) * crust.r;
    let seam = crust.a * smoothstep(0.22,0.71,crust.r);
    let lava = vec3f(6.4,0.92,0.054) * seam * (0.6 + 1.4*windward);
    let heat = windward * (0.04 + 0.39*crust.g) + contour * (0.12 + windward);
    return vec4f(c.rgb*(stone + fx.y*(lava + vec3f(2.68,0.33,0.026)*heat*heat)), c.a);
}
