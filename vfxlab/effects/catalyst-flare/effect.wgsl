fn jet(f: f32,u: f32,r: f32,t: f32) -> vec3f {
    let rim=fxPolar(f*fxTau/13.0+t*1.21-u*1.77);
    let slope=0.39*sin(f*2.39+t*0.75);
    let h=(0.153*sin(4.0*u+f)+slope)*r*u;
    let side=rim*r*(0.102+0.93*u);
    return vec3f(side.x,h,side.y);
}

fn bloom(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let phase=fract(t*0.68+0.921);
    let opening=1.0-pow(1.0-phase,3.4);
    let burst=(1.0-smoothstep(0.24,0.95,phase))*smoothstep(0.0,0.058,phase);
    let r=0.082+0.351*opening;
    let red=vec3f(1.0,0.063,0.116);
    let hot=vec3f(1.0,0.457,0.052);
    let pearl=vec3f(1.0,0.89,0.61);
    let flash=0.51+0.49*burst;
    let tilt=fxRotate(0.79+0.22*sin(2.6*t));
    let turn=fxRotate(-0.57);
    let oc=vec3f(tilt*(ro.xy-fxCenter.xy),ro.z);
    let dc=vec3f(tilt*rd.xy,rd.z);
    let o=vec3f(oc.x,turn*oc.yz);
    let d=vec3f(dc.x,turn*dc.yz);
    var c=fxFloor(ro,rd,hot*(0.053+0.13*burst),0.59);
    let dist=fxRay(-o,d);
    c+=red*fxGlow(dist,0.092*flash)*0.48;
    let range=fxBall(o,d,r*1.06);
    if range.y>range.x {
        let ds=(range.y-range.x)/34.0;
        for(var i=0;i<34;i++){
            let p=o+d*(range.x+(f32(i)+0.5)*ds);
            let w=length(p.xz);
            let side=fxRotate(6.0*w-1.37*t)*p.xz;
            let q=vec3f(side.x,p.y,side.y);
            let k=fbm3(q*16.0+vec3f(1.1*t,0,-0.84*t));
            let sheet=abs(p.y-(k-0.5)*0.14*opening);
            let edge=r-w;
            let taper=smoothstep(0.0,0.091,edge);
            let gas=max(0.0,k-0.294)*exp(-19.0*sheet)*taper;
            let shock=exp(-81.0*abs(edge-0.026+0.14*(k-0.5)));
            c+=ds*burst*(red*(8.9*gas+5.1*shock*exp(-24.0*sheet))+hot*gas*shock*38.0);
        }
    }
    for(var j=0;j<13;j++) {
        let f=f32(j);
        let seed=hash21(vec2f(f*8.732,6.87));
        let size=r*(0.61+0.39*seed);
        var prev=jet(f,0.0,size,t);
        var best=vec2f(1,0);
        for(var k=1;k<=10;k++){
            let u=f32(k)*0.1;
            let p=jet(f,u,size,t);
            let line=fxTrail(o,d,prev,p);
            if line.x<best.x {best=vec2f(line.x,u+(line.y-1.0)*0.1);}
            prev=p;
        }
        let fade=(1.0-best.y)*(0.17+0.79*burst);
        let width=mix(0.0062,0.0011,best.y);
        c+=mix(hot,red,best.y)*fxGlow(best.x,width)*fade;
        c+=pearl*fxGlow(best.x,width*0.24)*fade*0.32;
        c+=pearl*fxStar(prev-o,d,0.0027)*burst*seed;
    }
    let hit=fxPlane(o,d,vec3f(0,1,0),0.0);
    if hit>0.0 {
        let p=o+d*hit;
        let w=length(p.xz);
        let a=atan2(p.z,p.x);
        let arc=0.66+0.34*sin(17.0*a+4.0*t);
        c+=hot*arc*burst*(fxGlow(w-r,0.0022)+fxGlow(w-r*0.94,0.0012)*0.62);
    }
    for(var i=0;i<77;i++) {
        let f=f32(i);
        let seed=hash21(vec2f(11.37*f,9.61));
        let age=fract(phase+0.16*seed);
        let angle=f*2.39996+t*0.38;
        let side=fxPolar(angle);
        let dir=normalize(vec3f(side.x,0.94*sin(f*17.47),side.y));
        let q=dir*(0.04+0.391*(1.0-pow(1.0-age,2.8))*(0.41+0.59*seed));
        let tail=fxTrail(o,d,q,q*(0.63+0.38*age));
        let a=sin(age*3.14159)*burst;
        c+=hot*fxGlow(tail.x,0.0018)*(1.0-tail.y)*a;
        c+=pearl*fxStar(q-o,d,0.00083+seed*0.00136)*a;
    }
    c+=hot*fxGlow(dist,0.034*flash);
    c+=pearl*fxStar(-o,d,0.017*flash)*0.95;
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.237;
    return 0.5*(bloom(ro,normalize(rd+delta),time)+bloom(ro,normalize(rd-delta),time));
}
