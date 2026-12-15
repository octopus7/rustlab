// Material adapter for the target of the shared stage.
struct Skin {
    p:vec3f, local:vec3f, n:vec3f, v:vec3f, lit:vec3f,
    paint:vec4f, k:f32, t:f32,
}
struct Control { light:vec4f, layer:vec4f }
@group(0) @binding(5) var coat_map:texture_2d<f32>;
@group(0) @binding(6) var coat_repeat:sampler;
@group(0) @binding(7) var<uniform> control:Control;

fn tile(uv:vec2f)->vec4f {return textureSampleLevel(coat_map,coat_repeat,uv,0.);}
fn tri(p:vec3f,n:vec3f)->vec4f {
    let b=n*n;
    let w=b*b/max(dot(b,b),0.0001);
    return tile(p.zy)*w.x+tile(p.xz)*w.y+tile(p.xy)*w.z;
}
fn joint(i:i32)->vec3f {return enemy(i)-enemy(0);}
fn skin(i:Vary,lit:vec3f)->Skin {
    return Skin(i.p-enemy(0),i.local,normalize(i.n),normalize(g.eye_time.xyz-i.p),lit,
        i.paint,control.layer.x,g.eye_time.w);
}
fn affected(i:Vary)->bool {
    return control.layer.x>0. && i.paint.w<3.5 && i.p.x>0. && i.p.y>=-0.01
        && abs(i.p.z)<1.6 && i.p.x<2.8;
}
fn skill_offset(i:Vary)->vec3f {
    if affected(i) {return deform(skin(i,i.paint.rgb));}
    return vec3f(0.);
}
fn skill_reflection(i:Vary,lit:vec3f)->vec3f {
    if !affected(i) {return lit;}
    let c=coat(skin(i,lit));
    if c.a<0.5 {discard;}
    return c.rgb;
}
fn skill_tint(i:Vary,lit:vec3f,n:vec3f,v:vec3f)->vec3f {
    return skill_reflection(i,lit);
}
@vertex fn mask_vs(v:Solid)->Vary {
    var i=world_vertex(v);
    i.clip=g.daylight*vec4f(i.p,1.);
    return i;
}
@fragment fn mask_fs(i:Vary) {
    if affected(i) && coat(skin(i,i.paint.rgb)).a<0.5 {discard;}
}
fn skill_light(index:i32)->Light {
    let p=enemy(2)+vec3f(-0.27,0.13,0.23);
    return Light(vec4f(p,0.42),select(vec4f(0.),control.light,index==0));
}
fn skill_ambient()->f32 {return 0.86;}

// General SFX draws its own indexed meshes and particle batches after the stage.
fn skill_geo(p:vec3f,k:f32)->Geo {return Geo();}
fn skill_color(i:Vary,n:vec3f,v:vec3f)->vec3f {return i.paint.rgb;}
fn skill_fx(input:vec4f)->Fx {return Fx();}
fn skill_blend(v:FlameVary,c:vec4f)->vec4f {return c;}
fn skill_icon(uv:vec2f)->vec3f {return vec3f(0.);}
