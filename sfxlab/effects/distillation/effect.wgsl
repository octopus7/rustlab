const stillA=vec3f(-0.161,0.267,0);
const stillB=vec3f(0.215,0.097,0);

fn apparatus(p: vec3f) -> vec2f {
    let a=p-stillA;
    let b=p-stillB;
    let r=length(a.xz);
    let u=length(b.xz);
    let stand=length(vec2f(r-0.125,p.y-0.169))-0.010;
    let sector=fxFold(a.xz,3.0);
    let leg=fxRod(vec3f(sector.x,p.y,sector.y),vec3f(0.12,0.166,0),vec3f(0.151,0.014,0))-0.011;
    let firebox=max(r-0.072,abs(p.y-0.026)-0.026);
    let burner=length(vec2f(r-0.066,p.y-0.038))-0.009;
    let throat=max(r-0.044,abs(p.y-0.461)-0.064);
    let joints=min(length(vec2f(r-0.045,abs(p.y-0.462)-0.048))-0.008,
                   length(vec2f(u-0.047,p.y-0.212))-0.009);
    let tap=max(u-0.025,abs(p.y-0.326)-0.064);
    let bead=length(vec2f(u-0.026,p.y-0.279))-0.008;
    let base=length(vec2f(u-0.056,p.y-0.021))-0.011;
    let neck=max(u-0.038,abs(p.y-0.193)-0.019);
    let clampLow=min(min(base,neck),min(stand,min(joints,min(leg,min(bead,burner)))));
    var result=vec2f(min(clampLow,min(tap,min(throat,firebox))),1);
    // Copper crook and insulated steam return.
    let crook=length(vec2f(length(vec2f(a.x-0.116,p.y-0.513))-0.116,p.z))-0.018;
    let bar=fxRod(p,vec3f(0.068,0.52,0),vec3f(0.16,0.52,0))-0.017;
    let crookR=length(vec2f(length(vec2f(p.x-0.16,p.y-0.465))-0.055,p.z))-0.017;
    let arch=min(max(crook,0.509-p.y),min(bar,max(crookR,max(0.16-p.x,0.46-p.y))));
    let shaft=max(u-0.016,abs(p.y-0.427)-0.058);
    let phase=atan2(b.z,b.x)/fxTau;
    let spin=p.y-0.326-0.047*phase;
    let coil=length(vec2f(u-0.072,spin-0.047*round(spin/0.047)))-0.007;
    let windings=max(coil,abs(p.y-0.420)-0.094);
    let collar=length(vec2f(u-0.055,abs(p.y-0.420)-0.094))-0.017;
    let column=max(u-0.053,abs(p.y-0.420)-0.098);
    let caseD=min(min(arch,shaft),min(collar,min(windings,column)));
    if caseD<result.x {result=vec2f(caseD,2);}
    return result;
}

fn copper(ro: vec3f, rd: vec3f, t: f32) -> vec3f {
    let amber=vec3f(1.0,0.39,0.052);
    let cyan=vec3f(0.061,0.76,1.0);
    var color=fxFloor(ro,rd,amber*0.11+cyan*0.04,0.36);
    let box=boxRange(ro,rd,vec3f(-0.356,-0.01,-0.20),vec3f(0.367,0.66,0.20));
    var stop=5.0;
    var depth=box.x;
    for(var i=0;i<106 && depth<box.y;i++){
        let p=ro+rd*depth;
        let h=apparatus(p);
        if h.x<0.00041 {
            stop=depth;
            let e=vec2f(0.0006,-0.0006);
            let n=normalize(e.xyy*apparatus(p+e.xyy).x+e.yyx*apparatus(p+e.yyx).x
                     +e.yxy*apparatus(p+e.yxy).x+e.xxx*apparatus(p+e.xxx).x);
            let brass=select(vec3f(0.92,0.55,0.16),vec3f(0.88,0.32,0.116),h.y>1.5);
            color=fxBrass(n,rd,brass)*(0.84+0.27*noise3(p*195.0));
            let b=p-stillB;
            if length(b.xz)<0.059 && p.y>0.315 && p.y<0.517 {
                let turn=atan2(b.z,b.x);
                color+=cyan*(0.47+0.42*sin(128.0*p.y+turn+5.2*t));
            }
            break;
        }
        depth+=h.x*0.83;
    }
    for(var i=0;i<2;i++){
        let pos=select(stillA,stillB,i==1);
        let radius=select(0.15,0.096,i==1);
        let tint=select(amber,cyan,i==1);
        let hit=fxBall(ro-pos,rd,radius);
        if hit.y<=hit.x || hit.x>stop {continue;}
        let n=normalize(ro+rd*hit.x-pos);
        let r=reflect(rd,n);
        let edge=pow(1.0-clamp(-dot(rd,n),0.0,1.0),2.63);
        let strip=exp(-79.0*(r.x-0.64)*(r.x-0.64))*max(0.0,r.y+0.33);
        let sparkle=pow(max(0.0,dot(r,normalize(vec3f(-0.78,0.43,0.8)))),24.0);
        let glass=vec3f(0.67,0.82,0.97)*(0.055+0.88*edge+0.43*strip+0.68*sparkle);
        let distance=min(hit.y,stop)-hit.x;
        var gas=vec3f(0.0);
        var trans=1.0;
        for(var j=0;j<48;j++){
            let p=ro+rd*(hit.x+distance*(f32(j)+0.5)/48.0)-pos;
            let boil=noise3(vec3f(p.xz*39.0,4.8*t));
            let level=select(0.021+(boil-0.5)*0.023,-0.015+0.005*cos(length(p.xz)*163.0-6.9*t),i==1);
            let liquid=(1.0-smoothstep(-0.002,0.001,p.y-level))*smoothstep(0.005,0.009,radius-length(p));
            let vapour=fbm3(p*21.0-vec3f(0,2.6*t,0));
            let opal=exp(-151.0*abs(p.y-level));
            let scatter=select(0.25,0.05,i==1)*smoothstep(0.31,0.71,vapour);
            let opacity=distance/48.0*26.0*(liquid+scatter);
            gas+=trans*opacity*(tint*(0.66+vapour)+vec3f(0.7,0.81,0.92)*opal);
            trans*=1.0-opacity;
        }
        color=trans*color+glass+gas;
        for(var j=0;j<18;j++){
            let f=f32(j);
            let age=fract(f*0.618+t*(0.48+0.41*hash21(vec2f(f,4.2))));
            let q=fxPolar(f*2.38+0.28*sin(age*7.7+f))*radius*0.59;
            let center=pos+vec3f(q.x,(-0.69+0.84*age)*radius,q.y);
            color+=tint*fxGlow(fxRay(center-ro,rd)-0.006,0.0015)*sin(3.14159*age)*0.61;
        }
    }
    for(var i=0;i<13;i++) {
        let f=f32(i);
        let age=fract(f*0.618+1.37*t);
        let orbit=fxPolar(f*2.32+t)*0.046;
        let fleck=vec3f(stillA.x+orbit.x,0.049+0.089*age,orbit.y)-ro;
        if dot(fleck,rd)<stop {
            color+=amber*fxGlow(fxRay(fleck,rd),0.0026)*sin(age*3.14159);
        }
    }
    let flame=fxTrail(ro,rd,stillA*vec3f(1,0,1)+vec3f(0,0.05,0),vec3f(-0.161+0.006*sin(6.1*t),0.119,0));
    if flame.z<stop {
        color+=mix(cyan,amber,flame.y)*fxGlow(flame.x,0.036-0.025*flame.y)*(1.3+0.18*sin(t*12.1));
    }
    let drop=fract(1.72*t);
    let delta=vec3f(stillB.x,0.267-0.184*drop*drop,0)-ro;
    if dot(delta,rd)<stop {
        let flash=smoothstep(0.0,0.23,drop)*(1.0-smoothstep(0.86,1.0,drop));
        color+=cyan*fxStar(delta,rd,0.008)*flash;
        color+=cyan*fxGlow(fxRay(delta,rd),0.012)*flash;
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let off=0.241*(dpdx(rd)+dpdy(rd));
    return 0.5*(copper(ro,normalize(rd+off),time)+copper(ro,normalize(rd-off),time));
}
