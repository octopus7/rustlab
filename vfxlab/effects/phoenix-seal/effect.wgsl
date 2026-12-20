// The bird is carved once in local seal space. Both faces of the wax bear
// the impression and accept the same traveling gold inlay.
fn crest(q:vec2f)->f32{
    let v=vec2f(abs(q.x),q.y);
    var d=length((v-vec2f(0,0.012))*vec2f(1.42,0.52))-0.028;
    let head=length(v-vec2f(0,0.085))-0.024;
    let crown=length((v-vec2f(0,0.142))*vec2f(1.0,0.62))-0.012;
    d=min(d,min(head,crown));
    let plume=fxRod(vec3f(v,0),vec3f(0.015,0.111,0),vec3f(0.036,0.137,0))-0.0044;
    d=min(d,plume);
    let trunk=fxRod(vec3f(v,0),vec3f(0.003,-0.013,0),vec3f(0.0,-0.145,0))-0.008;
    d=min(d,trunk);
    for(var j=0;j<4;j++){
        let f=f32(j);
        let start=vec2f(0.008+0.018*f,0.005-0.014*f);
        let tip=vec2f(0.115+0.011*f,0.113-0.036*f);
        let u=clamp((v.x-start.x)/(tip.x-start.x),0.0,1.0);
        let bent=v+vec2f(0,0.028*sin(u*3.14));
        let wing=fxRod(vec3f(bent,0),vec3f(start,0),vec3f(tip,0))-0.013*(1.0-0.86*u);
        d=min(d,wing);
    }
    let tail=abs(v.x-0.022-0.029*smoothstep(0.051,0.13,-v.y));
    d=min(d,max(tail-0.007,abs(v.y+0.083)-0.047));
    return d;
}

fn wax(p:vec3f,t:f32)->vec3f{
    let r=length(p.xy);
    let a=atan2(p.y,p.x);
    let slope=0.018*sin(7.0*a+t)+0.008*cos(13.0*a-0.61*t)+0.007*sin(19.0*a+2.1*t);
    let flat=max(r-0.215,abs(p.z)-0.038);
    let rim=length(vec2f(r-0.213-slope,p.z*1.18))-0.046;
    let disk=min(flat,rim);
    let lip=length(vec2f(r-0.178,abs(p.z)-0.041))-0.009;
    let border=length(vec2f(r-0.202,abs(p.z)-0.044))-0.005;
    var cut=vec3f(min(disk,lip),0.0,0.0);
    if border<cut.x {cut=vec3f(border,1.0,0.0);}
    if abs(p.z)<0.094 && r<0.192 {
        let bird=crest(p.xy);
        let relief=max(bird*0.77,abs(p.z)-0.047);
        if relief<cut.x {cut=vec3f(relief,2.0,bird);}
    }
    return cut;
}

fn trace(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let center=fxCenter+vec3f(0,0.029+0.039*sin(2.1*time),0);
    let spin=fxRotate(0.69*sin(1.65*time));
    let tilt=fxRotate(0.13*cos(time));
    let o1=spin*(ro-center).xz;
    let d1=spin*rd.xz;
    let o=vec3f(tilt*vec2f(o1.x,ro.y-center.y),o1.y);
    let d=vec3f(tilt*vec2f(d1.x,rd.y),d1.y);
    let red=vec3f(1.0,0.055,0.021);
    let gold=vec3f(1.0,0.626,0.095);
    let phase=fract(time*0.37+0.074);
    let front=phase*0.67-0.306;
    let bounds=boxRange(o,d,vec3f(-0.32,-0.32,-0.101),vec3f(0.32,0.32,0.101));
    var col=fxFloor(ro,rd,red*0.22,0.28);
    var t=bounds.x;
    var limit=8.0;
    for(var i=0;i<128 && t<bounds.y;i++){
        let p=o+t*d;
        let h=wax(p,time);
        if h.x<0.00047 {
            limit=t;
            let e=vec2f(0.00052,-0.00052);
            let n=normalize(e.xyy*wax(p+e.xyy,time).x+e.yyx*wax(p+e.yyx,time).x
                           +e.yxy*wax(p+e.yxy,time).x+e.xxx*wax(p+e.xxx,time).x);
            let view=pow(1.0-clamp(-dot(d,n),0.0,1.0),2.0);
            let wave=fxGlow(front-p.y,0.009);
            let texture=noise3(p*126.0);
            let liq=fbm3(p*18.0+vec3f(0,time*0.28,0));
            let shine=fxBrass(n,d,vec3f(0.67,0.022,0.017));
            let waxColor=shine*0.63+red*(0.19+0.21*liq+0.056*texture+view*0.61);
            let mask=(1.0-smoothstep(front-0.004,front+0.005,p.y))*(1.0-smoothstep(0.87,1.0,phase));
            let gilt=fxBrass(n,d,gold)+gold*(0.64+0.41*liq);
            col=waxColor;
            if h.y>0.5 {col=mix(waxColor*0.61+gold*0.26,gilt,mask);}
            col+=gold*wave*select(0.19,1.1,h.y>0.5);
            let signet=fxFold(p.xy,27.0);
            let pearl=length(vec2f(signet.x-0.163,signet.y*0.68));
            let stud=1.0-smoothstep(0.0035,0.0051,pearl);
            col=mix(col,gold*(0.7+0.65*mask)+vec3f(0.48)*exp(-pearl*510.0),stud);
            let eye=length(vec2f(abs(p.x)-0.009,p.y-0.086));
            col=mix(col,vec3f(0.82,0.095,0.041),1.0-smoothstep(0.0025,0.0048,eye));
            let curve=length(p.xy)-0.181;
            col+=vec3f(0.89,0.052,0.09)*fxGlow(curve,0.003);
            break;
        }
        t+=h.x*0.62;
    }
    for(var j=0;j<116;j++){
        let f=f32(j);
        let age=fract(f*0.3877+time*0.52);
        let dir=fxPolar(f*2.399+age*1.12);
        let seed=hash21(vec2f(f,7.03));
        let r=0.233+age*(0.046+0.093*seed);
        let pos=vec3f(dir*r,0.081*sin(f*3.65+age*2.6));
        let delta=pos-o;
        let w=0.0013+0.0028*seed;
        if dot(delta,d)<limit {
            let dist=fxRay(delta,d);
            let flake=fxGlow(dist,w);
            col+=mix(red,gold,1.0-age)*flake*sin(age*3.14);
            if seed>0.89 {col+=gold*fxStar(delta,d,w)*sin(3.14*age);}
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (trace(ro, normalize(rd + offset), time)
                + trace(ro, normalize(rd - offset), time));
}
