const gold=vec3f(1.0,0.56,0.097);
const ink=vec3f(0.082,0.37,1.0);
const iceblue=vec3f(0.71,0.91,1);

fn linework(h:f32)->vec3f {
    let ps=array<vec2f,7>(vec2f(0.082,0.248),vec2f(-0.196,-0.024),vec2f(-0.029,-0.013),
                  vec2f(-0.116,-0.251),vec2f(0.166,0.044),vec2f(0.013,0.039),vec2f(0.082,0.248));
    let k=clamp(i32(floor(h*6.0)),0,5);
    return vec3f(mix(ps[k],ps[k+1],h*6.0-f32(k)),0.038*sin(h*12.56637));
}

fn brush(p:vec3f)->vec2f {
    let r=length(p.xy);
    let shaft=max(r-0.014,abs(p.z-0.159)-0.093);
    let nib=max(r-0.43*p.z,abs(p.z-0.031)-0.031);
    let crest=length(vec2f(r,p.z-0.25))-0.021;
    let ferrule=max(r-0.024,abs(p.z-0.074)-0.016);
    let rim=length(vec2f(r-0.024,abs(p.z-0.074)-0.014))-0.0047;
    var hit=vec2f(min(crest,min(rim,ferrule)),1);
    if shaft<hit.x {hit=vec2f(shaft,2);}
    if nib<hit.x {hit=vec2f(nib,3);}
    return hit;
}

fn script(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let turn=fxRotate(-0.27*cos(1.24*t));
    let x=turn*ro.xz;
    let y=turn*rd.xz;
    let o=vec3f(x.x,ro.y-0.314,x.y);
    let d=vec3f(y.x,rd.y,y.y);
    let phase=fract(t*0.386+0.947);
    let start=linework(phase);
    let z=normalize(vec3f(0.636-1.78*start.x,0.39-1.24*start.y,0.43));
    let a=normalize(cross(z,vec3f(0,1,0)));
    let b=cross(z,a);
    let basis=transpose(mat3x3f(a,b,z));
    let p=basis*(o-start);
    let v=basis*d;
    var col=fxFloor(ro,rd,vec3f(0.067,0.112,0.196),0.31);
    let span=boxRange(p,v,vec3f(-0.032,-0.032,-0.001),vec3f(0.032,0.032,0.281));
    var depth=10.0;
    var reach=span.x;
    for(var j=0;j<64 && reach<span.y;j++){
        let q=p+v*reach;
        let s=brush(q);
        if s.x<0.00037 {
            let e=vec2f(0.00043,-0.00043);
            let n=normalize(e.xyy*brush(q+e.xyy).x+e.yyx*brush(q+e.yyx).x
                           +e.yxy*brush(q+e.yxy).x+e.xxx*brush(q+e.xxx).x);
            col=fxBrass(n,v,gold)+gold*0.18;
            if s.y==2.0 {
                let seam=0.5+0.5*sin(q.z*244.0+atan2(q.y,q.x)*3.0);
                let tone=mix(vec3f(0.62,0.086,0.13),gold,smoothstep(0.77,0.96,seam));
                col=fxBrass(n,v,tone)+tone*0.37;
            }
            if s.y==3.0 {col=ink*(0.18+0.57*noise3(q*181.0)+0.64*exp(-q.z*59.0));}
            depth=reach;
            break;
        }
        reach+=s.x*0.74;
    }
    var prior=linework(0);
    var charge=0.0;
    var core=0.0;
    for(var j=1;j<=108;j++){
        let h=f32(j)/108.0;
        let q=linework(h);
        let wire=fxTrail(o,d,prior,q);
        if wire.z<depth {
            let age=fract(phase-h+(1.0-wire.y)/108.0);
            let power=0.26+0.74*(1.0-age);
            charge=max(charge,power*fxGlow(wire.x,0.011));
            core=max(core,power*fxGlow(wire.x,0.0037));
        }
        prior=q;
    }
    col+=ink*charge+iceblue*core;
    col+=gold*fxStar(start-o,d,0.018)+iceblue*fxStar(start-o,d,0.0078);
    for(var j=0;j<71;j++){
        let k=f32(j);
        let h=fract(t*1.23+hash21(vec2f(k,0.19)));
        let source=linework(fract(phase-h*0.36));
        let axis=vec3f(fxPolar(k*2.41)*(0.041+0.107*hash21(vec2f(0.67,k))),0.071*sin(k));
        let q=source+h*axis-vec3f(0,0.065*h*h,0);
        let s=fxTrail(o,d,q,q-axis*0.17);
        if s.z<depth {col+=mix(gold,ink,h)*(1.0-s.y)*(1.0-h)*fxGlow(s.x,0.0021);}
    }
    for(var j=0;j<6;j++) {
        let k=f32(j);
        var previous=linework(k/6.0);
        var fork=1.0;
        for(var m=1;m<=23;m++) {
            let h=f32(m)/23.0;
            let r=vec3f(k,t*8.71,f32(m));
            let delta=vec3f(noise3(r),noise3(r.yzx),noise3(r.zxy))-0.5;
            let q=linework((k+h)/6.0)+delta*0.083*sin(h*3.14159);
            let s=fxTrail(o,d,previous,q);
            if s.z<depth {fork=min(fork,s.x);}
            previous=q;
        }
        col+=gold*fxStar(previous-o,d,0.0043)+ink*fxGlow(fork,0.0019)*0.63;
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let r=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(script(ro,normalize(rd+r),time)+script(ro,normalize(rd-r),time));
}
