fn bundle(p:vec3f,t:f32)->vec3f {
    let y=p.y;
    let ring=fxFold(fxRotate(3.7*y)*p.xz,11.0);
    let root=0.056+0.29*max(0.0,y-0.236);
    let stem=max(max(-y,y-0.337),length(ring.xy-vec2f(root,0))-0.016);
    var m=vec3f(stem,1,0);
    let outer=fxFold(fxRotate(-1.13+2.7*y)*p.xz,13.0);
    let seed=sin(outer.z*2.39);
    let lengthY=0.326+0.046*seed;
    let u=clamp(y/lengthY,0.0,1.0);
    let width=0.022+0.011*sin(3.14159*u)-0.022*smoothstep(0.786,1.0,u);
    let x=0.078+0.056*u*u+0.021*u*sin(t*2.71+outer.z)-0.36*abs(outer.y);
    let blade=max(max(abs(outer.x-x)-0.008,abs(outer.y)-width),max(0.015-y,y-lengthY));
    if blade<m.x {m=vec3f(blade,2,outer.y);}
    let r=length(p.xz);
    let twine=round((y-0.121)/0.018);
    let h=0.121+clamp(twine,-2.0,2.0)*0.018;
    let fiber=length(vec2f(r-0.093,y-h))-0.0097;
    if fiber<m.x {m=vec3f(fiber,3,twine);}
    let knot=length(p-vec3f(0,0.123,0.102))-0.024;
    if knot<m.x {m=vec3f(knot,4,0);}
    let coal=length(vec3f(p.x,(p.y-0.324)*2.1,p.z))-0.079;
    if coal*0.46<m.x {m=vec3f(coal*0.46,5,r);}
    return m;
}
fn plume(h:f32,t:f32)->vec3f {
    let dir=fxPolar(11.1*h-2.17*t);
    return vec3f(0.072+0.104*h*sin(5.1*h-1.8*t)+0.053*h*dir.x,0.334+0.351*h,0.11*h*dir.y);
}
fn incense(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let aqua=vec3f(0.174,0.937,0.697);
    let firefly=vec3f(0.977,0.829,0.29);
    let cold=vec3f(0.264,0.487,1.0);
    var color=fxFloor(ro,rd,aqua*0.073,0.25);
    let tilt=fxRotate(0.549);
    let orig=vec3f(tilt*(ro.xy-vec2f(-0.116,0.052)),ro.z);
    let ray=vec3f(tilt*rd.xy,rd.z);
    let span=boxRange(orig,ray,vec3f(-0.169,0,-0.171),vec3f(0.17,0.398,0.173));
    var depth=span.x;
    var stop=4.0;
    for(var i=0;i<137 && depth<span.y;i++){
        let p=orig+ray*depth;
        let m=bundle(p,t);
        if m.x<0.00047 {
            let e=vec2f(0.00061,-0.00061);
            let n=normalize(e.xyy*bundle(p+e.xyy,t).x+e.yyx*bundle(p+e.yyx,t).x+
                            e.yxy*bundle(p+e.yxy,t).x+e.xxx*bundle(p+e.xxx,t).x);
            let light=0.39+0.71*max(0.0,dot(n,normalize(vec3f(-0.65,0.89,0.46))));
            let rim=pow(clamp(1.0+dot(ray,n),0.0,1.0),1.9);
            let grain=fbm3(p*123.0);
            color=vec3f(0.331,0.571,0.261)*light*(0.47+0.86*grain);
            if m.y==2.0 {
                color=mix(vec3f(0.166,0.412,0.253),vec3f(0.694,0.858,0.647),grain)*light;
                color+=aqua*0.31*fxGlow(m.z,0.0013);
            }
            if m.y==3.0 {
                color=mix(vec3f(0.313,0.123,0.761),firefly,0.5+0.5*cos(3.14159*m.z))*light;
            }
            if m.y==4.0 {color=fxBrass(n,ray,firefly);}
            if m.y==5.0 {color=firefly*(0.291+grain+0.198*sin(3.71*t));}
            color+=aqua*0.24*rim;
            stop=depth;
            break;
        }
        depth+=0.58*m.x;
    }
    let region=boxRange(ro,rd,vec3f(-0.311,0.32,-0.319),vec3f(0.418,0.733,0.321));
    var smoke=vec3f(0);
    var trans=1.0;
    depth=region.x+0.0061*hash21(floor(1024.0*rd.xy));
    for(var k=0;k<112 && depth<min(region.y,stop);k++){
        let p=ro+rd*depth;
        let h=clamp((p.y-0.334)/0.351,0.0,1.0);
        let q=p-plume(h,t);
        let twist=fxRotate(h*7.31-1.74*t)*q.xz;
        let haze=fbm3(vec3f(twist*26.4,p.y*17.8-t*2.43));
        let wind=0.5+0.5*sin(2.27*t-h*9.57);
        let width=0.033+0.095*h+0.039*wind;
        let r=length(vec2f(twist.x,twist.y*1.41));
        let density=smoothstep(0.41,1.164,1.0-r/width+1.26*(haze-0.309));
        let alpha=0.094*density*smoothstep(0.0,0.063,h)*(1.0-smoothstep(0.64,1.0,h));
        smoke+=mix(aqua,cold,h)*trans*alpha*(0.72+0.63*haze);
        trans*=1.0-alpha;
        depth+=0.0061;
    }
    color=color*trans+smoke;
    for(var i=0;i<73;i++){
        let f=f32(i);
        let age=fract(f*0.618034+t*(0.38+0.11*sin(f)));
        let p=plume(age,t);
        let r=0.029+0.121*age;
        let a=fxPolar(f*2.371+age*7.72);
        let delta=p+vec3f(a.x*r,0,a.y*r)-ro;
        if dot(delta,rd)>stop {continue;}
        color+=mix(firefly,aqua,age)*fxGlow(fxRay(delta,rd),0.0029)*sin(3.14159*age);
        if i%13==0 {color+=firefly*0.69*fxStar(delta,rd,0.0039)*sin(3.14159*age);}
    }
    return color;
}
fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let dx=0.229*(dpdx(rd)-dpdy(rd));
    return 0.5*(incense(ro,normalize(rd+dx),t)+incense(ro,normalize(rd-dx),t));
}
