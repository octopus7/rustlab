diagnostic(off, derivative_uniformity);

struct Light {
    position : vec4f,
    power : vec4f,
}
struct Globals {
    view : mat4x4f,
    unproject : mat4x4f,
    daylight : mat4x4f,
    eye_time : vec4f,
    sun : vec4f,
    phase:vec4f, right:vec4f, up:vec4f,
    // Root, hip, chest, head, feet, knees, wrists, palms, elbows, shoulders.
    joints:array<vec4f,32>,
    occluders : array<vec4f, 30>,
}
@group(0) @binding(0) var<uniform> g : Globals;
@group(0) @binding(1) var sun_depth : texture_depth_2d;
@group(0) @binding(2) var sun_filter : sampler_comparison;
@group(0) @binding(3) var noise_map : texture_3d<f32>;
@group(0) @binding(4) var linear_repeat : sampler;
@group(1) @binding(0) var mirror_scene : texture_2d<f32>;
@group(1) @binding(1) var mirror_filter : sampler;

const TAU = 6.283185307;
const PI = 3.1415926535;
const UP = vec3f(0,1,0);

fn noise(p:vec3f)->f32 {
    return textureSampleLevel(noise_map,linear_repeat,p/64.,0.).r;
}
fn fbm(p:vec3f)->f32 {
    return 0.58*noise(p)+0.28*noise(2.14*p+vec3f(7.9))+0.14*noise(4.67*p-vec3f(9.2));
}
fn sqr(a:f32)->f32 {
    return a*a;
}
fn soft_line(d:f32,width:f32)->f32 {
    let feather=max(fwidth(d)*0.57,0.00024);
    return 1.-smoothstep(width-feather,width+feather,abs(d));
}
fn wrap(a:f32,freq:f32)->f32 {
    return fract(freq*a+0.5)-0.5;
}

fn caster(i:i32)->vec3f { return g.joints[i].xyz; }
fn enemy(i:i32)->vec3f { return g.joints[16+i].xyz; }
fn window(t:f32,a:f32,b:f32,c:f32,d:f32)->f32 {
    return smoothstep(a,b,t)*(1.-smoothstep(c,d,t));
}
fn rand(id:f32)->f32{
    var x=u32(id)*747796405u+2891336453u;
    x=((x>>((x>>28u)+4u))^x)*277803737u;
    return f32((x>>22u)^x)/4294967296.;
}
fn radial(a:f32)->vec3f{return vec3f(cos(a),0.,sin(a));}
struct Geo { p:vec3f, normal:vec3f, data:vec3f, pigment:vec3f, kind:f32 }
struct Solid {
    @location(0) pos: vec3f,
    @location(1) normal: vec3f,
    @location(2) m0: vec4f,
    @location(3) m1: vec4f,
    @location(4) m2: vec4f,
    @location(5) m3: vec4f,
    @location(6) paint: vec4f,
}
struct Vary {
    @builtin(position) clip : vec4f,
    @location(0) p: vec3f,
    @location(1) n: vec3f,
    @location(2) local: vec3f,
    @location(3) @interpolate(flat) paint: vec4f,
}
@vertex fn shadow_vs(v:Solid)->@builtin(position) vec4f {
    if v.paint.w>9.5 {return g.daylight*vec4f(skill_geo(v.pos,v.normal.x).p,1.);}
    return g.daylight*(mat4x4f(v.m0,v.m1,v.m2,v.m3)*vec4f(v.pos,1.));
}

fn world_vertex(v:Solid)->Vary {
    if v.paint.w>9.5 {
        let h=skill_geo(v.pos,v.normal.x);
        return Vary(g.view*vec4f(h.p,1.),h.p,h.normal,h.data,vec4f(h.pigment,10.+h.kind));
    }
    let p=mat4x4f(v.m0,v.m1,v.m2,v.m3)*vec4f(v.pos,1.);
    let scale=vec3f(length(v.m0.xyz),length(v.m1.xyz),length(v.m2.xyz));
    let n=normalize(mat3x3f(v.m0.xyz,v.m1.xyz,v.m2.xyz)*(v.normal/(scale*scale)));
    var i=Vary(g.view*p,p.xyz,n,v.pos*scale,v.paint);
    i.p+=skill_offset(i);
    i.clip=g.view*vec4f(i.p,1.);
    return i;
}
@vertex fn object_vs(v:Solid)->Vary {
    return world_vertex(v);
}

@vertex fn mirror_vs(v:Solid)->Vary {
    if v.paint.w>9.5 {
        let h=skill_geo(v.pos,v.normal.x);
        return Vary(g.view*vec4f(h.p.x,-h.p.y,h.p.z,1.),h.p,h.normal,h.data,vec4f(h.pigment,10.+h.kind));
    }
    var o=world_vertex(v);
    o.clip=g.view*vec4f(o.p.x,-o.p.y,o.p.z,1.);
    o.n=normalize(mat3x3f(v.m0.xyz,v.m1.xyz,v.m2.xyz)*v.normal);
    return o;
}
@fragment fn mirror_fs(i:Vary)->@location(0) vec4f {
    if i.p.y<=0.0001 || dot(i.p.xz,i.p.xz)>12.25 {discard;}
    let n=normalize(i.n);
    var light=vec3f(0.22,0.26,0.34)+saturate(dot(n,g.sun.xyz))*vec3f(0.95,0.76,0.54);
    for (var j=0;j<4;j++){
        let l=skill_light(j);
        let delta=l.position.xyz-i.p;
        let d2=dot(delta,delta)+0.001;
        light+=l.power.xyz/(d2+sqr(l.position.w))*saturate(dot(n,delta)*inverseSqrt(d2));
    }
    let c=select(i.paint.rgb*light,i.paint.rgb,i.paint.w==3.);
    return vec4f(skill_reflection(i,c),1.);
}
fn reflection(p:vec3f,grain:f32)->vec3f {
    let proj=g.view*vec4f(p,1.);
    let center=proj.xy/proj.w*vec2f(0.5,-0.5)+0.5;
    let d=vec2f(0.0028,0.0104);
    let offset=(grain-0.5)*d*1.67;
    let uv=center+offset;
    let x=vec2f(d.x,0.);
    let y=vec2f(0.,d.y);
    var result=textureSampleLevel(mirror_scene,mirror_filter,uv,0.).rgb*0.22;
    for(var j=0;j<2;j++){
        let side=select(1.,-1.,j==0);
        result+=0.11*textureSampleLevel(mirror_scene,mirror_filter,uv+x*side,0.).rgb;
        result+=0.11*textureSampleLevel(mirror_scene,mirror_filter,uv+y*side,0.).rgb;
        result+=0.092*textureSampleLevel(mirror_scene,mirror_filter,uv+(y*0.58-x)*side,0.).rgb;
        result+=0.078*textureSampleLevel(mirror_scene,mirror_filter,uv+(y*1.8+x)*side,0.).rgb;
    }
    return result;
}

fn dusk()->f32 {return skill_ambient();}
fn haze(p:vec3f)->vec3f {
    let ray=normalize(p-g.eye_time.xyz);
    let horizon=vec3f(0.012,0.028,0.067);
    let sky=mix(horizon,vec3f(0.004,0.011,0.032),smoothstep(0.0,0.28,ray.y));
    let mist=vec3f(0.021,0.074,0.122)*exp(-sqr((ray.y+0.187)*8.31));
    let low=mix(sky,vec3f(0.004,0.008,0.018),smoothstep(0.04,0.49,-ray.y))+mist;
    let moon=pow(saturate(dot(ray,normalize(vec3f(-0.45,0.17,-0.88)))),7.);
    return (low*(0.57+0.48*moon)+moon*vec3f(0.011,0.014,0.037))*dusk();
}

struct Backdrop {
    @builtin(position) clip : vec4f,
    @location(0) ray : vec3f,
}
@vertex fn sky_vs(@builtin(vertex_index) id:u32)->Backdrop {
    let q=vec2f(f32((id<<1u)&2u),f32(id&2u))*2.-1.;
    let p=g.unproject*vec4f(q,0.8,1.);
    return Backdrop(vec4f(q,1.,1.),p.xyz/p.w-g.eye_time.xyz);
}
@fragment fn sky_fs(v:Backdrop)->@location(0) vec4f {
    let ray=normalize(v.ray);
    let a=g.phase.x*TAU;
    let drift=vec3f(cos(a),0.,sin(a));
    let cloud=fbm(ray*vec3f(6.,17.,6.)+drift*0.22);
    let stream=noise(vec3f(ray.x*48.+0.18*drift.x,ray.y*5.,ray.z*48.));
    let shift=vec3f(ray.x+0.18*ray.y,ray.y,ray.z-0.06*ray.y);
    let silk=fbm(shift*vec3f(31.,4.3,31.)+0.13*drift);
    let wave=fbm(shift*vec3f(5.,4.,5.)+drift*0.122);
    let seam=ray.y+0.042+ray.x*0.213+0.131*(wave-0.5);
    let curtain=exp(-sqr(seam*22.3))*max(0.,silk-0.26)*(0.49+0.48*cloud);
    let tall=smoothstep(0.04,0.23,-ray.y)*(1.-smoothstep(0.18,0.34,-ray.y));
    let shafts=pow(saturate(silk),4.)*tall;
    let accent=mix(vec3f(0.074,0.013,0.121),vec3f(0.012,0.138,0.187),smoothstep(0.17,0.79,wave));
    let c=haze(g.eye_time.xyz+ray)*(0.31+cloud*1.19+0.16*stream)
        +accent*(curtain+0.627*shafts)*dusk();
    return vec4f(c,1.);
}

fn sun_visibility(p:vec3f,n:vec3f)->f32 {
    let light=g.daylight*vec4f(p+0.003*n,1.);
    let coord=vec3f(light.xy*vec2f(0.5,-0.5)+0.5,light.z-0.00033);
    if any(coord.xy<vec2f(0.002)) || any(coord.xy>vec2f(0.998)) {
        return 1.;
    }
    let spread=vec2f(0.00125);
    let taps=array<vec2f,12>(
        vec2f(-0.62,-0.69),vec2f(-0.16,-0.29),vec2f(-0.76,0.01),vec2f(0.14,0.49),
        vec2f(-0.37,0.61),vec2f(0.12,-0.93),vec2f(0.72,-0.33),vec2f(0.89,0.12),
        vec2f(0.40,0.79),vec2f(0.29,-0.09),vec2f(-0.23,0.12),vec2f(-0.89,0.45));
    var total=0.;
    for(var i=0;i<12;i++){
        total+=textureSampleCompareLevel(sun_depth,sun_filter,coord.xy+taps[i]*spread,coord.z);
    }
    return total/12.;
}

// Irradiance from a visibility hemisphere, with small spheres fitted to
// the rigid pieces. The same model supplies foot contact on the floor.
fn ambient_visibility(p:vec3f,n:vec3f)->f32 {
    var occ=0.;
    if abs(p.x)<3.1 && abs(p.z)<1.7 {
        let first=select(0,15,p.x>0.);
        for(var j=0;j<15;j++){
            let s=g.occluders[first+j];
            let u=s.xyz-p;
            let inv=inverseSqrt(dot(u,u)+0.00012);
            let w=min(1.,sqr(s.w*inv));
            occ+=w*saturate(dot(n,u)*inv+0.14)*smoothstep(1.5,5.,inv)*skill_contact(s.xyz);
        }
    }
    return exp(-1.3*occ);
}

// Project the penumbra of each local light through the same fitted spheres
// used for ambient contact. Its width grows away from the occluding part.
fn spell_visibility(p:vec3f,source:vec4f)->f32 {
    let ray=source.xyz-p;
    let len=length(ray);
    let dir=ray/max(len,0.001);
    let first=select(0,15,p.x>0.);
    var transmittance=1.;
    for (var j=0;j<15;j++) {
        let s=g.occluders[first+j];
        let q=s.xyz-p;
        let along=clamp(dot(q,dir),0.,len);
        let off=length(q-dir*along);
        let spread=0.013+source.w*along/(len+0.001);
        let coverage=1.-smoothstep(s.w-spread,s.w+spread,off);
        let penumbra=saturate(s.w/(spread+0.001));
        transmittance=min(transmittance,1.-coverage*penumbra*0.88*skill_contact(s.xyz));
    }
    return transmittance;
}

fn wood(p:vec3f)->vec3f {
    let drift=fbm(p*vec3f(14.,3.5,14.))-0.5;
    let fibers=noise(p*vec3f(276.,8.,276.)+vec3f(0.35*drift));
    let streak=fbm(p*vec3f(112.,4.,112.)-vec3f(0.,0.,0.55*drift));
    let twist=vec2f(0.103+drift*0.023+0.005*cos(17.*p.y),-0.086+0.008*sin(p.y*27.));
    let year=length(p.xz+twist)*116.+0.38*drift+0.048*streak;
    let sharpness=1.-smoothstep(0.25,0.90,fwidth(year));
    let ring=pow(0.5+0.5*cos(TAU*year),3.);
    let sap=sin(year*2.1);
    let grain=0.47*(streak-0.5)+0.21*(fibers-0.5)+0.12*sap+0.26*drift
        -0.21*(ring-0.29)*sharpness;
    return vec3f(1.)+vec3f(0.54,0.93,1.18)*grain;
}

fn compass(p:vec2f)->vec3f {
    let r=length(p);
    let a=atan2(p.y,p.x+0.000001)/TAU;
    let sector=abs(wrap(a,16.))*TAU/16.;
    let ray=vec2f(cos(sector),sin(sector))*r;
    let broad=smoothstep(0.18,0.8,r);
    let joint=soft_line(ray.y,0.0038)*broad;
    let seam=max(soft_line(r-2.745,0.007),soft_line(r-1.138,0.007));
    let inner=soft_line(r-0.748,0.005)+soft_line(r-0.703,0.0038);
    let outer=soft_line(r-2.857,0.016)+soft_line(r-2.897,0.004)
        +soft_line(r-3.284,0.006)+soft_line(r-3.305,0.008)+soft_line(r-3.392,0.027);
    let ticks=soft_line(wrap(a,128.),0.055)*(1.-smoothstep(0.026,0.032,abs(r-2.949)));
    let diamond=abs(ray.x-3.105)+0.67*abs(ray.y);
    let border=soft_line(diamond-0.114,0.005)+1.-smoothstep(0.028,0.032,diamond);
    let fold=abs(wrap(a,8.))*TAU/8.;
    let north=r*vec2f(cos(fold),sin(fold));
    let blade=soft_line(north.x+5.7*north.y-0.99,0.016)*step(0.12,r);
    let narrow=1.-smoothstep(0.0,0.016,north.x+9.*north.y-0.77);
    let rose=blade+narrow+soft_line(r-0.135,0.008)+soft_line(r-1.047,0.003);
    let metal=saturate(inner+outer+ticks+border+rose);
    let divisions=max(joint,seam)*(1.-metal);
    return vec3f(metal,divisions,narrow);
}

fn blinn(n:vec3f,v:vec3f,l:vec3f,rough:f32)->f32 {
    let h=normalize(l+v);
    return pow(saturate(dot(n,h)),rough)*saturate(5.*dot(n,l));
}

@fragment fn object_fs(i:Vary)->@location(0) vec4f {
    let p=i.p;
    if dot(p.xz,p.xz)>25. && dot(p.xz,g.eye_time.xz)>0. {discard;}
    var n=normalize(i.n);
    let v=normalize(g.eye_time.xyz-p);
    let id=i.paint.w;
    if id>9.5 {
        if p.y<0. {discard;}
        return vec4f(skill_color(i,n,v),1.);
    }
    if id>5.5 {
        let fresnel=pow(1.-abs(dot(v,n)),2.3);
        let sky_light=saturate(dot(n,normalize(vec3f(-0.43,0.83,0.51))));
        let glint=pow(saturate(dot(n,normalize(v+g.sun.xyz))),16.);
        let c=i.paint.rgb*(0.31+0.77*sky_light+1.12*fresnel);
        return vec4f(c+glint*min(1.,length(i.paint.rgb))*0.51,1.);
    }
    var base=i.paint.rgb;
    var metal=0.;
    var rough=66.;
    var spec=0.15;
    var direct=vec3f(0.);
    if id<0.5 {
        let cut=id*20.7;
        base*=wood(i.local+vec3f(0.036*cos(cut),0.37*sin(2.7*cut),0.087*sin(cut)));
        spec=0.123;
        rough=54.;
    }else if id<1.5{
        metal=0.83;
        rough=102.;
        spec=1.12;
    }else if id<2.5{
        spec=0.316;
        rough=158.;
        metal=0.21;
    }else if id<3.5{
        direct=base*(0.56+0.54*saturate(n.y)+0.55*pow(1.-abs(dot(n,v)),2.));
        base*=0.035;
        rough=59.;
        spec=0.51;
    }else{
        let stone=fbm(p*7.);
        let grain=noise(p*95.);
        let veins=fbm(p*vec3f(2.9,1.8,1.8)+vec3f(stone*0.41));
        let glaze=0.52+0.55*stone+0.24*grain+0.22*veins;
        base*=glaze;
        rough=38.;
        spec=0.082;
        if id>4.5 && n.y>0.8 {
            let inlay=compass(p.xz);
            let fracture=1.-smoothstep(0.002,0.025,abs(veins-0.551));
            let tile=smoothstep(0.115,0.69,stone);
            base*=0.46+0.14*tile+0.077*fracture;
            base=mix(base,vec3f(0.182,0.083,0.023)*glaze,inlay.x);
            base*=1.-0.72*inlay.y;
            metal=0.69*inlay.x;
            rough=84.;
            spec=0.021+0.19*inlay.x;
            direct+=reflection(p,grain)*(0.039+0.251*pow(1.-saturate(dot(v,n)),3.))*(1.-inlay.y);
            n=normalize(n+vec3f(noise(p*24.)-0.5,0.,grain-0.5)*0.071);
        }
    }
    let sun=g.sun.xyz;
    let visibility=sun_visibility(p,n);
    let occlusion=ambient_visibility(p,n);
    let view_angle=saturate(dot(n,v));
    let gloss=mix(vec3f(1.),base,metal);
    let key=vec3f(1.46,1.052,0.651);
    let sky=vec3f(0.124,0.175,0.311);
    let bounce=vec3f(0.065,0.044,0.048);
    let ambient=mix(bounce,sky,0.48+0.50*n.y)*occlusion;
    let edge_dir=normalize(vec3f(0.237,0.44,-0.92));
    let edge=vec3f(0.394,0.896,1.52);
    let rim=pow(1.-view_angle,3.);
    let back=saturate(dot(n,edge_dir));
    let diffuse=ambient+key*(0.763*visibility+0.027)*saturate(dot(n,sun))+edge*back*0.37;
    var lit=base*diffuse*(1.-0.44*metal);
    lit+=spec*gloss*(key*visibility*blinn(n,v,sun,rough)
        +edge*blinn(n,v,edge_dir,rough*0.8));
    lit+=edge*(0.51+metal*0.61)*rim*back*occlusion;
    // Polished edges pick up a band of sky and the dark ground horizon.
    let reflect_dir=reflect(-v,n);
    let env=0.20+smoothstep(-0.29,0.32,reflect_dir.y)*0.47
        +1.46*exp(-sqr((reflect_dir.y-0.43)*6.7));
    lit+=metal*base*env*(0.27+0.46*rim)*occlusion;
    let light_cycle=dusk();
    let lamp=normalize(vec3f(-0.167,0.07,-1.));
    let copper=vec3f(0.77,0.198,0.056)*pow(saturate(dot(n,lamp)),2.41);
    lit+=copper*(base*0.3+rim*0.73+metal*0.16);
    if id<2.5 {
        // Reflected amber from the opposite lantern and the low blue horizon.
        let lantern=normalize(vec3f(0.8,0.27,0.53));
        let warm=vec3f(0.282,0.172,0.085);
        lit+=warm*occlusion*(base*saturate(dot(n,lantern))+spec*gloss*blinn(n,v,lantern,rough));
    }
    lit*=mix(light_cycle,1.,0.4);
    if id>4.5 {lit*=(0.67+0.22*light_cycle)*(0.49+0.51*occlusion);}
    lit+=direct;
    for(var j=0;j<4;j++){
        let l=skill_light(j);
        let delta=l.position.xyz-p;
        let d2=dot(delta,delta);
        let dir=delta*inverseSqrt(d2+0.0001);
        let falloff=l.power.xyz/(d2+l.position.w*l.position.w+0.0001);
        let local=(0.91*base*(saturate(dot(n,dir))+0.043)
            +gloss*spec*blinn(n,v,dir,rough*0.53)+rim*0.088);
        var transmission=1.;
        if id>4.5 && d2<5.75 && dot(l.power.xyz,l.power.xyz)>0.00025 {
            transmission=spell_visibility(p,l.position);
        }
        lit+=local*falloff*(0.35+0.65*occlusion)*transmission;
    }
    let distance=length(p.xz);
    let fog=smoothstep(3.6,11.,distance)*0.817+smoothstep(11.,25.,distance)*0.183;
    return vec4f(mix(skill_tint(i,lit,n,v),haze(p),fog),1.);
}

struct Fx { pos:vec3f,color:vec4f,uv:vec2f,style:f32 }
fn sprite(p:vec3f,uv:vec2f,r:f32,color:vec4f,style:f32)->Fx {
    let k=uv*2.-1.;
    return Fx(p+(g.right.xyz*k.x+g.up.xyz*k.y)*r,color,k,style);
}
fn strip(p:vec3f,tangent:vec3f,uv:vec2f,width:f32,c:vec4f)->Fx {
    let dir=normalize(cross(tangent,g.eye_time.xyz-p)+vec3f(0.00001));
    let side=uv.y*2.-1.;
    return Fx(p+dir*side*width,c,vec2f(uv.x,side),1.);
}
struct FlameVary {
    @builtin(position) clip: vec4f,
    @location(0) color:vec4f,
    @location(1) uv:vec2f,
    @location(2) @interpolate(flat) style:f32,
}
@vertex fn fx_vs(@location(0) input:vec4f)->FlameVary {
    let v=skill_fx(input);
    return FlameVary(g.view*vec4f(v.pos,1.),v.color,v.uv,v.style);
}
@vertex fn glint_vs(@location(0) input:vec4f)->FlameVary {
    let v=skill_fx(input);
    return FlameVary(g.view*vec4f(v.pos.x,-v.pos.y,v.pos.z,1.),v.color,v.uv,v.style);
}
@fragment fn fx_fs(v:FlameVary)->@location(0) vec4f {
    let uv=v.uv;
    let r=length(uv);
    var alpha=1.;
    if v.style<0.5 {
        alpha=exp(-4.5*r*r)*saturate(1.-r*r);
    }else if v.style<1.5 {
        alpha=exp(-3.*uv.y*uv.y)*saturate(1.-uv.y*uv.y);
    }else if v.style<2.5 {
        let a=abs(uv);
        let long=max(a.x,a.y);
        let short=min(a.x,a.y);
        alpha=exp(-36.*short-3.*long)*saturate(1.-r);
        alpha+=exp(-38.*r*r);
    }else if v.style<3.5 {
        alpha=1.-smoothstep(0.28,1.,abs(uv.y));
    }
    return skill_blend(v,v.color*alpha);
}


struct Emblem {
    @builtin(position) clip:vec4f,
    @location(0) uv:vec2f,
}
@vertex fn emblem_vs(@builtin(vertex_index) id:u32)->Emblem {
    let q=vec2f(f32((id<<1u)&2u),f32(id&2u))*2.-1.;
    return Emblem(vec4f(q,0.,1.),q*0.5+0.5);
}
@fragment fn emblem_fs(e:Emblem)->@location(0) vec4f {
    let r=length(e.uv*2.-1.);
    return vec4f(skill_icon(e.uv),1.-smoothstep(0.98,1.,r));
}
