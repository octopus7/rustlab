// fx.x selects the horizon, ionised shell, differentially rotating disc,
// or a stone. The first three share the same clock and contraction envelope.
fn warp(local:vec3f, uv:vec2f, fx:vec4f, t:f32) -> vec3f {
    if fx.x > 1.5 && fx.x < 2.5 {
        let a = uv.x * 6.2831853 + fx.y;
        let fold = 0.105 * sin(2.0*a - 1.95*uv.y) + 0.061 * sin(4.0*a - 4.82*uv.y);
        let tide = smoothstep(1.05, 3.65, uv.y);
        return local + vec3f(0.0, fold * tide + 0.08 * sin(a + t), 0.0);
    }
    return local;
}

fn ion_spectrum(k:f32) -> vec3f {
    let red = vec3f(1.69, 0.245, 0.036);
    let blue = vec3f(0.014, 0.56, 1.05);
    return mix(blue, red, smoothstep(-0.35, 0.54, k));
}

fn shade(p:vec3f, local:vec3f, n:vec3f, v:vec3f, uv:vec2f, c:vec4f, fx:vec4f, t:f32) -> vec4f {
    if fx.x < 1.5 {
        let dir = normalize(local);
        let d = dot(v,dir);
        if d <= 0.0 { return vec4f(0.0); }
        // Perpendicular distance from this view ray to the centre in units
        // of the physical radius, independent of focal length or orbit angle.
        let axis = dir - d * v;
        let r = length(axis) * select(1.0, 2.32, fx.x > 0.5);
        let a = atan2(axis.y, axis.x + 0.000001) * 0.15915494;
        let chroma = ion_spectrum(-axis.x + 0.31*axis.y + 0.14*sin(12.56637*a + fx.y));
        let hot = mix(chroma, vec3f(1.0, 1.07, 1.1), 0.61 + 0.34 * fx.w);
        let phase = a + fx.y * 0.084;
        if fx.x < 0.5 {
            let film = tile(vec2f(phase * 2.0, r * 0.48 + 0.13*t));
            let fres = pow(r, 17.0);
            let line = pow(r, 92.0);
            let pupil = vec3f(0.0005, 0.00063, 0.002) + chroma * film.r * pow(r, 6.0) * 0.042;
            return vec4f(pupil + chroma * fres * 0.58 + hot * line * 5.45, c.a);
        }
        let z = r - 1.0;
        if z < -0.013 { return vec4f(0.0); }
        let stirred = tile(vec2f(phase * 3.0 - 0.36*z, r + 0.27 * fx.y));
        let lace = tile(vec2f(phase * 6.0 - 0.41*z + 0.055 * stirred.g, r*0.42 + fx.y * 0.19));
        let d1 = abs(z - 0.024 * (stirred.r - 0.32));
        let sparkle = (0.13 + 0.93 * stirred.r) * (0.64 + 0.92 * lace.g);
        let glare = 4.52 * exp(-61.0*d1) + 0.36 * exp(-126.0 * abs(z - 0.087));
        let corona = (1.69 * exp(-10.3*d1) + 0.29 * exp(-3.96*d1)) * sparkle;
        let streaks = 0.24 * pow(lace.r, 3.0) * exp(-3.72*d1);
        return vec4f(hot * glare * (0.54 + sparkle) + chroma * (corona + streaks),
            c.a * (1.0 - smoothstep(1.96, 2.28, r)));
    }
    if fx.x < 2.5 {
        let r = uv.y;
        // Short inner orbital period, wrinkled sheet, long outer streamers.
        let wind = fx.y * 0.26 / sqrt(r) - 0.136 * r;
        let eddy = tile(vec2f(uv.x + wind, 0.47*r + 0.12*fx.y));
        let detail = tile(vec2f(2.0 * (uv.x + wind) + 0.02*eddy.g,
            2.23*r + 0.21*eddy.r + 0.11*fx.y));
        let plume = tile(vec2f(4.0 * (uv.x + wind) - 0.11*t, 4.51*r + detail.r*0.14));
        let phase = uv.x * 6.2831853 + 0.27 * sin(t*2.32);
        let tint = ion_spectrum(-cos(phase) - 0.18*sin(phase) + 0.54*(eddy.r - 0.5));
        let dr = r - 1.12;
        let w = dr + 0.058 * (eddy.r - 0.5) + 0.011 * (plume.r - 0.5);
        let molten = exp(-9.6*abs(w)) + 0.56 * exp(-44.0*abs(w - 0.23));
        let trails = 0.11 + 0.76 * detail.r * plume.r + 0.64 * detail.g + 0.27 * plume.g;
        let bands = 0.17 + 0.83 * smoothstep(0.18, 0.87, eddy.r + 0.26 * detail.r - 0.07*r);
        let sparsity = (1.0 - smoothstep(1.71, 3.81, r)) * smoothstep(0.93, 1.03, r);
        let hot = mix(tint, vec3f(1.0, 0.94, 0.78), 0.46);
        let rays = trails * bands * exp(-0.98 * dr);
        let energy = tint * rays * 1.68 + hot * molten * (0.25 + 1.01 * trails);
        return vec4f(energy, c.a * sparsity);
    }

    // Stone faces pick up the light of the closest side of the split disc.
    let base = tile(uv * 0.73 + fx.w * 0.5);
    let shale = tile(uv * 2.4 + fx.w);
    let basalt = (0.17 + 0.53*base.b + 0.32*base.r + 0.21*shale.b) * (1.0 - 0.43*base.a);
    let sun = max(0.0, dot(n, normalize(vec3f(-0.64, 0.65, -0.4))));
    let to_core = vec3f(-p.x, fx.y - p.y, -p.z);
    let direct = max(0.0, dot(n, to_core) * inverseSqrt(max(dot(to_core,to_core), 0.00001)));
    let edge = pow(max(0.0, 1.0 - abs(dot(v,n))), 3.0);
    let energy = fx.z * (1.9 / (0.6 + dot(to_core, to_core)));
    let light = ion_spectrum(-p.x * 0.56 + 0.11 * (p.y - fx.y));
    let fill = vec3f(0.21, 0.245, 0.33) + vec3f(0.91, 0.81, 0.69) * sun;
    let bounce = light * energy * (0.43 + 0.72*shale.b) * (0.61 * direct + 0.64 * edge);
    let fracture = light * energy * base.a * smoothstep(0.21, 0.84, shale.r) * 1.24;
    return vec4f(c.rgb * basalt * fill + bounce + fracture, c.a);
}
