fn vapor(p:vec3f,t:f32)->f32{
    let v=vec3f(abs(p.x)-0.271,p.y+0.094+0.027*sin(2.03*t+p.x*4.19),p.z);
    var d=length(v*vec3f(0.902,1.74,1.28))-0.098;
    for(var i=0;i<9;i++){
        let k=f32(i);
        let r=0.049+0.023*hash21(vec2f(3.0,k));
        let u=vec3f(fxPolar(k*fxTau/9.0)*vec2f(0.105,0.056),0.042*sin(k*2.9+t*1.51)+0.034).xzy;
        let s=length(v-u)-r;
        let h=clamp(0.5+0.5*(s-d)/0.024,0.0,1.0);
        d=mix(s,d,h)-0.024*h*(1.0-h);
    }
    let bump=length(v-vec3f(-0.022,0.052,0.011))-0.079;
    let tip=length(v-vec3f(0.063,0.035,-0.021))-0.059;
    let b=min(bump,tip);
    let blend=clamp(0.5+0.5*(b-d)/0.021,0.0,1.0);
    return mix(b,d,blend)-0.021*blend*(1.0-blend);
}
fn hueBand(i:i32)->vec3f{
    var colors=array<vec3f,7>(vec3f(0.673,0.252,1),vec3f(0.269,0.221,1),vec3f(0.135,0.756,1),vec3f(0.155,1,0.569),vec3f(1,0.854,0.159),vec3f(1,0.427,0.066),vec3f(1.0,0.096,0.234));
    return colors[i];
}
fn rainbowRay(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let rot=fxRotate(0.29*sin(1.2*t));
    let rel=ro-fxCenter;
    let o=vec3f(rot*rel.xz,rel.y).xzy;
    let d=vec3f(rot*rd.xz,rd.y).xzy;
    var c=fxFloor(ro,rd,vec3f(0.151,0.146,0.258),0.429);
    var depth=4.0;
    let range=boxRange(o,d,vec3f(-0.475,-0.26,-0.161),vec3f(0.475,0.104,0.187));
    var s=range.x;
    for(var i=0;i<79;i++){
        if s>range.y{break;}
        let p=o+d*s;
        let h=vapor(p,t);
        if h<0.0004{
            depth=s;
            let e=vec2f(0.0007,0.0);
            let n=normalize(vec3f(vapor(p+e.xyy,t),vapor(p+e.yxy,t),vapor(p+e.yyx,t))-h);
            let fres=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let light=0.51+0.45*dot(n,normalize(vec3f(-0.51,1.0,0.55)));
            c=mix(vec3f(0.216,0.224,0.638),vec3f(0.993,0.936,0.98),light);
            c+=vec3f(0.214,0.302,0.429)*fres;
            c*=0.913+0.113*fbm3(p*74.0);
            break;
        }
        s+=0.674*h;
    }
    let sky=o+vec3f(0,0.102,0);
    let limits=boxRange(sky,d,vec3f(-0.381,-0.023,-0.113),vec3f(0.381,0.413,0.113));
    var step=limits.x;
    var haze=0.0;
    for(var i=0;i<88;i++){
        if step>min(limits.y,depth){break;}
        let p=sky+step*d;
        let a=atan2(p.y,p.x);
        let height=max(0.0,p.y);
        let z=0.059*sin(3.0*a+t*1.8)*height*3.0;
        let r=length(vec2f(p.x,p.y/1.14));
        let u=clamp(round((r-0.205)/0.022),0.0,6.0);
        let b=r-0.205-u*0.022;
        let w=length(vec2f(b,p.z-z));
        let h=max(w-0.0092,-p.y-0.012);
        haze=max(haze,fxGlow(w,0.016));
        if h<0.00042{
            depth=step;
            let f=0.5+0.5*sin(7.0*a+t*3.1-u*0.71);
            let lum=0.72+0.34*f+0.34*(0.5+0.5*sign(p.z-z));
            c=hueBand(i32(u))*lum+vec3f(0.92,0.82,1)*fxGlow(b+0.004,0.0017)*0.41;
            break;
        }
        step+=h*0.62;
    }
    c+=vec3f(0.19,0.203,0.368)*haze*0.5;
    for(var i=0;i<82;i++){
        let k=f32(i);
        let f=fract(k*0.763+t*0.73);
        let center=vec3f(sign(cos(k*7.21))*(0.167+hash21(vec2f(k,7))*0.211),-0.121-f*0.237,0.18*(hash21(vec2f(k,8))-0.5));
        let q=fxTrail(o,d,center,center+vec3f(0,0.016,0));
        if q.z<depth{c+=hueBand(i%7)*fxGlow(q.x,0.0024)*sin(f*3.14159)*0.73;}
    }
    for(var j=0;j<14;j++){
        let f=fract(f32(j)*0.756+t*0.24);
        let x=fxPolar(f*3.141593)*(0.367+0.032*sin(f32(j)));
        let w=vec3f(x.x,1.14*x.y-0.106,0.074)-o;
        if dot(w,d)<depth{c+=vec3f(0.974,0.826,0.48)*fxStar(w,d,0.0042)*sin(f*3.14159);}
    }
    return c;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(rainbowRay(ro, normalize(rd+offset), time) + rainbowRay(ro, normalize(rd-offset), time));
}
