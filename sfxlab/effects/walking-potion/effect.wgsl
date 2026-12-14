fn runner(p: vec3f,t: f32) -> vec2f {
    let r=length(p.xz);
    let vessel=max(length(p*vec3f(1.04,0.995,1.04))-0.162,-0.132-p.y);
    let glass=length(vec2f(max(0.0,abs(p.y-0.176)-0.031),r))-0.053;
    let lip=length(vec2f(max(r-0.061,0.0),p.y-0.211))-0.014;
    let collar=length(vec2f(r-0.082,p.y-0.144))-0.018;
    let cork=length(vec2f(max(r-0.041,0.0),max(0.0,abs(p.y-0.238)-0.019)))-0.008;
    let sprout=fxRod(p,vec3f(0,0.252,0),vec3f(0.018,0.313,0))-0.005;
    let leaf=fxRotate(-0.46+0.19*sin(t*11.1))*(p.xy-vec2f(0.049,0.313));
    let blade=length(vec3f(0.47*leaf.x,leaf.y,p.z*1.61))-0.022;
    let potion=min(vessel,glass);
    let brass=min(collar,lip);
    let green=min(sprout,blade);
    var best=select(vec2f(potion,0),vec2f(brass,1),brass<potion);
    if green<best.x {best=vec2f(green,2);}
    if cork<best.x {best=vec2f(cork,3);}
    for(var i=0;i<2;i++) {
        let side=select(-1.0,1.0,i==0);
        let h=t*10.4+f32(i)*3.14159;
        let x=0.078*side;
        let foot=vec3f(x,-0.227+max(0.0,0.075*sin(h)),0.095*cos(h));
        let thigh=fxRod(p,vec3f(x,-0.087,0),foot)-0.019;
        let ankle=fxRod(p,foot+vec3f(0,0.047,0),foot)-0.037;
        let toe=length((p-foot-vec3f(0,0,0.023))*vec3f(0.88,1.13,0.61))-0.042;
        let shoe=min(toe,ankle);
        let buckle=length(vec2f(length(p.xz-foot.xz)-0.036,p.y-foot.y-0.045))-0.0074;
        let hand=vec3f(side*0.191,-0.053+0.039*cos(h),-0.081*cos(h));
        let arm=fxRod(p,vec3f(side*0.126,-0.014,0),hand)-0.015;
        let mitt=length(p-hand)-0.032;
        let cuff=length(p-mix(hand,vec3f(side*0.126,-0.014,0),0.33))-0.024;
        if min(thigh,arm)<best.x {best=vec2f(min(thigh,arm),4);}
        if shoe<best.x {best=vec2f(shoe,5);}
        if min(buckle,cuff)<best.x {best=vec2f(min(buckle,cuff),1);}
        if mitt<best.x {best=vec2f(mitt,6);}
    }
    return best;
}

fn dash(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let stride=t*10.4;
    let bob=0.271+0.014*abs(sin(stride));
    let turn=fxRotate(0.49+0.26*cos(1.6*t));
    let tilt=fxRotate(0.082*cos(stride));
    let a=turn*ro.xz;
    let b=turn*rd.xz;
    let o=vec3f(tilt*vec2f(a.x,ro.y-bob),a.y);
    let d=vec3f(tilt*vec2f(b.x,rd.y),b.y);
    let gold=vec3f(1.0,0.548,0.173);
    let melon=vec3f(1.0,0.152,0.236);
    let mint=vec3f(0.27,0.94,0.41);
    var c=fxFloor(ro,rd,melon*0.126,0.305);
    let range=boxRange(o,d,vec3f(-0.252,-0.289,-0.201),vec3f(0.252,0.379,0.205));
    var depth=range.x;
    var cut=7.0;
    for(var i=0;i<94 && depth<range.y;i++) {
        let p=o+d*depth;
        let h=runner(p,t);
        if h.x<0.00035 {
            cut=depth;
            let e=vec2f(0.00071,-0.00071);
            let n=normalize(e.xyy*runner(p+e.xyy,t).x+e.yyx*runner(p+e.yyx,t).x
                            +e.yxy*runner(p+e.yxy,t).x+e.xxx*runner(p+e.xxx,t).x);
            let diffuse=0.40+0.59*max(0.0,dot(n,normalize(vec3f(-0.6,0.64,0.63))));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.1);
            if h.y<0.5 {
                let level=p.y-0.065+0.011*sin(23.0*p.x-6.64*t)+0.09*p.x*cos(stride);
                let fluid=1.0-smoothstep(-0.002,0.002,level);
                let shade=mix(vec3f(0.14,0.25,0.33),melon,fluid);
                c=shade*(diffuse*0.79+0.112)+fxBrass(n,d,shade)*0.38+vec3f(0.62,0.76,0.91)*rim;
                c+=vec3f(0.91,0.56,0.51)*fxGlow(level,0.0027)*0.58;
                if level<0.0 {
                    let cell=fract(vec2f(atan2(p.z,p.x)*1.91,(p.y-t*0.084)*15.0)-vec2f(0,0.29*sin(p.z*45.0)));
                    let bead=length(cell-vec2f(0.5))-0.062;
                    c+=vec3f(0.19,0.094,0.053)*fxGlow(bead,0.023)*smoothstep(0.071,0.121,abs(p.x));
                }
                if p.z>0.08 {
                    let blink=pow(max(0.0,cos(t*2.76-0.7)),110.0);
                    let q=vec2f(abs(p.x)-0.057,(p.y-0.006)*(0.68+3.14*blink));
                    let pupil=length(q)-0.014;
                    let glint=length(q-vec2f(-0.0035,0.005))-0.0046;
                    let smile=max(abs(length(p.xy-vec2f(0,-0.004))-0.022)-0.003,p.y+0.01);
                    let blush=length(vec2f(abs(p.x)-0.078,(p.y+0.023)*2.07));
                    c=mix(c,vec3f(0.093,0.025,0.068),1.0-smoothstep(-0.001,0.001,min(pupil,smile)));
                    c+=vec3f(0.98,0.92,0.76)*(1.0-smoothstep(0.0,0.001,glint));
                    c+=vec3f(0.26,0.14,0.13)*fxGlow(blush,0.013);
                }
            } else if h.y<1.5 { c=fxBrass(n,d,gold); }
            else if h.y<2.5 { c=mint*diffuse+vec3f(0.28,0.38,0.0)*rim; }
            else if h.y<3.5 { c=vec3f(0.79,0.39,0.158)*diffuse*(0.78+0.27*noise3(p*177.0)); }
            else if h.y<4.5 { c=vec3f(0.31,0.103,0.079)*diffuse; }
            else if h.y<5.5 { c=vec3f(0.37,0.082,0.023)*diffuse+fxBrass(n,d,gold)*0.26; }
            else {c=vec3f(1.0,0.82,0.59)*diffuse;}
            break;
        }
        depth+=h.x*0.72;
    }
    for(var i=0;i<31;i++){
        let f=f32(i);
        let seed=hash21(vec2f(7.131*f,3.57));
        let age=fract(f*0.613+t*1.26);
        let p=vec3f(0.137*sin(f*2.4)*(1.0+age),-bob+0.037+0.17*seed*sin(3.14159*age),-0.404*age);
        let delta=p-o;
        if dot(delta,d)>cut {continue;}
        c+=gold*fxStar(delta,d,0.0017+0.0013*seed)*sin(age*3.14159);
        c+=melon*fxGlow(fxRay(delta,d)-0.012*seed,0.0014)*sin(age*3.14159);
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.23;
    return 0.5*(dash(ro,normalize(rd+delta),time)+dash(ro,normalize(rd-delta),time));
}
