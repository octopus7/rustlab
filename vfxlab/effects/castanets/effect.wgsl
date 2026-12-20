// Two hollow rosewood shells clap in an alternating rhythm.
// Local Z runs from the braided hinge toward the striking lips.
fn clap(p: vec3f, open: f32) -> vec2f {
    let yz=fxRotate(open)*vec2f(abs(p.y),p.z+0.113);
    let q=vec3f(p.x,yz.x,yz.y-0.113);
    let r=length(q.xz*vec2f(1.0,0.84));
    let dome=0.52*(length(vec2f(r,q.y*1.74))-0.119);
    let wood=max(abs(dome)-0.006,-q.y);
    let lip=length(vec2f(r-0.115,q.y-0.007))-0.0067;
    let fringe=length(vec2f(r-0.108,q.y-0.032))-0.0043;
    let lug=fxBox(q-vec3f(0,0.013,-0.129),vec3f(0.048,0.008,0.025))-0.013;
    var h=vec2f(min(wood,lug),1);
    if min(lip,fringe)<h.x {h=vec2f(min(lip,fringe),2);}
    let cord=length(vec2f(length(vec2f(p.y,p.z+0.133))-0.051,abs(p.x)-0.025))-0.007;
    let bow=length(vec2f(length((vec2f(abs(p.x),p.y)-vec2f(0.061,0.01))*vec2f(0.81,1.0))-0.045,p.z+0.177))-0.007;
    let bead=length(p-vec3f(0,0.011,-0.177))-0.024;
    if min(cord,bow)<h.x {h=vec2f(min(cord,bow),3);}
    if bead<h.x {h=vec2f(bead,2);}
    return h;
}

fn stride(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let ruby=vec3f(0.93,0.042,0.089);
    let gold=vec3f(1.0,0.631,0.17);
    let beat=1.58*time;
    var rgb=fxFloor(ro,rd,ruby*0.18,0.34);
    var depth=10.0;
    for(var i=0;i<2;i++){
        let side=select(1.0,-1.0,i==0);
        let age=fract(beat+0.5*f32(i));
        let open=0.461*pow(max(0.0,sin(age*3.14159)),0.71);
        let pos=vec3f(side*(0.171+0.011*cos(2.1*time)),0.307+0.059*sin(3.1*time+side),0.071*side*sin(1.7*time));
        let turn=fxRotate(side*(-0.93+0.26*cos(time*2.9)));
        let tilt=fxRotate(0.24+side*0.25*sin(time*3.6));
        let roll=fxRotate(side*(0.41+0.16*sin(4.7*time)));
        let local=ro-pos;
        let a=vec3f(turn*local.xz,local.y).xzy;
        let b=vec3f(turn*rd.xz,rd.y).xzy;
        let c=vec3f(a.x,tilt*a.yz);
        let e=vec3f(b.x,tilt*b.yz);
        let o=vec3f(roll*c.xy,c.z);
        let d=vec3f(roll*e.xy,e.z);
        let box=boxRange(o,d,vec3f(-0.145,-0.171,-0.212),vec3f(0.145,0.171,0.173));
        var z=box.x;
        for(var j=0;j<114 && z<min(depth,box.y);j++){
            let p=o+z*d;
            let h=clap(p,open);
            if h.x<0.00036 {
                let e1=vec2f(0.00043,-0.00043);
                let n=normalize(e1.xxx*clap(p+e1.xxx,open).x+e1.xyy*clap(p+e1.xyy,open).x+
                    e1.yxy*clap(p+e1.yxy,open).x+e1.yyx*clap(p+e1.yyx,open).x);
                let lit=0.64+0.36*dot(n,normalize(vec3f(0.44,0.81,0.47)));
                let grain=0.72+0.47*noise3(p*vec3f(209,163,36));
                rgb=vec3f(0.318,0.033,0.019)*grain*lit+0.21*fxBrass(n,d,ruby);
                if h.y==1.0 {
                    let yz=fxRotate(open)*vec2f(abs(p.y),p.z+0.113);
                    let q=vec2f(p.x,0.84*(yz.y-0.113));
                    let r=length(q);
                    let f=fxFold(q,7.0);
                    let flower=abs(length((f.xy-vec2f(0.052,0))*vec2f(0.56,1.0))-0.015);
                    let paint=min(flower,min(abs(r-0.027),abs(r-0.093)));
                    rgb=mix(rgb,gold*(0.33+lit),1.0-smoothstep(0.0014,0.0035,paint));
                }
                if h.y==2.0 {rgb=fxBrass(n,d,gold);}
                if h.y==3.0 {rgb=ruby*lit;}
                depth=z;
                break;
            }
            z+=h.x*0.904;
        }
        let mouth=vec3f(0,0,0.151);
        if dot(mouth-o,d)<depth+0.02 {rgb+=gold*1.5*exp(-8.0*age)*fxStar(mouth-o,d,0.019);}
        for(var j=0;j<37;j++){
            let k=f32(j);
            let dir=fxPolar(2.4*k);
            let span=0.103+0.104*hash21(vec2f(k,8.6));
            let point=mouth+vec3f(dir,0.47*sin(4.7*k))*age*span;
            let tint=mix(gold,ruby,0.53+0.46*cos(k*3.43));
            let h=fxTrail(o,d,mix(mouth,point,0.87),point);
            if h.z<depth {rgb+=tint*(1.0-age)*fxGlow(h.x,0.0045);}
        }
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(stride(ro,normalize(rd+0.23*(du+dv)),time)
             + stride(ro,normalize(rd-0.23*(du+dv)),time));
}
