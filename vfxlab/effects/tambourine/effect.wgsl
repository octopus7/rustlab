// Loose pairs of jingles ride on pins inside a bent rosewood hoop.
fn jingle(q: vec3f, clock: f32) -> vec2f {
    let f=fxFold(q.xy,12.0);
    let p=vec3f(f.xy,q.z);
    let r=length(q.xy);
    let slot=fxBox(p-vec3f(0.233,0,0),vec3f(0.057,0.046,0.028));
    let hoop=max(abs(r-0.233)-0.014,abs(p.z)-0.045);
    let wood=max(hoop,-slot);
    let trim=length(vec2f(r-0.235,abs(p.z)-0.044))-0.013;
    let pin=fxRod(p,vec3f(0.234,0,-0.052),vec3f(0.234,0,0.052))-0.004;
    let stud=length(vec3f(p.x-0.234,p.y,abs(p.z)-0.054))-0.009;
    let sway=sin(19.7*clock+1.04*f.z);
    let j=p-vec3f(0.234,0,0.006*sway);
    let axis=fxRotate(0.14*sway)*j.yz;
    let u=length(vec2f(j.x,axis.x));
    let z=abs(axis.y)-0.009-0.002*cos(22.0*clock+f.z);
    let disc=max(u-0.044,0.91*abs(z-0.003*cos(u*197.0))-0.002);
    let point=length(vec2f(u-0.041,z))-0.003;
    let rim=min(min(trim,stud),pin);
    var g=vec2f(wood,1);
    if rim<g.x {g=vec2f(rim,2);}
    if min(disc,point)<g.x {g=vec2f(min(disc,point),3);}
    let knot=length(q-vec3f(0,-0.236,0))-0.038;
    if knot<g.x {g=vec2f(knot,2);}
    let v=-q.y-0.236;
    for(var i=0;i<3;i++){
        let side=f32(i)-1.0;
        let wave=5.8*clock-39.0*v+side*1.72;
        let u2=q.x-v*(0.57*side+0.23*cos(wave));
        let z2=q.z-v*(0.26*sin(wave)+0.19*side);
        let edge=max(-v,v-0.152+0.024*side*side-0.44*abs(u2));
        let tail=0.46*max(edge,max(abs(u2)-0.027,abs(z2+u2*cos(wave))-0.004));
        if tail<g.x {g=vec2f(tail,4.0+f32(i));}
    }
    return g;
}

fn dance(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let groove=sin(9.73*time);
    let spin=fxRotate(-0.55+0.41*sin(1.73*time)+0.13*groove);
    let tilt=fxRotate(0.59+0.20*cos(2.3*time));
    let turn=fxRotate(-0.32*sin(2.3*time)-0.08*groove);
    let local=ro-vec3f(0.028*groove,0.383+0.014*cos(4.86*time),0);
    let q=vec3f(spin*local.xz,local.y).xzy;
    let d=vec3f(spin*rd.xz,rd.y).xzy;
    let a=vec3f(q.x,tilt*q.yz);
    let b=vec3f(d.x,tilt*d.yz);
    let o=vec3f(turn*a.xy,a.z);
    let v=vec3f(turn*b.xy,b.z);
    let amber=vec3f(1.0,0.54,0.068);
    let rose=vec3f(0.96,0.046,0.125);
    let blue=vec3f(0.051,0.71,0.85);
    var color=fxFloor(ro,rd,vec3f(0.19,0.061,0.021)*(1.0+0.37*groove),0.39);
    let box=boxRange(o,v,vec3f(-0.286,-0.408,-0.094),vec3f(0.286,0.287,0.094));
    var z=box.x;
    var depth=10.0;
    for(var j=0;j<142 && z<box.y;j++){
        let p=o+z*v;
        let hit=jingle(p,time);
        if hit.x<0.00037 {
            let e=vec2f(0.00042,-0.00042);
            let n=normalize(e.xxx*jingle(p+e.xxx,time).x+e.yyx*jingle(p+e.yyx,time).x+
                e.xyy*jingle(p+e.xyy,time).x+e.yxy*jingle(p+e.yxy,time).x);
            let lit=0.61+0.39*dot(n,normalize(vec3f(-0.48,0.84,0.51)));
            color=vec3f(0.64,0.085,0.044)*(0.77+0.43*noise3(p*vec3f(25,25,261)))*lit;
            if hit.y==2.0 {
                let angle=atan2(p.y,p.x);
                color=fxBrass(n,v,amber);
                if cos(60.0*angle)<-0.49 {color*=0.64;}
            }
            if hit.y==3.0 {color=fxBrass(n,v,vec3f(0.81,0.89,1.0));}
            if hit.y>=4.0 {
                let tint=select(select(blue,amber,hit.y==5.0),rose,hit.y==4.0);
                color=tint*lit+0.23*pow(1.0-abs(dot(n,v)),3.0);
            }
            depth=z;
            break;
        }
        z+=0.92*hit.x;
    }
    let ring=fxPlane(o,v,vec3f(0,0,1),0.0);
    if ring>0.0 && ring<depth {
        let c=o+ring*v;
        let pulse=fract(3.09*time);
        let r=length(c.xy);
        let contour=0.270+0.132*pulse+0.008*cos(12.0*atan2(c.y,c.x));
        color+=amber*0.47*(1.0-pulse)*fxGlow(r-contour,0.0043);
    }
    for(var i=0;i<12;i++){
        let k=f32(i);
        let dir=fxPolar(k*fxTau/12.0);
        let p=vec3f(dir*0.272,0);
        let t=fract(3.09*time+k*0.573);
        let tint=select(blue,amber,i%3!=0);
        if dot(p-o,v)<depth {
            color+=tint*exp(-3.6*t)*1.45*fxStar(p-o,v,0.007);
        }
        for(var j=0;j<3;j++){
            let w=f32(j)-1.0;
            let vel=vec3f(fxRotate(w*0.41)*dir,0.51*w);
            let end=p+vel*(0.136*t);
            let streak=fxTrail(o,v,end-vel*(0.025*t),end);
            if streak.z<depth {color+=tint*(1.0-t)*fxGlow(streak.x,0.0035);}
        }
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(dance(ro,normalize(rd+0.23*(du+dv)),time)
             + dance(ro,normalize(rd-0.23*(du+dv)),time));
}
