// The dipole, its two caps and every moving mote share the same tilted axis.
fn mineral(p: vec3f) -> vec2f {
    let r = fxFold(p.xz,7.0).x;
    let h = abs(p.y);
    let body = max(r-0.091+0.21*h, (h+0.73*r-0.251)*0.73);
    let link = max(r-0.081,abs(h-0.122)-0.015)-0.003;
    let edge = length(vec2f(length(p.xz)-0.088,abs(h-0.122)-0.017))-0.005;
    let nail = max(r-0.057,abs(h-0.192)-0.017);
    let metal = min(min(link,edge),nail);
    let cap = max(abs(h-0.218)-0.021,0.73*(r+0.77*h-0.209));
    if min(cap,metal)<body {
        return select(vec2f(metal,1.0),vec2f(cap,2.0),cap<metal);
    }
    return vec2f(body,0.0);
}

fn fieldPoint(u: f32,dir: vec2f,w: f32) -> vec3f {
    let a=3.14159265*u;
    let radial=w*sin(a);
    return vec3f(dir.x*radial,0.229*cos(a)+0.076*sin(2.0*a),dir.y*radial);
}

fn magnetic(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let lift=vec3f(0,0.32+0.029*sin(time*2.4),0);
    let tilt=fxRotate(0.40+0.26*sin(time*1.5));
    let roll=fxRotate(-0.78*time);
    let v=vec3f(tilt*(ro-lift).xy,ro.z);
    let w=vec3f(tilt*rd.xy,rd.z);
    let o=vec3f((roll*v.xz).x,v.y,(roll*v.xz).y);
    let d=vec3f((roll*w.xz).x,w.y,(roll*w.xz).y);
    let bottom=vec3f(0.99,0.137,0.031);
    let top=vec3f(0.04,0.75,0.98);
    let brass=vec3f(1.0,0.70,0.30);
    var c=fxFloor(ro,rd,bottom*0.174,0.226);
    let range=boxRange(o,d,vec3f(-0.114,-0.26,-0.114),vec3f(0.114,0.26,0.114));
    var t=range.x;
    var last=10.0;
    for(var j=0;j<78 && t<range.y;j++){
        let hit=o+t*d;
        let sd=mineral(hit);
        if sd.x<0.00025 {
            let e=vec2f(0.0005,-0.0005);
            let n=normalize(e.xyy*mineral(hit+e.xyy).x + e.yyx*mineral(hit+e.yyx).x
                +e.yxy*mineral(hit+e.yxy).x + e.xxx*mineral(hit+e.xxx).x);
            let pole=mix(bottom,top,smoothstep(-0.073,0.073,hit.y));
            let shade=fxBrass(n,d,vec3f(0.32,0.39,0.46));
            let hematite=fbm3(hit*vec3f(30.0,93.0,30.0));
            let grain=noise3(hit*320.0);
            let vein=fxGlow(hematite-0.56+0.040*grain,0.019);
            let split=smoothstep(0.08,0.21,abs(hit.y));
            c=shade*(hematite+0.32*grain)+pole*(0.50*vein+0.24*split);
            if sd.y==1.0 {
                let s=fxFold(hit.xz,14.0);
                let gem=abs(s.y)+abs(abs(hit.y)-0.122);
                c=fxBrass(n,d,brass)*(0.86+0.2*grain);
                if gem<0.009 {c=0.076*brass+pole*0.30; }
            }
            if sd.y==2.0 { c=0.82*pole+shade+0.39*vein; }
            last=t;
            break;
        }
        t+=0.85*sd.x;
    }

    // Current loops in independent azimuthal planes. Keep far segments behind the ore.
    for(var j=0;j<13;j++){
        let k=f32(j);
        let seed=hash21(vec2f(k,3.37));
        let arm=fxPolar(k*(fxTau/13.0)+time*0.31);
        let width=0.231+0.134*seed;
        let flow=fract(time*(0.43+0.27*seed)+seed*7.0);
        var b=fieldPoint(0.0,arm,width);
        for(var i=1;i<=28;i++){
            let a=b;
            b=fieldPoint(f32(i)/28.0,arm,width);
            let tr=fxTrail(o,d,a,b);
            if tr.z>last || tr.x>0.031 { continue; }
            let u=(f32(i)-1.0+tr.y)/28.0;
            let q=0.5-abs(fract(u-flow)-0.5);
            let color=mix(top,bottom,smoothstep(0.28,0.72,u));
            let energy=0.14+0.92*exp(-q*28.0);
            c+=energy*color*fxGlow(tr.x,0.0011+0.0008*seed);
        }
        for(var i=0;i<7;i++){
            let u=fract(flow+f32(i)/7.0+0.028*hash21(vec2f(f32(i),k)));
            let p=fieldPoint(u,arm,width);
            let tr=fxTrail(o,d,p,fieldPoint(min(1.0,u+0.012),arm,width));
            if tr.z<last {
                let ore=mix(top,bottom,u)+brass*0.43;
                c+=ore*fxGlow(tr.x,0.0022)*sin(u*3.14159);
            }
        }
    }
    for(var i=0;i<2;i++){
        let delta=vec3f(0,select(-0.231,0.231,i==0),0)-o;
        let col=select(bottom,top,i==0);
        c+=col*fxGlow(fxRay(delta,d),0.026)*0.39;
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let e=0.217*(dpdx(rd)-dpdy(rd));
    return 0.5*(magnetic(ro,normalize(rd+e),time)+magnetic(ro,normalize(rd-e),time));
}
