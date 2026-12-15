// RGB = sedimentary rock, A = relief. The large U offset separates the
// cap projection from the unwrapped perimeter. Each moving chip gets its own
// run of the same bedding so the strata turn with the debris.
fn shade(p:vec3f, local:vec3f, n:vec3f, v:vec3f, uv:vec2f, c:vec4f, fx:vec4f, t:f32) -> vec4f {
    let sun = normalize(vec3f(-0.64, 0.65, -0.4));
    let cap = uv.x > 20.;
    let section = vec2f(uv.x,abs(uv.y)+0.086*fx.z+0.017*fx.w*local.x);
    let st = select(section,local.xz*0.38+0.41,cap);
    let stone = tile(st);
    let fissure = tile(vec2f(0.8*st.x+0.6*st.y,0.8*st.y-0.6*st.x)*0.69+0.36);
    let dx = tile(st + vec2f(0.0029,0.)).a - stone.a;
    let dy = tile(st + vec2f(0.,0.0029)).a - stone.a;
    let tangent = normalize(cross(select(vec3f(0.,1.,0.),vec3f(0.,0.,1.),abs(n.y)>0.93),n));
    let normal = normalize(n + 0.97*(dx*tangent+dy*cross(n,tangent)));
    let crust = vec3f(0.191,0.165,0.143) * (0.12+1.33*stone.a+0.29*fissure.a);
    let albedo = select(stone.rgb*(0.8+0.32*fissure.a),crust,cap);
    let ambient = mix(vec3f(0.195,0.154,0.143), vec3f(0.42,0.51,0.66), 0.52+0.48*normal.y);
    let skylight = vec3f(1.37,1.04,0.68)*max(0.,dot(normal,sun));
    let backlight = pow(1.-clamp(abs(dot(n,v)),0.,1.),3.)*max(0.,0.38+dot(n,sun));
    let contact = mix(0.43,1.,smoothstep(0.,0.61,p.y));
    let joint = min(abs(uv.x-fx.x),abs(uv.x-fx.y));
    let cavity = select(1.,mix(0.17,1.,smoothstep(0.,0.132,joint)),fx.x>0.);
    let ao = contact*cavity*(0.65+0.43*smoothstep(0.04,0.78,stone.a));
    let diffuse = c.rgb*albedo*(ambient+skylight+0.16*max(0.,normal.x));
    let rim = vec3f(0.54,0.37,0.18)*backlight*(0.31+stone.a);
    return vec4f((diffuse+rim)*ao,c.a);
}
