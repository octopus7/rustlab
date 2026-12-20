// An immutable voxel lattice is traversed one cell at a time. The sculpture
// samples a displaced copy of the lattice just behind a moving fracture.
fn form(p: vec3f,r: vec3f) -> f32 {
    return (length(p/r)-1.0)*min(min(r.x,r.y),r.z);
}

fn unionMemory(a: f32,b: f32,k: f32) -> f32 {
    let u=max(0.0,1.0-abs(a-b)/k);
    return min(a,b)-0.25*k*u*u;
}

fn memory(p: vec3f) -> f32 {
    let q=vec3f(abs(p.x),p.y,p.z);
    let dome=form(q-vec3f(0,0.115,-0.038),vec3f(0.181,0.195,0.196));
    let jaw=form(q-vec3f(0,-0.037,0.035),vec3f(0.132,0.164,0.139));
    let chin=form(q-vec3f(0,-0.151,0.105),vec3f(0.070,0.055,0.078));
    let ear=form(q-vec3f(0.163,0.004,-0.021),vec3f(0.035,0.069,0.049));
    let nose=fxRod(q,vec3f(0,0.108,0.125),vec3f(0,-0.003,0.214))-0.023;
    let lips=form(q-vec3f(0,-0.088,0.16),vec3f(0.052,0.019,0.026));
    let socket=form(q-vec3f(0.070,0.054,0.155),vec3f(0.061,0.042,0.036));
    let neck=form(q-vec3f(0,-0.212,-0.055),vec3f(0.106,0.165,0.106));
    let breast=form(q-vec3f(0,-0.326,-0.047),vec3f(0.236,0.061,0.156));
    var s=unionMemory(unionMemory(dome,jaw,0.06),chin,0.035);
    s=unionMemory(s,ear,0.019);
    s=unionMemory(s,nose,0.038);
    s=unionMemory(s,lips,0.016);
    s=-unionMemory(-s,socket,0.018);
    s=unionMemory(s,neck,0.038);
    s=unionMemory(s,breast,0.039);
    return max(s,-0.33-p.y);
}

fn memoryRay(ro: vec3f, rd: vec3f, t: f32) -> vec3f {
    let rot=fxRotate(0.49+0.13*cos(t));
    let u=rot*ro.xz;
    let v=rot*rd.xz;
    let o=vec3f(u.x-0.05,ro.y-0.323,u.y)*1.164;
    let d=vec3f(v.x,rd.y,v.y);
    let box=boxRange(o,d,vec3f(-0.489,-0.331,-0.302),vec3f(0.32,0.445,0.302));
    var col=fxFloor(ro,rd,vec3f(0.073,0.11,0.24),0.27);
    if box.y<=box.x {return col;}
    let front=-0.153-0.085*cos(t*1.59+1.47);
    let teal=vec3f(0.039,0.57,0.86);
    let violet=vec3f(0.65,0.28,1.0);
    let spacing=0.017;
    let exact=select(vec3f(1e-8),d,abs(d)>vec3f(1e-8));
    let stride=sign(exact);
    let dt=spacing/abs(exact);
    var cell=floor((o+d*(box.x+0.00007))/spacing);
    var stop=((cell+max(stride,vec3f(0.0)))*spacing-o)/exact;
    var depth=box.x;
    var haze=vec3f(0);
    for(var i=0;i<121 && depth<box.y;i++){
        let center=(cell+0.5)*spacing;
        let jitter=hash21(cell.xy+cell.z*2.617);
        let phase=front-center.x-0.31*center.z+0.042*sin(15.0*center.y+8.0*center.z);
        let breakage=smoothstep(-0.045,0.337,phase);
        let drift=vec3f(-0.42,0.092+0.068*sin(31.0*center.x+t),0.074*sin(jitter*23.1+t))*breakage;
        let model=center-drift;
        let dist=memory(model);
        let energy=smoothstep(-0.083,0.091,phase);
        let vanish = smoothstep(0.34,0.474,-center.x);
        if dist<0.007 && jitter<(1.0-breakage*0.89)*(1.0-vanish) {
            let h=max(0.001,0.0082-breakage*(0.0036+0.0031*jitter)-0.0009*energy);
            let edge=boxRange(o-center,d,vec3f(-h),vec3f(h));
            if edge.x<edge.y && edge.y>0.0 {
                let p=o+d*edge.x-center;
                let nFace=step(max(abs(p.yzx),abs(p.zxy)),abs(p))*sign(p);
                let e=vec2f(0.004,-0.004);
                let n=normalize(e.xyy*memory(model+e.xyy)+e.yyx*memory(model+e.yyx)
                    +e.yxy*memory(model+e.yxy)+e.xxx*memory(model+e.xxx));
                let key=normalize(vec3f(-0.57,0.94,0.91));
                let direct=max(0.0,dot(key,n));
                let diffuse=0.28+0.62*direct+0.19*dot(nFace,key);
                let tint=mix(vec3f(0.52,0.61,0.84),teal,energy);
                let eye=length((model-vec3f(0.070*sign(model.x),0.058,0.135))*vec3f(0.31,0.94,0.67));
                col=tint*diffuse*(0.74+0.27*jitter)+violet*0.28*energy;
                col+=mix(teal,violet,breakage)*energy*(0.073+0.58*jitter);
                col+=teal*1.34*(1.0-smoothstep(0.014,0.024,eye));
                col+=vec3f(0.23,0.49,0.97)*pow(1.0-clamp(dot(n,-d),0.0,1.0),2.4)*0.43;
                col+=teal*0.34*exp(-71.0*abs(phase));
                break;
            }
            haze+=energy*mix(teal,violet,breakage)*0.027;
        }
        let axis=step(stop,min(stop.yzx,stop.zxy));
        depth=min(stop.x,min(stop.y,stop.z));
        stop+=axis*dt;
        cell+=axis*stride;
    }
    return col+haze;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(memoryRay(ro, normalize(rd+offset), time) + memoryRay(ro, normalize(rd-offset), time));
}
