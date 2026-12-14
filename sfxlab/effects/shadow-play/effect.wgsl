fn cutout(p:vec2f,a:vec2f,b:vec2f)->f32{
    let v=b-a;
    return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.0,1.0));
}
fn steed(q:vec2f,t:f32)->f32{
    let p=q-vec2f(0,0.009*sin(t*8.2));
    var s=length(p*vec2f(0.52,1.0))-0.041;
    s=min(s,cutout(p,vec2f(0.051,0.002),vec2f(0.079,0.069))-0.021);
    s=min(s,cutout(p,vec2f(0.071,0.065),vec2f(0.113,0.056))-0.016);
    s=min(s,cutout(p,vec2f(0.081,0.063),vec2f(0.072,0.091))-0.0057);
    let tip=vec2f(-0.137,0.021+0.024*cos(t*9.01));
    let curl=vec2f(-0.096,0.034+0.009*cos(t*9.01));
    s=min(s,cutout(p,vec2f(-0.054,0.012),curl)-0.009);
    s=min(s,cutout(p,curl,tip)-0.011);
    s=max(s,0.0035-length(p-vec2f(0.089,0.068)));
    for(var i=0;i<4;i++){
        let x=select(-0.051,0.051,i<2);
        let phase=t*8.21+f32(i)*3.041+sign(x)*1.32;
        let knee=vec2f(x+0.034*sin(phase),-0.058);
        let hoof=vec2f(x+0.062*sin(phase+0.62),-0.087-0.022*cos(phase));
        s=min(s,cutout(p,vec2f(x,-0.009),knee)-0.009);
        s=min(s,cutout(p,knee,hoof)-0.005);
    }
    return s;
}
fn shadowLamp(p:vec3f)->vec2f{
    let r=length(p.xz);
    let v=abs(p.y);
    let silk=max(r-0.204+0.741*p.y*p.y,v-0.192);
    let ring=length(vec2f(r-0.179,v-0.186))-0.016;
    let lid=max(r-0.179+0.9*(v-0.196),abs(v-0.207)-0.018);
    let knob=length(vec3f(p.x,(v-0.229)*1.52,p.z))-0.045;
    let handle=length(vec2f(length(p.xy-vec2f(0,0.303))-0.069,p.z))-0.0077;
    let tassel=max(abs(p.y+0.309)-0.058,r-0.026+0.16*(p.y+0.309));
    let frame=min(min(lid,knob),min(ring,handle));
    if frame<min(silk,tassel){return vec2f(frame,1.0);}
    if tassel<silk{return vec2f(tassel,2.0);}
    return vec2f(silk,0);
}
fn shadowRay(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let gold=vec3f(1.0,0.487,0.113);
    let dim=vec3f(0.104,0.009,0.024);
    let cherry=vec3f(0.617,0.029,0.041);
    let amber=vec3f(0.996,0.664,0.291);
    let spin=fxRotate(0.189*t);
    let tilt=fxRotate(0.178*sin(t*1.86));
    let rel=ro-fxCenter-vec3f(0,0.017*sin(2.4*t),0);
    let offset=vec3f(spin*rel.xz,rel.y).xzy;
    let view=vec3f(spin*rd.xz,rd.y).xzy;
    let o=vec3f(tilt*offset.xy,offset.z);
    let d=vec3f(tilt*view.xy,view.z);
    var c=fxFloor(ro,rd,cherry*0.33,0.389);
    let box=boxRange(o,d,vec3f(-0.217,-0.389,-0.216),vec3f(0.217,0.394,0.216));
    var depth=4.0;
    var s=box.x;
    for(var j=0;j<72;j++){
        if s>box.y{break;}
        let p=o+d*s;
        let hit=shadowLamp(p);
        if hit.x<0.00035{
            depth=s;
            let angle=atan2(p.z,p.x);
            let e=vec2f(0.00041,0);
            let n=normalize(vec3f(shadowLamp(p+e.xyy).x,shadowLamp(p+e.yxy).x,shadowLamp(p+e.yyx).x)-hit.x);
            if hit.y==1.0{
                c=fxBrass(n,d,gold);
                if abs(abs(p.y)-0.214)<0.008 {c*=cherry;}
            }else if hit.y==2.0{
                c=cherry*(0.67+0.34*cos(24.0*angle))+gold*fxGlow(abs(p.y+0.309)-0.045,0.0027);
            }else{
                let u=(fract((angle+t*1.08-0.768)*4.0/fxTau+0.5)-0.5)*0.318;
                let q=vec2f(u,p.y+0.024);
                let horse=steed(q,t);
                let x=abs(fract((angle+t*0.49)*8.0/fxTau+0.5)-0.5)*0.162;
                let trunk=max(x-0.006,abs(p.y+0.052)-0.074);
                let branch1=max(max(x-0.027+0.32*(p.y+0.036),p.y-0.067),-p.y-0.057);
                let branch2=max(max(x-0.023+0.37*(p.y-0.017),p.y-0.108),-p.y-0.004);
                let branch3=max(max(x-0.017+0.256*(p.y-0.068),p.y-0.132),0.043-p.y);
                let tree=min(min(trunk,branch1),min(branch2,branch3));
                let marker=abs(abs(p.y)-0.143);
                let ridge=abs(sin(32.0*angle))+abs(p.y-0.152)*46.0;
                let thread=0.86+0.191*noise3(p*347.0);
                c=mix(amber,cherry,smoothstep(0.008,0.164,abs(p.y)))*thread;
                c*=0.74+0.34*abs(dot(n,d));
                c*=0.54+0.46*smoothstep(-0.004,0.002,tree);
                c=mix(dim,c,smoothstep(-0.0024,0.0017,horse));
                c+=gold*fxGlow(marker,0.002);
                c+=amber*fxGlow(ridge-0.59,0.089);
            }
            break;
        }
        s+=hit.x*0.79;
    }
    for(var i=0;i<53;i++){
        let k=f32(i);
        let f=fract(0.241*t+k*0.763);
        let q=vec3f(fxPolar(1.38*t+k*3.721)*(0.254+0.079*cos(k)),0.671*(f-0.5)).xzy-o;
        if dot(q,d)<depth{c+=amber*fxGlow(fxRay(q,d),0.0038)*sin(3.14159*f);}
    }
    return c;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(shadowRay(ro, normalize(rd+offset), time) + shadowRay(ro, normalize(rd-offset), time));
}
