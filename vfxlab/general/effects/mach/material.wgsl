// Each surface is periodic around the flight axis. Two speeds of advection
// keep the billows turning over while the envelope remains attached.
fn machFlow(uv:vec2f, kind:f32, t:f32) -> vec4f {
    let wind = uv*vec2f(0.91,3.0) + vec2f(-0.59*t,0.12*t) + kind*vec2f(0.21,0.15);
    return tile(wind);
}

fn warp(local:vec3f, uv:vec2f, fx:vec4f, t:f32) -> vec3f {
    if (fx.x < 0.5) { return local; }
    let flow = machFlow(uv,fx.x,t);
    let swirl = tile(uv*vec2f(1.21,2.0) - vec2f(0.88*t,0.04*t));
    let wind = select(0.31 + 0.74*uv.x, 1.0, fx.x > 2.5);
    let billow = 0.43*(flow.r-0.5) + 0.14*(flow.g-0.5) + 0.51*(swirl.a-0.5);
    let tear = fx.y*(1.68*(flow.a-0.37) + 0.77*(swirl.r-0.33));
    let shape = select(1.0, 0.23, fx.x > 3.5);
    let dr = (wind*billow + tear) * shape;
    let dx = (swirl.r - 0.5) * (0.34*wind + fx.y*1.21) * shape;
    return local + vec3f(dx, normalize(local.yz)*dr);
}

// Rotate a curved cockpit normal through the same attitude as the airframe.
fn machNormal(q:vec3f, euler:vec3f) -> vec3f {
    let s = sin(euler);
    let c = cos(euler);
    let y = c.x*q.y-s.x*q.z;
    let z = s.x*q.y+c.x*q.z;
    let x = c.y*q.x+s.y*z;
    return normalize(vec3f(c.z*x-s.z*y,s.z*x+c.z*y,c.y*z-s.y*q.x));
}

fn shade(p:vec3f, local:vec3f, n:vec3f, v:vec3f, uv:vec2f, c:vec4f, fx:vec4f, t:f32) -> vec4f {
    let sun = normalize(vec3f(-0.64,0.65,-0.4));
    let nl = dot(n,sun);
    if (fx.x > 0.5) {
        let flow = machFlow(uv,fx.x,t);
        let detail = tile(uv*vec2f(1.91,4.0) - vec2f(1.52*t + 0.13*flow.g,0.13*t-0.09*flow.r));
        let mist = tile(uv*vec2f(0.68,1.0) - vec2f(t*0.85,0.06*t));
        let grain = 0.38*flow.r + 0.26*flow.g + 0.17*detail.g + 0.19*mist.a;
        let mass = grain + 0.12*detail.b + 0.11*flow.b - 0.11;
        let edge = uv.x + 0.21*(flow.a-0.5) + 0.11*(detail.g-0.5);
        let view = 1.0 - clamp(abs(dot(n,v)),0.0,1.0);
        let backlit = 0.5 - 0.5*dot(v,sun);
        let scatter = clamp(0.27 + 0.4*n.y + 0.21*nl + 0.74*(grain-0.45) + 0.14*view,0.0,1.0);
        var ice = mix(vec3f(0.085,0.179,0.327),vec3f(1.57,1.36,1.21),scatter);
        ice += vec3f(0.34,0.35,0.39)*view*backlit + vec3f(0.084,0.107,0.153)*detail.b;
        var density = smoothstep(0.075,0.38,edge)*(1.0-smoothstep(0.81,1.02,edge));
        let gaps = smoothstep(0.09,0.55,mass - 0.64*fx.y);
        if (fx.x < 1.5) {
            density *= gaps*(0.77 + 0.22*view);
            ice += vec3f(0.41,0.47,0.61) * exp(-abs(edge-0.89)*12.0);
        } else if (fx.x < 2.5) {
            ice *= vec3f(0.79,0.85,0.96);
            density *= 0.74*gaps;
        } else if (fx.x < 3.5) {
            density = smoothstep(0.0,0.24,edge)*(1.0-smoothstep(0.42,1.0,edge))*gaps*0.85;
            ice *= vec3f(0.54,0.67,0.82);
        } else if (fx.x < 4.5) {
            density = smoothstep(0.0,0.32,edge)*(1.0-smoothstep(0.35,1.0,edge))*gaps*(0.44+0.52*view);
        } else {
            density = exp(-abs(uv.x-0.72 + 0.052*(flow.a-0.5))*15.0) * (0.29+flow.b);
            ice = vec3f(1.38,1.79,2.32);
        }
        return vec4f(ice,clamp(c.a*density,0.0,1.0));
    }

    // Reflect a warm horizon in the dark canopy and the cobalt paint.
    let id = i32(uv.x+0.5);
    let x = local.x;
    let z = abs(local.z);
    let along = x + z*1.39;
    let pearl = vec3f(0.86,0.91,0.99);
    let cobalt = vec3f(0.016,0.083,0.19);
    let graphite = vec3f(0.021,0.037,0.059);
    let amber = vec3f(1.26,0.51,0.017);
    var paint = cobalt;
    if (id == 0) {
        if (local.y > 0.06 || x > 6.83) { paint = pearl; }
        if (abs(local.y+0.025) < 0.043 || (x > 6.55 && x < 6.86)) { paint = amber; }
        if (local.y < -0.36 || x > 7.99) { paint = graphite; }
        if (z < 0.34 && x > -4.5 && x < -2.3) {
            paint = mix(graphite, pearl, smoothstep(0.41,0.63,fract(x*3.4)));
        }
        if (z > 1.42 && x < -3.92 && x > -4.21) { paint = cobalt; }
    }
    if (id == 1) {
        if (local.y > 1.67 && local.y < 1.92) { paint = pearl; }
        if (local.y > 2.09) { paint = amber; }
    }
    if (id == 2 || id == 3) { paint = graphite; }
    if (id == 4 || id == 6) { return vec4f(vec3f(2.8,5.1,8.6),c.a); }
    if (id == 5) {
        paint = vec3f(0.11,0.133,0.18);
        if (z > 0.65 && x > -5.87 && x < -5.8) { paint = vec3f(0.062,0.44,0.91); }
    }
    if (id == 7) { paint = select(graphite,amber,along>4.16); }
    if (id == 8) {
        if (along > 2.13 || (along < 0.53 && along > 0.35)) { paint = pearl; }
        if (along > 3.12 || (along > 1.54 && along < 1.86)) { paint = amber; }
        if (z > 5.31 || x < -4.28) { paint = graphite; }
    }
    var normal = n;
    if (id == 3) {
        let aft = x-3.22;
        let dome = vec3f(aft*0.116+0.03, 1.24*(local.y-0.76+0.116*aft+0.062*aft*aft), local.z);
        normal = normalize(mix(n,machNormal(dome,fx.yzw),0.94));
    }
    let bounce = reflect(-v,normal);
    let edge = pow(1.0-clamp(abs(dot(normal,v)),0.0,1.0),3.1);
    let sky = mix(vec3f(0.08,0.13,0.21),vec3f(0.29,0.57,0.96),smoothstep(-0.42,0.68,bounce.y));
    let glint = vec3f(2.1,1.72,1.24)*pow(max(dot(bounce,sun),0.0),46.0);
    let gold = vec3f(1.45,0.61,0.18)*exp(-abs(bounce.y-.028)*8.0);
    if (id == 3 && abs(x+0.48*local.y-3.59) > 0.047) {
        return vec4f(0.16*sky + 0.84*gold + edge*(gold+sky) + glint,c.a);
    }
    let seam = abs(fract(x*0.831+0.39*z)-0.5);
    let skin = tile(local.xz*0.31+local.yy*0.21);
    let panel = (0.87+0.22*skin.g)*(0.67 + 0.33*smoothstep(0.0,0.014,seam));
    let light = vec3f(0.295,0.38,0.53) + vec3f(1.04,0.89,0.72)*max(nl,0.0);
    let center = abs(z-1.29);
    let shadeWing = select(1.0,0.57+0.43*smoothstep(0.41,1.35,center), id == 8);
    let shadeBody = select(1.0,0.7+0.3*smoothstep(0.0,0.41,center), id == 0 && x < 1.73);
    let finish = paint*light*panel*shadeBody*shadeWing + (sky+gold)*(0.055+edge*0.52) + glint;
    return vec4f(c.rgb*finish,c.a);
}
