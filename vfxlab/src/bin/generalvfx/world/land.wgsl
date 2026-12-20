// A cylindrical mountain matte sits behind the lit, depth-writing ground.
// Ray directions use the baked lens basis, including the shot's bank angle.
@group(0) @binding(1) var soil:texture_2d<f32>;
@group(0) @binding(2) var peaks:texture_2d<f32>;
@group(0) @binding(3) var mist:texture_2d<f32>;
@group(0) @binding(4) var linearFilter:sampler;
@group(0) @binding(5) var shadowMap:texture_depth_2d;
@group(0) @binding(6) var pcf:sampler_comparison;

struct Corners {
    @builtin(position) clip:vec4f,
    @location(0) ray:vec3f,
}
struct Screen {
    @location(0) color:vec4f,
    @builtin(frag_depth) depth:f32,
}
@vertex fn vertex(@builtin(vertex_index) i:u32)->Corners {
    let p=vec2f(f32((i<<1u)&2u),f32(i&2u))*2.-1.;
    let r=scene.sight.xyz+scene.right.xyz*(scene.right.w*p.x)+scene.up.xyz*(scene.up.w*p.y);
    return Corners(vec4f(p,0.,1.),r);
}
const sun=vec3f(-0.64,0.65,-0.4);
fn air(d:vec3f)->vec3f {
    let sunward=saturate(dot(normalize(d.xz+vec2f(0.00001)),normalize(sun.xz)));
    return mix(vec3f(0.27,0.32,0.42),vec3f(0.73,0.38,0.21),sunward*sunward);
}
fn sky(d:vec3f,altitude:f32)->vec3f {
    let horizon=air(d);
    let sunDir=normalize(sun);
    let atSun=pow(saturate(dot(sunDir,d)),7.);
    var color=mix(horizon,vec3f(0.035,0.095,0.205),smoothstep(-0.17,0.60,d.y));
    color=mix(color,vec3f(0.012,0.031,0.093),smoothstep(0.48,1.,d.y));
    color+=vec3f(0.50,0.28,0.10)*atSun;
    let uv=d.xz*0.19/(max(d.y,0.)+0.24)+vec2f(0.13,0.39);
    let wisp=textureSampleLevel(mist,linearFilter,uv,0.);
    let wispy=textureSampleLevel(mist,linearFilter,uv*vec2f(0.88,2.4)+vec2f(0.33,0.53),0.);
    let cover=smoothstep(0.45,0.72,wisp.r*0.79+wispy.r*0.21);
    let bright=0.36+wisp.g*0.13+wisp.b*0.42+wispy.a*0.16;
    let lit=mix(vec3f(0.19,0.28,0.38),vec3f(0.78,0.55,0.35),atSun);
    color=mix(color,lit*bright,cover*smoothstep(0.,0.12,d.y)*0.72);
    color+=vec3f(1.,0.72,0.35)*(1.-0.76*cover)*(0.65*pow(atSun,16.)+4.*smoothstep(0.9995,0.99985,atSun));
    // The distant slopes drop below eye level during a climb. The sun
    // direction and apparent diameter stay fixed in world space.
    let angle=d.y+altitude;
    if angle<0.225 {
        let u=atan2(d.x,-d.z)*0.15915494+0.5;
        let p=textureSampleLevel(peaks,linearFilter,vec2f(u,clamp(1.-angle/0.225,0.0014,0.9986)),0.);
        let ridge=p.rgb/max(p.a,0.0001);
        let exposed=vec3f(0.018,0.025,0.043)+vec3f(0.106,0.075,0.051)*ridge.r;
        let mountain=mix(exposed,horizon*(0.41+0.43*ridge.b),ridge.g);
        color=mix(color,mountain,p.a);
    }
    return mix(0.47*horizon+scene.flash.rgb*0.62,color+scene.flash.rgb*(0.52+0.58*wisp.r),smoothstep(0.,0.032,angle));
}
fn contact(p:vec3f)->f32 {
    let q=scene.sun*vec4f(p,1.);
    let uv=vec2f(0.5)+q.xy*vec2f(0.5,-0.5);
    let visibility=textureSampleCompareLevel(shadowMap,pcf,uv,q.z-0.00006);
    return mix(visibility,1.,smoothstep(0.87,1.,max(abs(q.x),abs(q.y))));
}
fn floorLight(p:vec3f,d:vec3f,dist:f32,dx:vec2f,dy:vec2f)->vec3f {
    let field=textureSampleGrad(mist,linearFilter,p.xz*0.0087,dx*0.052,dy*0.052);
    let uv=p.xz*(1./6.)+field.ra*0.19;
    let rot=mat2x2f(0.23,0.15,0.15,-0.23);
    let s=textureSampleGrad(soil,linearFilter,uv,dx,dy);
    let m=textureSampleGrad(soil,linearFilter,rot*uv,rot*dx,rot*dy);
    let hi=1.-smoothstep(9.,58.,dist);
    let low=1.-smoothstep(43.,135.,dist);
    let nXZ=((s.rg-0.5)*hi+0.53*(m.rg-0.5)*low)*1.23;
    let n=normalize(vec3f(nXZ.x,1.,nXZ.y));
    let grain=mix(0.45,s.b,hi*0.85)*mix(1.,m.b*1.85,0.61*low);
    let dirt=mix(vec3f(0.12,0.118,0.145),vec3f(0.34,0.30,0.26),smoothstep(0.26,0.69,field.a))*grain;
    let ambient=vec3f(0.32,0.43,0.61);
    let sunlight=vec3f(1.02,0.79,0.58);
    let l=normalize(sun);
    let spec=pow(saturate(dot(n,normalize(l-d))),44.);
    let wet=s.a*m.a*hi+smoothstep(0.48,0.72,field.r)*0.45;
    let lit=contact(p);
    var result=dirt*(ambient+sunlight*(saturate(dot(n,l))*lit)+scene.flash.rgb*2.1);
    result+=sunlight*(spec*(0.025+wet*0.36)*lit);
    for(var j=0u; j<8u; j++){
        let a=scene.anchors[j];
        if a.w<=0. {break;}
        let ray=a.xyz-p;
        let len=max(length(ray),0.001);
        let power=saturate(1.-len/a.w);
        let h=normalize(ray/len-d);
        let gloss=pow(saturate(dot(h,n)),14.);
        result+=scene.lights[j].rgb*power*power*(dirt*(0.32+0.91*saturate(dot(n,ray/len)))+(0.018+0.29*wet)*gloss);
    }
    let far=smoothstep(25.,165.,dist);
    let strata=textureSampleGrad(mist,linearFilter,p.xz*0.0017,dx*0.01,dy*0.01);
    let erosion=0.2+0.62*smoothstep(0.27,0.69,strata.a)+0.39*smoothstep(0.27,0.71,strata.r);
    result*=mix(1.,erosion,far);
    let fog=1.-exp(-max(0.,dist-12.)*mix(0.009,0.005,smoothstep(10.,38.,scene.eye.y)));
    let haze=mix(result,air(d)*0.47+scene.flash.rgb*0.62,fog);
    return mix(air(d)*0.47+scene.flash.rgb*0.62,haze,smoothstep(0.,0.025,-d.y));
}
@fragment fn fragment(i:Corners)->Screen {
    let d=normalize(i.ray);
    var z=1.;
    var c=vec3f(0.);
    let dist=scene.eye.y/max(0.00001,-d.y);
    let p=scene.eye.xyz+d*min(590.,dist);
    let dx=dpdx(p.xz)*(1./6.);
    let dy=dpdy(p.xz)*(1./6.);
    let elevation=min(scene.eye.y/1800.,0.15);
    if d.y>=-elevation {
        c=sky(d,elevation);
    } else {
        let q=scene.camera*vec4f(p,1.);
        z=select(1.,saturate(q.z/q.w),dist<590.);
        c=floorLight(p,d,dist,dx,dy);
    }
    if scene.flash.w>0.5 {
        return Screen(vec4f(0.),z);
    }
    if scene.sight.w<0.5 {
        c=vec3f(0.020,0.027,0.04)+0.25*scene.flash.rgb;
        for(var j=0u;j<8u;j++){
            let a=scene.anchors[j];
            if a.w<=0. {break;}
            let closest=scene.eye.xyz+d*max(0.,dot(a.xyz-scene.eye.xyz,d));
            c+=scene.lights[j].rgb*0.1*pow(saturate(1.-distance(closest,a.xyz)/a.w),3.);
        }
    }
    return Screen(vec4f(c,1.),z);
}
