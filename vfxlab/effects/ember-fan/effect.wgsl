// A folded surface supported by 23 radial ribs. The height of the paper
// increases as the pleats close. The curved fire front follows the tips.
fn coordinates(p: vec3f, open: f32) -> vec4f {
    let a=atan2(p.x,p.y);
    let r=length(p.xy);
    let k=round(11.0*a/open);
    let side=a-k*open/11.0;
    let signZ=1.0-2.0*(k-2.0*floor(0.5*k));
    let ridge=signZ*(1.0-22.0*abs(side)/open);
    let corrugation=r*ridge*(0.064-0.032*open);
    return vec4f(r,r*side,p.z-corrugation,k);
}

fn fan(p: vec3f, open: f32) -> vec2f {
    let co=coordinates(p,open);
    let r=co.x;
    let boundary=(abs(atan2(p.x,p.y))-open)*r;
    let paper=max(max(abs(r-0.274)-0.119,abs(co.z)*0.55-0.0011),boundary);
    let rod=length(vec2f(co.y,co.z))-select(0.0042,0.009,abs(co.w)>10.5);
    let rib=max(max(rod*0.58,abs(r-0.201)-0.207),boundary-0.008);
    let hub=max(abs(p.z)-0.021,r-0.035)-0.004;
    let studs=length(vec2f(r-0.024,abs(p.z)-0.022))-0.005;
    var hit=vec2f(paper,1);
    if rib<hit.x {hit=vec2f(rib,2);}
    let cap=min(hub,studs);
    if cap<hit.x {hit=vec2f(cap,3);}
    return hit;
}

fn trace(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let open=0.68+0.578*(0.5+0.5*cos(2.25*time+1.55));
    let turn=fxRotate(0.45*sin(2.31*time)+0.23);
    let tilt=fxRotate(0.10*sin(time*1.3));
    let origin=ro-vec3f(0,0.102+0.017*sin(2.43*time),0);
    let rp=turn*origin.xz;
    let ray=turn*rd.xz;
    let o=1.083*vec3f(tilt*vec2f(rp.x,origin.y),rp.y);
    let d=vec3f(tilt*vec2f(ray.x,rd.y),ray.y);
    let box=boxRange(o,d,vec3f(-0.42,-0.049,-0.063),vec3f(0.42,0.42,0.063));
    let gold=vec3f(1.0,0.62,0.17);
    let ember=vec3f(1,0.12,0.018);
    var col=fxFloor(ro,rd,vec3f(0.20,0.045,0.02),0.31);
    var t=box.x;
    var limit=20.0;
    for(var i=0;i<88 && t<box.y;i++){
        let p=o+t*d;
        let h=fan(p,open);
        if h.x<0.00045 {
            let e=vec2f(0.00052,-0.00052);
            let n=normalize(e.xyy*fan(p+e.xyy,open).x+e.yyx*fan(p+e.yyx,open).x
                +e.yxy*fan(p+e.yxy,open).x+e.xxx*fan(p+e.xxx,open).x);
            limit=t;
            let co=coordinates(p,open);
            let r=co.x;
            let a=atan2(p.x,p.y);
            let lambert=0.52+0.58*max(0.0,dot(n,normalize(vec3f(0.54,0.73,0.37))))+0.28*abs(n.z);
            if h.y<1.5 {
                let u=vec2f(a*0.31/open,r);
                let sweep=r+0.026*cos(a*6.28318/open+0.25);
                let burgundy=vec3f(0.72,0.029,0.041);
                let indigo=vec3f(0.061,0.053,0.134);
                col=mix(indigo,burgundy,smoothstep(0.266,0.27,sweep))*lambert;
                let curve=min(abs(sweep-0.267),abs(sweep-0.250));
                let trim=min(abs(r-0.174),abs(r-0.379));
                let symbol=length(u-vec2f(-0.079,0.314));
                let disk=1.0-smoothstep(0.043,0.044,symbol);
                let foil=1.0-smoothstep(0.001,0.003,min(trim,curve));
                let scales=vec2f(fract(u.x*33.0)-0.5,fract(u.y*54.0)-0.5);
                let print=pow(0.5+0.5*cos(length(scales)*12.567),4.0);
                col=mix(col,gold*lambert,max(disk,foil));
                col+=vec3f(0.22,0.14,0.039)*print*max(0.0,0.8-foil);
                col*=0.95+0.12*noise3(p*261.0);
                col+=ember*0.67*smoothstep(0.322,0.39,r);
            } else {
                let gilt=h.y>2.5 || abs(co.w)>10.5 || abs(r-0.138)<0.006 || r>0.372;
                col=fxBrass(n,d,select(vec3f(0.42,0.12,0.047),gold,gilt));
                col+=vec3f(0.073,0.028,0.011)*(0.45+lambert);
                if h.y>2.5 && r<0.016 {col=vec3f(0.021,0.74,0.68)*lambert;}
            }
            break;
        }
        t+=h.x*0.80;
    }
    // Volumetric crown of fire attached to the moving outer fold.
    let span=boxRange(o,d,vec3f(-0.52,0.016,-0.116),vec3f(0.52,0.69,0.116));
    let ds=(min(limit,span.y)-span.x)/64.0;
    if ds>0.0 {
        var light=vec3f(0);
        var trans=1.0;
        let jitter=hash21(floor(rd.xy*frame.size*3.3));
        for(var i=0;i<64;i++){
            let p=o+d*(span.x+(f32(i)+0.2+0.6*jitter)*ds);
            let r=length(p.xy);
            let a=atan2(p.x,p.y);
            if r<0.368 || abs(a)>open+0.19 {continue;}
            let u=vec3f(a*0.344,r-time*0.58,p.z)*23.0;
            let height=(r-0.38)/0.225;
            let curl=fbm3(u*1.06+vec3f(0.3*time,0,0))-0.5;
            let front=abs(p.z+curl*0.067)*24.0;
            let fade=(1.0-smoothstep(open-0.28,open+0.14,abs(a)))
                *(1.0-smoothstep(0.36,0.491,abs(p.x)))
                *(1.0-smoothstep(0.48,0.657,r));
            let edge=0.57-height+1.44*curl-front;
            let temp=smoothstep(-0.008,0.31,edge);
            let fire=smoothstep(-0.14,0.075,edge)*fade*smoothstep(0.368,0.40,r);
            let opacity=1.0-exp(-65.0*ds*fire);
            light+=trans*opacity*mix(vec3f(1.65,0.17,0.014),vec3f(1.38,1.27,0.53),temp);
            trans*=1.0-opacity;
        }
        col=trans*col+light;
    }
    for(var i=0;i<35;i++){
        let k=f32(i);
        let seed=hash21(vec2f(k,3));
        let age=fract(time*0.81+k*0.618);
        let a=(2.0*seed-1.0)*open;
        let offset=vec3f(fxPolar(1.570796-a)*0.392+vec2f(0.046*age,0.231*age),0.040*sin(6.0*age+k))-o;
        if dot(offset,d)<limit {
            col+=gold*sin(3.14159*age)*fxStar(offset,d,0.0015+0.0013*seed);
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (trace(ro, normalize(rd + offset), time)
                + trace(ro, normalize(rd - offset), time));
}
