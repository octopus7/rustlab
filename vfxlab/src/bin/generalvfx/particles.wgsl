struct Camera { vp:mat4x4f, eye:vec4f }
@group(0) @binding(0) var<uniform> cam:Camera;
@group(0) @binding(1) var atlas:texture_2d<f32>;
@group(0) @binding(2) var filtered:sampler;

struct Out {
    @builtin(position) clip:vec4f,
    @location(0) color:vec4f,
    @location(1) uv:vec2f,
    @location(2) normal:vec3f,
    @location(3) view:vec3f,
    @location(4) @interpolate(flat) additive:f32,
}
@vertex fn vs(@location(0) p:vec3f, @location(1) n:vec3f, @location(2) uv:vec2f,
    @location(3) color:vec4f, @location(4) add:f32)->Out {
    return Out(cam.vp*vec4f(p,1.),color,uv,n,cam.eye.xyz-p,add);
}
@fragment fn fs(i:Out)->@location(0) vec4f {
    var c=i.color;
    if dot(i.normal,i.normal)<0.01 {
        let a=textureSampleLevel(atlas,filtered,i.uv,0.);
        c*=a;
    } else {
        let v=normalize(i.view);
        let n=normalize(i.normal);
        let sun=normalize(vec3f(-0.64,0.9,0.35));
        let key=saturate(dot(n,sun));
        let facing=abs(dot(n,v));
        let spec=pow(saturate(dot(n,normalize(sun+v))),46.);
        let rim=pow(1.-saturate(facing),3.);
        let reflected=reflect(-v,n);
        let band=pow(saturate(1.-abs(reflected.y-0.4)),18.);
        let gloss=min(1.,length(c.rgb)*0.7);
        c=vec4f(c.rgb*(0.32+0.9*key+0.42*rim)+
            gloss*(vec3f(1.5,1.4,1.25)*spec+vec3f(0.23,0.37,0.53)*(rim+band)),c.a);
    }
    if c.a<0.001 {discard;}
    return vec4f(c.rgb*c.a,c.a*(1.-i.additive));
}
