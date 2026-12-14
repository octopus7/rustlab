fn oozeUnion(a: f32,b: f32,w: f32) -> f32 {
    let k=max(0.0,1.0-abs(a-b)/w);
    return min(a,b)-0.25*w*k*k;
}

fn reach(p: vec3f,rise: f32,clench: f32,t: f32) -> f32 {
    let r=length(p.xz);
    let rim=0.282+0.026*sin(7.0*atan2(p.z,p.x)+t*1.11);
    let pool=length(vec2f(max(r-rim,0.0),p.y-0.009))-0.019;
    let q=p-vec3f(0,rise,-0.029);
    let armRadius=0.071+0.075*exp(-p.y*13.0)+0.004*cos(5.4*t+31.0*p.y);
    let palm=length(vec3f(q.x*0.89,q.y,q.z*1.27))-0.123;
    let arm=fxRod(p,vec3f(0,0,-0.012),vec3f(0,rise,-0.029))-armRadius;
    var hand=oozeUnion(oozeUnion(pool,arm,0.074),palm,0.059);
    for(var j=0;j<4;j++){
        let f=f32(j)-1.5;
        let a=vec3f(0.063*f,0.061,-0.033);
        let b=a+vec3f(0.039*f,0.139-0.027*abs(f+0.32),-0.027+0.014*abs(f-0.13));
        let c=b+vec3f(-f*0.027*clench,0.083-0.054*clench+0.011*cos(t*2.9+f),0.043+0.065*clench);
        let end=c+vec3f(-f*0.034*clench,0.047-0.117*clench-0.014*f,0.059-0.007*clench);
        let outer=fxRod(q,a,b)-0.031;
        let mid=fxRod(q,b,c)-0.026;
        let u=clamp(dot(q-c,end-c)/dot(end-c,end-c),0.0,1.0);
        let nail=fxRod(q,c,end)-mix(0.024,0.007,u);
        let finger=oozeUnion(outer,oozeUnion(mid,nail,0.014),0.016);
        hand=oozeUnion(hand,finger,0.018);
    }
    let base=vec3f(-0.065,-0.009,0.047);
    let knuckle=vec3f(-0.151,0.063,0.11);
    let distal=vec3f(-0.146+0.049*clench,0.176,0.153);
    let thumb=oozeUnion(fxRod(q,base,knuckle)-0.042,fxRod(q,knuckle,distal)-0.029,0.031);
    return oozeUnion(hand,thumb,0.045);
}

fn bindWisp(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let rise=0.265+0.068*sin(t*2.5-3.2);
    let clench=0.5+0.5*sin(t*2.5-4.7);
    let turn=fxRotate(0.53*sin(t*1.7+0.52));
    let u=turn*ro.xz;
    let v=turn*rd.xz;
    let o=vec3f(u.x,ro.y,u.y);
    let d=vec3f(v.x,rd.y,v.y);
    let wisp=vec3f(0.0,rise+0.174+0.082*(1.0-clench),0.062);
    let light=vec3f(0.31,1.0,0.68);
    let teal=vec3f(0.019,0.514,0.46);
    var c=fxFloor(ro,rd,teal*0.26,0.376);
    let clip=boxRange(o,d,vec3f(-0.34,-0.028,-0.34),vec3f(0.34,0.68,0.34));
    var depth=clip.x;
    var cut=8.0;
    for(var i=0;i<99 && depth<clip.y;i++) {
        let p=o+d*depth;
        let h=reach(p,rise,clench,t);
        if h<0.00035 {
            cut=depth;
            let e=vec2f(0.00077,-0.00077);
            let n=normalize(e.xyy*reach(p+e.xyy,rise,clench,t)+e.yyx*reach(p+e.yyx,rise,clench,t)
                            +e.yxy*reach(p+e.yxy,rise,clench,t)+e.xxx*reach(p+e.xxx,rise,clench,t));
            let dir=wisp-p;
            let shine=max(0.0,dot(n,normalize(dir)));
            let edge=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.02);
            let k=fbm3(p*12.0-vec3f(0,1.46*t,0));
            let veins=fxGlow(k-0.53,0.009)*smoothstep(0.145,0.417,p.y);
            c=fxBrass(n,d,vec3f(0.067,0.11,0.205))*0.78;
            c+=teal*(0.94*edge+0.72*veins);
            c+=light*(0.04+shine)*0.0095/(0.009+dot(dir,dir));
            let wave=0.226+0.006*sin(t*4.3);
            c+=teal*(fxGlow(length(p.xz)-wave,0.003)+0.41*fxGlow(length(p.xz)-wave+0.034,0.002));
            break;
        }
        depth+=h*0.64;
    }
    let gap=fxRay(wisp-o,d);
    if dot(wisp-o,d)<cut {
        c+=light*(fxGlow(gap,0.048)+fxStar(wisp-o,d,0.009)*1.2);
        c+=vec3f(1.0,0.95,0.68)*fxGlow(gap-0.047,0.0026);
    }
    c+=teal*fxGlow(gap,0.108)*0.23;
    for(var i=0;i<64;i++){
        let f=f32(i);
        let phase=fract(f*0.618+0.59*t);
        let seed=hash21(vec2f(7.63*f,6.58));
        let radius=mix(0.16+0.157*seed,0.089,phase);
        let side=fxPolar(f*2.39+phase*1.31)*radius;
        let q=vec3f(side.x,mix(0.023,wisp.y,phase),side.y);
        let delta=q-o;
        if dot(delta,d)>cut {continue;}
        let size=0.004+0.009*seed;
        let scale=sin(3.14159*phase);
        c+=teal*fxGlow(fxRay(delta,d)-size,0.0016)*scale;
        if i%4==0 {c+=light*fxStar(delta,d,0.002)*scale;}
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.226;
    return 0.5*(bindWisp(ro,normalize(rd+delta),time)+bindWisp(ro,normalize(rd-delta),time));
}
