// The hidden part of each strip sits just below the terrain. The fracture
// opens at its centre before the shoulders flex up and settle back.
fn warp(local:vec3f, uv:vec2f, fx:vec4f, t:f32) -> vec3f {
    if fx.x < 0.5 { return local; }
    let age = t - uv.x - abs(uv.y) * 0.024;
    let opened = smoothstep(-0.025, 0.065, age);
    let dt = max(0.0, age);
    let flex = 0.44 * sin(15.0 * dt) * exp(-3.8 * dt);
    let height = local.y + flex * max(0.0, local.y - 0.03);
    return vec3f(local.x, mix(-0.022, height, opened), local.z);
}

fn shade(p:vec3f, local:vec3f, n:vec3f, v:vec3f, uv:vec2f, c:vec4f, fx:vec4f, t:f32) -> vec4f {
    let isFault = fx.x > 0.5;
    let coords = select(uv, p.xz * 0.68 + vec2f(fx.z, p.y * 0.66), isFault);
    let rock = tile(coords);
    let flecks = tile(2.31 * coords.yx + vec2f(0.36,0.57));
    let sun = normalize(vec3f(-0.64, 0.65, -0.4));
    let diffuse = max(0.0, dot(n, sun) + (rock.g - 0.5) * 0.45);
    let surface = max(0.09, 1.78 * rock.r + 0.48 * (flecks.r - 0.2) - 0.61 * rock.b);
    let sky = vec3f(0.17, 0.23, 0.36) * (0.72 + 0.39 * n.y);
    let light = vec3f(1.22, 1.06, 0.85) * diffuse + sky;
    let glint = smoothstep(0.59,0.88,rock.a) * diffuse * 0.16;
    let base = (surface * c.rgb * light + glint) * (0.56 + 0.44 * smoothstep(0.0,0.21,p.y));
    let orange = vec3f(3.86, 1.06, 0.102);
    if !isFault {
        let litEdge = max(0.0, 0.35 - n.y) + 0.78 * rock.b;
        let reflected = orange * fx.y * litEdge * (0.041 + 0.12 * flecks.a);
        return vec4f(base + reflected, c.a);
    }

    let dt = max(0.0, t - uv.x);
    if fx.x > 1.5 {
        let lip = smoothstep(0.68,1.0,uv.y) * rock.r;
        let ember = rock.b * 0.083 * exp(-dt * 5.1);
        return vec4f(vec3f(0.013,0.009,0.011) + 0.18 * lip + ember * orange, c.a);
    }
    let k = (0.021 + 0.89 * exp(-1.05 * dt) + 0.31 * exp(-5.4 * dt)) * fx.y;
    let ore = tile(coords * 0.27 + vec2f(0.07,0.15));
    let offset = (rock.r - 0.52) * 0.45 + (flecks.g - 0.48) * 0.27;
    let depth = abs(uv.y + offset);
    let voidRock = vec3f(0.008, 0.005, 0.006) * (0.34 + rock.r);
    let cavity = mix(voidRock, base, smoothstep(0.72,1.56,depth));
    let vent = 0.61 + 0.76 * (ore.g - 0.5) + 0.36 * (rock.a - 0.38);
    let mask = smoothstep(0.26,0.63,ore.r + 0.92 * (rock.g-0.5) + 0.29 * uv.y);
    let seam = 1.0 - smoothstep(0.019,0.23,abs(depth - vent));
    let sliver = 1.0 - smoothstep(0.011,0.109,abs(uv.y + offset * 1.63 + ore.g - 0.47));
    let wall = smoothstep(0.07,0.71,depth) * (1.0 - smoothstep(0.72,1.15,depth));
    let chips = max(rock.b,0.57*flecks.b) * (1.0 - smoothstep(0.61,1.27,depth));
    let heat = (0.04 + 1.07*mask)*seam + 0.46*sliver + 0.31*chips + 0.013*wall;
    let fire = heat * k * (0.015 + 1.46 * smoothstep(0.27,0.72,flecks.r));
    let white = vec3f(1.4,1.27,0.56) * smoothstep(0.63,1.24,fire);
    return vec4f(cavity + fire * orange + white, c.a);
}
