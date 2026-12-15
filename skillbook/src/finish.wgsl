struct Quad {
    @builtin(position) clip : vec4f,
    @location(0) uv : vec2f,
}
@vertex fn full(@builtin(vertex_index) i:u32)->Quad {
    let q=vec2f(f32((i<<1u)&2u),f32(i&2u))*2.-1.;
    return Quad(vec4f(q,0.,1.),q*vec2f(0.5,-0.5)+0.5);
}

@group(0) @binding(0) var src:texture_2d<f32>;
@group(0) @binding(1) var filtered:sampler;
@group(0) @binding(2) var bloom:texture_2d<f32>;

fn tex(q:vec2f)->vec3f {
    return textureSampleLevel(src,filtered,q,0.).rgb;
}

fn tent(p:vec2f,size:f32)->vec3f {
    let d=size/vec2f(textureDimensions(src));
    let x=vec2f(d.x,0.);
    let y=vec2f(0.,d.y);
    return tex(p)*0.25+
        (tex(p-x)+tex(p+x)+tex(p-y)+tex(p+y))*0.125+
        (tex(p-x+y)+tex(p+x-y)+tex(p+x+y)+tex(p-x-y))*0.0625;
}
@fragment fn extract(v:Quad)->@location(0) vec4f {
    let light=tent(v.uv,0.78);
    let lum=max(max(light.x,light.y),light.z);
    let factor=(lum-0.50)/max(lum,0.01);
    return vec4f(light*max(0.,factor),1.);
}
@fragment fn reduce(v:Quad)->@location(0) vec4f {
    return vec4f(tent(v.uv,1.),1.);
}
@fragment fn spread(v:Quad)->@location(0) vec4f {
    return vec4f(tent(v.uv,1.18)*0.88,1.);
}
fn tone(linear:vec3f)->vec3f {
    let x=max(linear-0.003,vec3f(0.));
    let film=(x*(2.51*x+0.03))/(x*(2.43*x+0.59)+0.14);
    return pow(saturate(film),vec3f(1./2.2));
}
@fragment fn grade(v:Quad)->@location(0) vec4f {
    let p=v.uv;
    let glow=textureSampleLevel(bloom,filtered,p,0.).rgb;
    let linear=(tex(p)+glow*0.165);
    let d=2.*p-1.;
    let vignette=1.-0.39*smoothstep(0.26,1.96,dot(d,d));
    let c=tone(linear*vignette*0.862);
    let grain=fract(52.982*fract(dot(v.clip.xy,vec2f(0.06711056,0.00583715))))-0.5;
    return vec4f(c+vec3f(grain/255.),1.);
}

// A transparent card has no display background, lens vignette or grain.
// Convert the additive bloom fringe into partial coverage so even ordinary
// straight-alpha sprites retain their halo. Preserve dark opaque material.
@fragment fn cutout(v:Quad)->@location(0) vec4f {
    let layer=textureSampleLevel(src,filtered,v.uv,0.);
    let glow=textureSampleLevel(bloom,filtered,v.uv,0.).rgb;
    let rgb=tone((layer.rgb+glow*0.165)*0.862);
    let peak=max(rgb.r,max(rgb.g,rgb.b));
    let coverage=max(saturate(layer.a),pow(peak,2.2));
    if coverage<0.5/255. { return vec4f(0.); }
    return vec4f(saturate(rgb*pow(coverage,-1./2.2)),coverage);
}
