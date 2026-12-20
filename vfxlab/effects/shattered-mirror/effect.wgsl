// Tracery in a chamber visible only by reflection. Both the normal and the
// hit point are varied per shard to give separate reflections in motion.
fn roseWindow(p: vec3f, ray: vec3f, t: f32) -> vec3f {
    let z=max(0.05,abs(ray.z));
    let q=0.71*p.xy+0.37*ray.xy/z+vec2f(0.0,0.008);
    let r=length(q);
    let fold=fxFold(fxRotate(0.26)*q,12.0);
    let iris=length((fold.xy-vec2f(0.186,0.0))*vec2f(0.43,1.0));
    let tear=length((fold.xy-vec2f(0.27,0.0))*vec2f(0.78,1.0));
    let diamond=abs(fold.x-0.104)*0.32+abs(fold.y);
    let center=abs(r-0.051);
    let outline=min(min(abs(iris-0.036),abs(tear-0.041)),min(center,abs(diamond-0.026)));
    let frameLine=min(abs(r-0.326),abs(r-0.350));
    let dark=vec3f(0.04,0.036,0.15);
    let red=vec3f(0.81,0.12,0.26);
    let topaz=vec3f(1.0,0.65,0.12);
    let sapphire=vec3f(0.08,0.22,0.69);
    let gleam=vec3f(0.18,0.71,1.0);
    var col=select(sapphire,dark,r>0.350);
    if iris<0.036 {col=mix(gleam,sapphire,iris/0.04);}
    if tear<0.041 {col=mix(red,topaz,0.36+0.25*sin(fold.z*1.571));}
    if diamond<0.023 || r<0.051 {col=topaz;}
    if r>0.327 && r<0.35 {col=red;}
    let vein=min(outline,frameLine);
    col*=0.83+0.31*noise3(vec3f(q*73.0,0.47));
    col=mix(vec3f(0.03,0.02,0.06),col,smoothstep(0.0013,0.0045,vein));
    col+=topaz*0.42*fxGlow(r-0.34,0.004);
    if r>0.369 {
        let grille=abs(fract(q.x*8.0)-0.5);
        col+=glowPane(grille,q.y,t);
    }
    return col;
}

fn glowPane(grille: f32, y: f32, t: f32) -> vec3f {
    return vec3f(0.21,0.44,0.89)*exp(-14.0*grille)*(0.73+0.24*cos(5.0*y+t)) + vec3f(0.68,0.24,0.05)*exp(-18.0*abs(fract(y*2.63)-0.5));
}

fn silverRay(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let heading=fxRotate(0.14*cos(0.89*time));
    let a=heading*ro.xz;
    let b=heading*rd.xz;
    let lean=fxRotate(0.124);
    let o=vec3f(a.x,lean*vec2f(ro.y-0.306-0.015*sin(2.0*time),a.y));
    let d=vec3f(b.x,lean*vec2f(rd.y,b.y));
    let crack=smoothstep(-0.74,0.84,-cos(time*1.53));
    var color=fxFloor(ro,rd,vec3f(0.10,0.10,0.28),0.3);
    var depth=8.0;
    var haze=vec3f(0);
    for(var j=0;j<12;j++){
        let f=f32(j);
        let seed=hash21(vec2f(f,0.91));
        let angle=fxTau*f/12.0+0.107;
        let spread=crack*(0.035+0.062*seed);
        let shift=vec3f(fxPolar(angle)*spread,0.28*crack*(seed-0.49));
        let rotation=fxRotate(-angle);
        let pitch=fxRotate(crack*0.32*sin(1.64*time+f*1.24));
        let yaw=fxRotate(crack*0.33*cos(0.91*time-f));
        let u=rotation*(o-shift).xy;
        let v=rotation*d.xy;
        let ox=yaw*vec2f(u.x-0.157,o.z-shift.z);
        let dx=yaw*vec2f(v.x,d.z);
        let origin=vec3f(ox.x+0.157,pitch*vec2f(u.y,ox.y));
        let dir=vec3f(dx.x,pitch*vec2f(v.y,dx.y));
        let bounds=boxRange(origin,dir,vec3f(-0.002,-0.085,-0.007),vec3f(0.299,0.085,0.007));
        if bounds.y<bounds.x || bounds.x>depth {continue;}
        var t=bounds.x;
        for(var k=0;k<28 && t<min(depth,bounds.y);k++){
            let q=origin+dir*t;
            let radius=length(q.xy);
            let offset=0.015*(abs(fract(q.x*12.32+0.5)-0.5)*2.0)
                -0.018*abs(fract(q.x*22.5+0.5)-0.5);
            let corner=abs(q.y-offset)-q.x*0.268;
            let boundary=max(radius-0.291,corner+0.0011);
            let dist=max(boundary*0.64,abs(q.z)-0.005);
            if dist<0.00029 {
                depth=t;
                let localN=normalize(vec3f(q.x*0.22,q.y*0.22,sign(q.z)));
                let unpitch=transpose(pitch)*localN.yz;
                let unyaw=transpose(yaw)*vec2f(localN.x,unpitch.y);
                let n=vec3f(transpose(rotation)*vec2f(unyaw.x,unpitch.x),unyaw.y);
                let reflected=reflect(d,n);
                let tap=o+d*t;
                let pane=roseWindow(tap,reflected,time);
                let silver=fxBrass(n,d,vec3f(0.41,0.69,0.91));
                let rim=abs(radius-0.283);
                let frame=select(0.0,1.0,rim<0.008);
                color=0.85*pane+0.43*silver;
                color=mix(color,fxBrass(n,d,vec3f(0.99,0.63,0.24))+0.15,frame);
                color+=vec3f(0.26,0.78,1.0)*fxGlow(boundary,0.0019);
                color+=vec3f(0.8,0.55,0.28)*fxGlow(rim,0.0014);
                if boundary > -0.00034 && abs(q.z)<0.0049 {color=vec3f(0.24,0.61,0.84);}
                break;
            }
            t+=dist;
        }
    }
    for(var i=0;i<36;i++){
        let f=f32(i);
        let seed=hash21(vec2f(f,2));
        let a=f*fxTau/36.0+0.17*time;
        let p=vec3f(fxPolar(a)*(0.296+0.127*crack*seed),(seed-0.5)*crack*0.49);
        let ray=p-o;
        if dot(ray,d)<depth {
            if i%3==0 {
                let rim=fxRotate(time*1.6+f);
                let right=normalize(vec3f(d.z,0,-d.x)+vec3f(0.000001,0,0));
                let pos=rim*vec2f(dot(ray,right),dot(ray,cross(d,right)));
                let kite=abs(pos.x)+abs(pos.y)*0.47;
                let width=0.009*seed+0.002;
                haze+=vec3f(0.48,0.71,0.92)*(1.0-smoothstep(width-0.001,width,kite))*crack;
            }
            haze+=vec3f(0.41,0.82,1.0)*fxStar(ray,d,0.0018+0.0021*seed)*crack;
        }
    }
    return color+haze;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(silverRay(ro, normalize(rd+offset), time) + silverRay(ro, normalize(rd-offset), time));
}
