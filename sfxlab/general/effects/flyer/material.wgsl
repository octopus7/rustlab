// The wing's linear albedo shares its alpha channel with the clearcoat grain.
// The other finishes use a uniform base colour but sample the same grain.
fn canopyNormal(uv:vec2f, angles:vec3f) -> vec3f {
    let axis = vec3f(uv.x, sqrt(max(0., 1. - dot(uv,uv))), uv.y);
    let s = sin(angles);
    let c = cos(angles);
    let a = vec3f(axis.x, axis.y*c.x-axis.z*s.x, axis.z*c.x+axis.y*s.x);
    let b = vec3f(a.x*c.y+a.z*s.y, a.y, a.z*c.y-a.x*s.y);
    return vec3f(b.x*c.z-b.y*s.z, b.y*c.z+b.x*s.z, b.z);
}
fn shade(p:vec3f, local:vec3f, n:vec3f, v:vec3f, uv:vec2f,
         c:vec4f, fx:vec4f, t:f32) -> vec4f {
    if fx.x > 2.5 {
        let pulse = 0.96 + 0.04 * sin(t * 63. + local.x * 3.4);
        return vec4f(c.rgb * pulse, c.a);
    }
    let paint = tile(uv);
    let sun = normalize(vec3f(-0.64, 0.65, -0.4));
    var normal = select(-n, n, dot(n,v) >= 0.);
    if fx.x > 1.5 {
        normal = canopyNormal(uv,fx.yzw);
    }
    let key = saturate(dot(normal,sun));
    let sky = saturate(0.5 + 0.5 * normal.y);
    let facing = saturate(dot(normal,v));
    let edge = pow(1. - facing, 3.);
    let ray = reflect(-v,normal);
    let line = exp(-abs(ray.y - 0.04) * 13.);
    let cloud = exp(-abs(ray.y - 0.41 + 0.13*ray.x) * 31.);
    let sunRay = saturate(dot(ray,sun));
    let glint = pow(sunRay, 82.);
    let reflected = mix(vec3f(.064,.048,.041), vec3f(.20,.46,.91),
                        smoothstep(-.12,.52,ray.y))
                  + vec3f(1.,.72,.45) * (line*.91 + glint*3.8)
                  + vec3f(.55,.69,.89) * cloud*.39;
    if fx.x > 1.5 {
        // A second cool reflection band follows the curve of the windscreen.
        let seam = smoothstep(.31,.45,local.y);
        let band = exp(-abs(ray.y + .315 + ray.z*.28)*18.);
        let blue = vec3f(.022,.19,.35) * (band + .64*edge + .16*sky);
        let glass = c.rgb + blue + reflected * (.072 + .67*edge + .29*line + .34*glint);
        return vec4f(glass * (.49 + .51*seam), c.a);
    }
    let base = select(c.rgb, paint.rgb, fx.x > .5);
    let light = mix(vec3f(.19,.19,.22), vec3f(.47,.52,.65), sky)
              + vec3f(1.05,.862,.637) * key;
    let polish = fx.y * (.86 + .28*paint.a);
    let shading = base * light * (.967 + .066 * paint.a);
    let coat = reflected * (.045 + .28*edge + .25*glint) * polish;
    let kick = vec3f(.24,.54,1.) * (edge*.37 + .074*cloud);
    let pod = vec2f(abs(local.x)-1.49,local.z-2.47);
    let exhaust = vec3f(.021,.214,.46)*exp(-dot(pod,pod)*2.7);
    return vec4f(shading + coat + kick + exhaust, c.a);
}
