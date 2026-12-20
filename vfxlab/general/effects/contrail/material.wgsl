fn warp(local:vec3f, uv:vec2f, fx:vec4f, t:f32) -> vec3f {
    if (fx.x < 0.5) { return local; }
    let b = uv.x;
    let a = clamp(t - b, 0.0, 2.1);
    let phi = 6.2831853 * uv.y;
    let tangent = vec2f(cos(phi),sin(phi));
    let flow = tile(vec2f(b*0.82 - a*0.27 + fx.y*0.1,uv.y + fx.z*0.13 - a*0.28));
    let swell = (0.46 + 1.1 * flow.g) * (0.051 + 0.38*a);
    let twist = fx.y * (b*19.0 - a*7.4 + a*a*2.1) + fx.z*3.14159;
    let radius = select(swell, swell*0.34, fx.z > 0.5);
    let separation = select(0.0, (0.044+a*0.73)*(0.79 + 0.16*cos(b*14.0)), fx.z > 0.5);
    let drift = vec3f(0.35 + 0.18*sin(5.3*b), 0.24*sin(7.0*b) - 0.25*a, 0.25*cos(11.0*b) + 0.47*a);
    let puff = tangent*(radius-0.08) + vec2f(cos(twist),sin(twist))*separation;
    return local + vec3f(0.0,puff) + a*drift;
}

fn contrailNormal(q:vec3f, euler:vec3f) -> vec3f {
    let s = sin(euler);
    let c = cos(euler);
    let y = c.x*q.y-s.x*q.z;
    let z = s.x*q.y+c.x*q.z;
    let x = c.y*q.x+s.y*z;
    return normalize(vec3f(c.z*x-s.z*y,s.z*x+c.z*y,c.y*z-s.y*q.x));
}

fn shade(p:vec3f, local:vec3f, n:vec3f, v:vec3f, uv:vec2f, c:vec4f, fx:vec4f, t:f32) -> vec4f {
    let sun = normalize(vec3f(-0.64, 0.65, -0.4));
    let nl = dot(n,sun);
    if (fx.x > 0.5) {
        let b = uv.x;
        let a = max(t - b, 0.0);
        let flow = tile(vec2f(b*0.82 - a*0.27 + fx.y*0.1, uv.y + fx.z*0.13 - a*0.28));
        let hair = tile(vec2f(b*2.3 + 0.21*a, uv.y*2.0 - a*0.4 + flow.g*0.18));
        let fade = smoothstep(-0.68,0.065,b) * smoothstep(0.0, 0.014, a) * (1.0-smoothstep(0.16,1.68,a)) * (1.0-smoothstep(3.35,3.885,b));
        let density = 0.57*flow.g + 0.23*hair.b + 0.20*flow.a;
        let breakup = smoothstep(0.21,0.71,density - 0.27*a + 0.33);
        let body = 0.05 + 0.95*smoothstep(0.0, 0.84, abs(dot(v,n)));
        let under = vec3f(0.16, 0.38, 0.68);
        let lit = vec3f(1.17, 1.21, 1.24);
        let ice = mix(under, lit, clamp(0.17 + nl*0.4 + density*0.65,0.0,1.0));
        let color = ice + vec3f(0.14, 0.45, 0.81)*exp(-a*6.5);
        let core = 0.72*exp(-2.33*a)+0.19;
        let wisps = 0.51 * (1.0-smoothstep(0.17,0.92,a));
        return vec4f(color, c.a * fade * body * breakup * select(core,wisps,fx.z > 0.5));
    }

    let z = abs(local.z);
    let x = local.x;
    let paint = i32(uv.x + 0.5);
    let pearl = vec3f(0.94, 0.973, 1.0);
    let red = vec3f(1.14, 0.082, 0.018);
    let carbon = vec3f(0.023,0.046,0.085);
    let rib = z + 0.53*x;
    let seam = abs(fract(x*1.3 + z*0.44) - 0.5);
    let grain = tile(local.xz*0.29 + local.yy*0.15);
    var base = pearl;
    if (paint == 8) {
        if (rib > 2.46 || z > 3.71 || (rib > 1.84 && rib < 2.13)) { base = red; }
        if ((rib > 1.59 && rib < 1.75) || z > 4.46 || x < -1.53 - 0.32*z) { base = carbon; }
        if (z > 3.77 && z < 3.86) { base = pearl; }
    }
    if (paint == 0) {
        if (local.y < -0.17 + 0.024*x || (local.y > 0.37 && z > 0.34)) { base = carbon; }
        if ((abs(local.y + 0.111) < 0.047 && x > 0.1) || x > 4.37) { base = red; }
        if (local.y < -0.31 && abs(z+0.068*x-0.31) < 0.042) { base = red; }
        if (z < 0.23 && x < -1.11 && x > -2.39) {
            base = mix(carbon, pearl, smoothstep(0.36,0.59,fract(x*4.58)));
        }
    }
    if (paint == 1) { base = select(red, pearl, local.y > 1.24 && local.y < 1.34); }
    if (paint == 2 || paint == 3) { base = carbon; }
    if (paint == 5) { base = vec3f(0.11,0.16,0.225); }
    if (paint == 4 || paint == 6) { return vec4f(vec3f(3.0, 5.4, 6.7), c.a); }
    var normal = n;
    if (paint == 3) {
        let aft = x-1.13;
        let dome = vec3f(aft*0.091+0.041, 1.45*(local.y-0.55+0.1*aft+0.052*aft*aft), local.z);
        normal = normalize(mix(n,contrailNormal(dome,fx.yzw),0.94));
    }
    let sight = reflect(-v,normal);
    let glint = max(dot(sight,sun), 0.0);
    let fresnel = pow(1.0-clamp(abs(dot(normal,v)),0.0,1.0), 3.5);
    let sky = mix(vec3f(0.12,0.18,0.3), vec3f(0.34,0.58,1.04), smoothstep(-0.38,0.86,sight.y));
    let gold = vec3f(1.4,0.69,0.29)*exp(-abs(sight.y-0.04)*9.0);
    if (paint == 3 && abs(x + 0.41*local.y - 1.22) > 0.032) {
        return vec4f(0.18*sky + 0.87*gold + (sky+gold)*fresnel + vec3f(4.2*pow(glint,78.0)), c.a);
    }
    let join = abs(fract(z*1.4-0.35*x)-0.5);
    let panels = (0.87 + 0.15*grain.r) * (0.71 + 0.29*smoothstep(0.0,0.023,seam)) * (0.81 + 0.19*smoothstep(0.0,0.018,join));
    let light = vec3f(0.27,0.34,0.48) + vec3f(1.07,0.91,0.73)*max(nl,0.0);
    let reflection = (sky+gold)*(0.08 + fresnel*0.56) + vec3f(1.72,1.43,1.08)*pow(glint,44.0);
    let occlusion = select(1.0, 0.65+0.35*smoothstep(1.16,2.27,z), paint == 8);
    return vec4f(c.rgb*(base*panels*light*occlusion + reflection), c.a);
}
