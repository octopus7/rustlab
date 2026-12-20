struct Source {
    position:vec4f,
    normal:vec4f,
    tex:vec4f,
}
struct Instance {
    transform: mat4x4f,
    color: vec4f,
    fx: vec4f,
    // frame index, additive, atlas columns and rows
    args: vec4f,
    // mesh flag, end width divided by width, soft intersection size, local time
    options: vec4f,
}
@group(0) @binding(1) var<storage,read> instances:array<Instance>;
@group(0) @binding(2) var<storage,read> original:array<Source>;
@group(0) @binding(3) var surfaceMap:texture_2d<f32>;
@group(0) @binding(4) var sheet:texture_2d<f32>;
@group(0) @binding(5) var linearFilter:sampler;
@group(0) @binding(6) var<uniform> componentFromStage:mat4x4f;

fn tile(uv:vec2f) -> vec4f {
    return textureSampleLevel(surfaceMap,linearFilter,uv,0.);
}

struct Fragment {
    @builtin(position) clip:vec4f,
    @location(0) point:vec3f,
    @location(1) local:vec3f,
    @location(2) n:vec3f,
    @location(3) @interpolate(perspective,centroid) uv:vec2f,
    @location(4) @interpolate(flat) id:u32,
}
fn worldPoint(i:Instance, a:Source) -> vec4f {
    var p=a.position.xyz;
    if i.options.x>0. {
        p=warp(p,a.tex.xy,i.fx,i.options.w);
    } else {
        p.y*=mix(1.,i.options.y,a.tex.x);
    }
    return i.transform * vec4f(p,1.);
}
@vertex fn shadow(@location(0) index:vec2u) -> @builtin(position) vec4f {
    return scene.sun * worldPoint(instances[index.x],original[index.y]);
}
@vertex fn vertex(@location(0) index:vec2u)->Fragment {
    let i=instances[index.x];
    let a=original[index.y];
    let p=worldPoint(i,a);
    let m=i.transform;
    let n=mat3x3f(cross(m[1].xyz,m[2].xyz),cross(m[2].xyz,m[0].xyz),cross(m[0].xyz,m[1].xyz))*a.normal.xyz;
    // Interpolate the transverse distance rather than raw V on a tapered
    // ribbon. This keeps the centreline straight across the quad diagonal.
    let uv=vec2f(a.tex.x,(a.tex.y-0.5)*mix(1.,i.options.y,a.tex.x)+0.5);
    return Fragment(scene.camera*p,p.xyz,a.position.xyz,n*inverseSqrt(max(dot(n,n),1.e-20)),uv,index.x);
}
fn subImage(grid:vec2f, index:f32, uv:vec2f,lod:f32)->vec4f {
    let tileId=vec2f(index%grid.x, floor(index/grid.x));
    let pixel=grid/vec2f(textureDimensions(sheet));
    let inset=0.5*pixel*exp2(ceil(lod));
    let coord=clamp(mix(pixel*0.5,vec2f(1.)-pixel*0.5,uv),inset,vec2f(1.)-inset);
    return textureSampleLevel(sheet,linearFilter,(tileId+coord)/grid,lod);
}
@fragment fn fragment(f:Fragment)->@location(0) vec4f {
    let i=instances[f.id];
    let grid=i.args.zw;
    let uv=vec2f(f.uv.x,(f.uv.y-0.5)/max(1.e-6,mix(1.,i.options.y,f.uv.x))+0.5);
    let st=uv*vec2f(textureDimensions(sheet))/grid;
    let footprint=vec2f(length(dpdx(st)),length(dpdy(st)));
    let lod=clamp(log2(max(1.,max(dot(footprint,vec2f(0.15)),min(footprint.x,footprint.y))))-0.3,0.,f32(textureNumLevels(sheet)-1u));
    var result:vec4f;
    if i.options.x>0. {
        // Restore authored coordinates for triplanar maps, local lights and
        // deformations. Only uniform component scaling is allowed.
        let p=(componentFromStage*vec4f(f.point,1.)).xyz;
        let v=normalize((componentFromStage*vec4f(scene.eye.xyz-f.point,0.)).xyz);
        let n=(componentFromStage*vec4f(f.n,0.)).xyz;
        let normal=n*inverseSqrt(max(dot(n,n),1.e-20));
        let c=shade(p,f.local,normal,v,f.uv,i.color,i.fx,i.options.w);
        result=vec4f(c.rgb*c.a,c.a);
    } else {
        let x=i.args.x;
        let a=floor(x);
        var tex=subImage(grid,a,uv,lod);
        if fract(x)>0.001 {
            tex=mix(tex,subImage(grid,min(a+1.,grid.x*grid.y-1.),uv,lod),fract(x));
        }
        let softness=select(1.,smoothstep(0.,max(0.0001,i.options.z),f.point.y),i.options.z>0.);
        result=tex*vec4f(i.color.rgb,1.)*i.color.a*softness;
    }
    if result.a<0.0001 { discard; }
    return vec4f(result.rgb,result.a*(1.-i.args.y));
}
