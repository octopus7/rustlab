// Two beeswax cords hold ten bamboo pipes. Each new breath carries a moth.
fn pipes(q: vec3f) -> vec3f {
    let idx=clamp(round(q.x/0.052+4.5),0.0,9.0);
    let x=q.x-(idx-4.5)*0.052;
    let height=0.142+0.028*idx;
    let p=vec3f(x,q.y,q.z+q.x*q.x*0.75);
    let r=length(p.xz);
    let edge=max(p.y,-height-p.y);
    let shell=max(abs(r-0.022)-0.0035,edge);
    let foot=max(abs(p.y+height)-0.007,r-0.026);
    let rim=length(vec2f(r-0.023,p.y+0.004))-0.0045;
    let ring=length(vec2f(r-0.025,abs(p.y+0.069)-0.044))-0.004;
    let band=fxBox(vec3f(q.x,p.y+0.066,p.z),vec3f(0.257,0.028,0.027))-0.003;
    let twine=0.77*length(vec2f(abs(x)-0.022-0.11*(p.y+0.066),abs(p.z)-0.032))-0.0038;
    let cord=max(abs(p.y+0.065)-0.036,twine);
    let bead=length(vec3f(x,p.y+0.066,abs(p.z)-0.032))-0.012;
    var h=vec3f(min(shell,foot),1,idx);
    if min(rim,ring)<h.x {h=vec3f(min(rim,ring),2,idx);}
    if band<h.x {h=vec3f(band,3,idx);}
    if cord<h.x {h=vec3f(cord,4,idx);}
    if bead<h.x {h=vec3f(bead,5,idx);}
    return h;
}

fn panBreath(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let az=fxRotate(0.53*sin(1.2*time));
    let roll=fxRotate(-0.165+0.11*cos(1.82*time));
    let q=ro-vec3f(0,0.427+0.016*sin(2.67*time),0);
    let a=vec3f(az*q.xz,q.y).xzy;
    let b=vec3f(az*rd.xz,rd.y).xzy;
    let o=vec3f(roll*a.xy,a.z);
    let d=vec3f(roll*b.xy,b.z);
    let lime=vec3f(0.597,1.0,0.063);
    let jade=vec3f(0.043,0.74,0.29);
    let gold=vec3f(1.0,0.597,0.13);
    let tempo=3.97*time;
    var rgb=fxFloor(ro,rd,lime*0.094,0.319);
    let span=boxRange(o,d,vec3f(-0.266,-0.419,-0.107),vec3f(0.266,0.012,0.051));
    var t=span.x;
    var depth=10.0;
    for(var i=0;i<92 && t<span.y;i++){
        let p=o+d*t;
        let h=pipes(p);
        if h.x<0.00037 {
            let e=vec2f(0.00043,-0.00043);
            let n=normalize(e.xxx*pipes(p+e.xxx).x+e.xyy*pipes(p+e.xyy).x+e.yxy*pipes(p+e.yxy).x+e.yyx*pipes(p+e.yyx).x);
            let lit=0.66+0.34*dot(n,normalize(vec3f(-0.53,0.92,0.43)));
            let grain=0.74+0.42*noise3(p*vec3f(228,18,228));
            rgb=vec3f(0.866,0.493,0.129)*(0.93+0.07*cos(h.z*1.9))*lit*grain;
            if h.y==2.0 {rgb=fxBrass(n,d,gold);}
            if h.y==3.0 {rgb=vec3f(0.249,0.058,0.022)*lit;}
            if h.y==4.0 {rgb=vec3f(0.95,0.744,0.52)*lit;}
            if h.y==5.0 {rgb=fxBrass(n,d,jade)+jade*0.17;}
            rgb+=lime*exp(-17.0*fract((tempo-h.z*3.0)/10.0))*smoothstep(-0.063,0.0,p.y);
            depth=t;
            break;
        }
        t+=min(0.012,0.86*h.x);
    }
    for(var i=0;i<10;i++){
        let k=f32(i);
        let x=(k-4.5)*0.052;
        let source=vec3f(x,0.003,-0.75*x*x);
        let phase=fract((tempo-3.0*k)/10.0);
        let tint=mix(lime,jade,0.54+0.46*cos(k*4.9));
        var last=source;
        var closest=10.0;
        for(var j=1;j<=24;j++){
            let u=f32(j)*phase/24.0;
            let curl=fxPolar(11.3*u+0.81*k+time);
            let p=source+vec3f(0.069*curl.x+0.338*x,0.248+0.052*cos(k),0.163*curl.y)*u;
            let h=fxTrail(o,d,last,p);
            if h.z<depth {closest=min(closest,h.x);}
            last=p;
        }
        rgb+=tint*(1.0-phase)*0.66*fxGlow(closest,0.0032);
        let heading=fxRotate(-time*1.72+k);
        let dir=heading*vec2f(1,0);
        let size=0.033+0.026*sin(phase*3.14159);
        let flap=0.81+0.43*sin(time*17.2+k);
        for(var side=0;side<2;side++){
            let s=select(-1.0,1.0,side==1);
            let bank=fxRotate(0.45*cos(k+2.7*time));
            let width=s*cos(flap);
            let tangent=vec3f(dir.x*width,bank*vec2f(sin(flap),dir.y*width));
            let body=vec3f(-dir.y,bank*vec2f(0,dir.x));
            let normal=cross(tangent,body);
            let z=fxPlane(o,d,normal,dot(last,normal));
            if z<0.0 || z>depth {continue;}
            let v=o+d*z-last;
            let uv=vec2f(dot(v,tangent),dot(v,body))/size;
            let petal=length((uv-vec2f(0.475,0.16))*vec2f(1,1.34));
            let small=length((uv-vec2f(0.33,-0.263))*vec2f(1.06,1.46));
            let field=min(petal-0.49,small-0.335);
            if field<0.0 {
                let vein=0.68+0.32*cos(13.0*atan2(uv.y,uv.x));
                rgb+=mix(tint*vein,gold,smoothstep(-0.09,0.0,field))*sqrt(1.0-phase);
            }
        }
        if dot(last-o,d)<depth {rgb+=gold*(1.0-phase)*fxStar(last-o,d,0.0048);}
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(panBreath(ro,normalize(rd+0.23*(du+dv)),time)
             + panBreath(ro,normalize(rd-0.23*(du+dv)),time));
}
