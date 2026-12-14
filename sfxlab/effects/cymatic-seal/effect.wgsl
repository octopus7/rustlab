// A Chladni plate supports two modes. The standing wave is evaluated in
// plate-local space, so the salt and the crest move with the stone.
fn field(q: vec2f, t: f32) -> f32 {
    let a=q*5.61;
    let m=cos(a*3.0);
    let n=cos(a*5.0);
    let r=cos(a*2.0);
    let crossMode=m.x*n.y-m.y*n.x;
    let lowMode=m.x*r.y-r.x*m.y;
    let w=0.5+0.5*cos(t*1.5-1.42);
    return mix(lowMode,crossMode,w)+0.23*sin(t*4.0)*cos(q.x*11.0)*cos(q.y*11.0);
}

fn stone(p: vec3f) -> vec2f {
    let q=vec3f(abs(p.x),p.y,abs(p.z));
    let top=fxBox(p,vec3f(0.268,0.009,0.268))-0.012;
    let stepEdge=fxBox(p,vec3f(0.278,0.003,0.278))-0.011;
    let lock=fxBox(q-vec3f(0.249,0.002,0.249),vec3f(0.031,0.023,0.031))-0.007;
    let pin=length(abs(p)-vec3f(0.247,0.029,0.247))-0.017;
    let rim=min(stepEdge,lock);
    if pin<min(top,rim) {return vec2f(pin,3);}
    return select(vec2f(top,1),vec2f(rim,2),rim<top);
}

fn chladni(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let turn=fxRotate(-0.96+time*0.21);
    let tilt=fxRotate(-0.68-0.12*sin(time*0.74));
    let origin=ro-fxCenter-vec3f(0,0.014*sin(time*3.1),0);
    let a=tilt*origin.yz;
    let b=tilt*rd.yz;
    let m=turn*vec2f(origin.x,a.y);
    let n=turn*vec2f(rd.x,b.y);
    let o=vec3f(m.x,a.x,m.y);
    let d=vec3f(n.x,b.x,n.y);
    let teal=vec3f(0.13,0.85,0.79);
    let gold=vec3f(0.96,0.58,0.17);
    var col=fxFloor(ro,rd,vec3f(0.034,0.089,0.11),0.32);
    var limit=10.0;
    let area=boxRange(o,d,vec3f(-0.30,-0.048,-0.30),vec3f(0.30,0.058,0.30));
    var t=area.x;
    for(var i=0;i<48 && t<area.y;i++){
        let p=o+d*t;
        let hit=stone(p);
        if hit.x<0.00035 {
            limit=t;
            let e=vec2f(0.00046,-0.00046);
            let normal=normalize(e.xyy*stone(p+e.xyy).x+e.yyx*stone(p+e.yyx).x
                               +e.yxy*stone(p+e.yxy).x+e.xxx*stone(p+e.xxx).x);
            let spec=fxBrass(normal,d,vec3f(0.036,0.079,0.123));
            col=spec*0.58+vec3f(0.061,0.052,0.10)*noise3(p*182.0);
            if hit.y>1.5 {col=fxBrass(normal,d,gold);}
            if hit.y>2.5 {col=fxBrass(normal,d,teal)+teal*0.17;}
            if hit.y<1.5 && abs(normal.y)>0.51 {
                let q=p.xz;
                let edge=max(abs(q.x),abs(q.y));
                let trace=abs(field(q,time));
                let crest=pow(max(0.0,1.0-abs(trace-0.42)*9.0),2.0);
                let salt=pow(noise3(p*490.0+vec3f(0,1.6*time,0)),2.5);
                let mask=1.0-smoothstep(0.239,0.258,edge);
                let line=exp(-trace*14.0);
                let light=mix(teal,gold,0.5+0.5*cos(length(q)*27.0-time*3.0));
                col+=mask*light*(0.83*line+0.13*crest+3.2*salt*exp(-trace*6.0));
                col+=gold*0.76*fxGlow(abs(edge-0.259)-0.003,0.0015);
            }
            break;
        }
        t+=hit.x*0.92;
    }
    // Coherent wisps lift from nodal lines. A jitter within each slab keeps
    // the sheet continuous at shallow viewing angles.
    for(var face=0; face<2; face++){
        let signY=select(-1.0,1.0,face==0);
        let axis=vec3f(1,signY,1);
        let volume=boxRange(o*axis,d*axis,vec3f(-0.257,0.022,-0.257),vec3f(0.257,0.162,0.257));
        let end=min(limit,volume.y);
        if end>volume.x {
            let ds=(end-volume.x)/48.0;
            let jitter=hash21(floor(rd.xy*frame.size*5.0));
            for(var j=0;j<48;j++) {
                let p=o+d*(volume.x+ds*(f32(j)+jitter));
                let q=p.xz;
                let h=(abs(p.y)-0.022)/0.14;
                let wind=sin(31.0*length(q)-3.76*time);
                let mask=1.0-smoothstep(0.232,0.254,max(abs(q.x),abs(q.y)));
                let wave=abs(field(q*(1.0+h*0.11),time-h*0.19));
                let density=exp(-wave*15.0)*(1.0-h)*(1.0+wind)*mask;
                col+=teal*density*ds*7.2;
            }
        }
        for(var i=0;i<72;i++){
            let k=f32(i);
            let q=vec2f(hash21(vec2f(k,1.2)),hash21(vec2f(1.5,k)))*0.48-0.24;
            let lift=exp(-abs(field(q,time))*3.1);
            let age=fract(k*0.618+time*0.97);
            let h=0.026+0.51*lift*age*(1.0-age);
            let v=vec3f(q.x,signY*h,q.y)-o;
            if dot(v,d)<limit {col+=mix(gold,teal,lift)*fxGlow(fxRay(v,d),0.0024)*lift;}
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(chladni(ro,normalize(rd+0.23*(du+dv)),time)
             + chladni(ro,normalize(rd-0.23*(du+dv)),time));
}
