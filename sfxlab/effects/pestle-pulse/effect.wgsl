fn pestleTip(t: f32) -> vec3f {
    let turn=t*1.63-0.96;
    let q=fxPolar(turn)*0.085;
    return vec3f(q.x,0.158+0.10*pow(0.5+0.5*sin(5.7*t),2.0),q.y);
}

fn pestleAxis(t: f32) -> vec3f {
    let direction=fxPolar(t*1.63-0.68);
    return normalize(vec3f(0.54*direction.x,0.94,0.54*direction.y));
}

fn mortar(p: vec3f,t: f32) -> vec2f {
    let radius=length(p.xz);
    let outer=length(vec2f(radius,p.y-0.288))-0.246;
    let inner=length(vec2f(radius,p.y-0.282))-0.193;
    let bowl=max(max(outer,-inner),p.y-0.257);
    let pedestal=max(radius-0.148,abs(p.y-0.034)-0.027)-0.006;
    let ring=length(vec2f(radius-0.148,p.y-0.036))-0.009;
    let edging=length(vec2f(radius-0.216,p.y-0.256))-0.019;
    let line=length(vec2f(radius-0.237,p.y-0.217))-0.005;
    let rim=min(ring,line);
    let q=p-pestleTip(t);
    let axis=pestleAxis(t);
    let h=dot(q,axis);
    let d=length(q-axis*h);
    let rod=length(vec2f(d,h-clamp(h,0.0,0.43)))-(0.039+0.019*exp(-16.0*abs(h)));
    let bulb=length(vec2f(d,h-0.421))-0.049;
    let inset=length(vec2f(d-0.041,abs(h-0.335)-0.045))-0.006;
    let mound=0.139+0.018*cos(14.0*radius)+0.012*(noise3(p*47.0)-0.5);
    let powder=max(inner+0.001,p.y-mound)*0.62;
    var result=vec2f(min(min(bowl,pedestal),edging),1);
    if min(rod,bulb)<result.x {result=vec2f(min(rod,bulb),2);}
    if min(rim,inset)<result.x {result=vec2f(min(rim,inset),3);}
    if powder<result.x {result=vec2f(powder,4);}
    return result;
}

fn grind(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let petal=vec3f(0.87,0.19,0.94);
    let gold=vec3f(1.0,0.64,0.22);
    var col=fxFloor(ro,rd,petal*0.14,0.31);
    let bounds=boxRange(ro,rd,vec3f(-0.403,0,-0.403),vec3f(0.403,0.749,0.403));
    var depth=bounds.x;
    var limit=8.0;
    for(var i=0;i<91 && depth<bounds.y;i++){
        let p=ro+rd*depth;
        let h=mortar(p,time);
        if h.x<0.00046 {
            let e=vec2f(0.0005,-0.0005);
            let n=normalize(e.xyy*mortar(p+e.xyy,time).x+e.yyx*mortar(p+e.yyx,time).x
                     +e.yxy*mortar(p+e.yxy,time).x+e.xxx*mortar(p+e.xxx,time).x);
            let key=max(dot(n,normalize(vec3f(-0.45,0.88,0.56))),0.0);
            let marble=fbm3(p*17.0);
            let fissure=exp(-91.0*abs(marble-0.53));
            let grain=noise3(p*164.0);
            let stone=vec3f(0.34,0.22,0.47)*(0.46+marble+0.22*fissure+0.19*grain);
            let wood=vec3f(0.79,0.47,0.19)*(0.69+0.16*sin(marble*29.0+0.62*grain))+vec3f(0.12);
            col=select(stone,wood,h.y>1.5)*(0.41+0.72*key);
            col+=fxBrass(n,rd,stone)*0.21;
            if h.y>2.5 {col=fxBrass(n,rd,gold);}
            if h.y>3.5 {col=petal*(0.61+0.72*grain);}
            if h.y<1.5 && length(p.xz)>0.161 && dot(n.xz,p.xz)>0.0 {
                let flower=fxFold(p.xz,13.0);
                let leaf=fxFold(vec2f(flower.y,p.y-0.151),5.0);
                let stamp=abs(abs(leaf.x-0.022)*0.57+abs(leaf.y)-0.010);
                col+=gold*fxGlow(stamp,0.0016)*0.72;
                col+=petal*fxGlow(length(leaf.xy),0.007);
            }
            let spill=max(0.0,dot(n,normalize(vec3f(0,0.25,0)-p)));
            col+=petal*exp(-43.0*abs(p.y-0.229))*spill;
            limit=depth;
            break;
        }
        depth+=h.x*0.83;
    }
    let phase=fract(time*5.7/fxTau+0.29);
    let start=pestleTip(time-phase*fxTau/5.7);
    for(var j=0;j<91;j++) {
        let f=f32(j);
        let seed=hash21(vec2f(2.7,39.0*f+11.2));
        let delay=0.22*hash21(vec2f(113.0+f,36.9));
        let age=max(0.0,phase-delay);
        let turn=f*2.39+age*1.79;
        let q=fxPolar(turn)*age*(0.19+0.42*seed);
        let vertical=age*(1.11+0.95*seed-age*2.18);
        let p=start+vec3f(q.x,vertical,q.y);
        let delta=p-ro;
        if dot(delta,rd)>limit || vertical<0.0 {continue;}
        let material=mix(petal,gold,seed*seed);
        let fade=smoothstep(0.0,0.09,age)*(1.0-smoothstep(0.45,0.93,phase));
        let d=fxRay(delta,rd);
        col+=material*fade*(fxGlow(d,0.0022+0.0026*seed)+0.046*exp(-d*d*606.0));
    }
    let wave=fxPlane(ro,rd,vec3f(0,1,0),0.25+phase*0.26);
    if wave>0 && wave<limit {
        let p=ro+rd*wave;
        let r=length(p.xz-start.xz*0.44);
        col+=petal*fxGlow(r-0.314*sqrt(phase),0.004)*sin(phase*3.14159)*0.63;
    }
    return col;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let shift=0.21*(dpdx(rd)+dpdy(rd));
    return 0.5*(grind(ro,normalize(rd-shift),time+0.21)+grind(ro,normalize(rd+shift),time+0.21));
}
