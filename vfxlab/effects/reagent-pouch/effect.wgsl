fn leather(p: vec3f,t: f32) -> vec2f {
    let a=atan2(p.z,p.x);
    let r=length(p.xz);
    let opening=0.5+0.5*sin(2.33*t-2.73);
    let fold=cos(12.0*a+0.6*sin(t*1.8));
    let w=0.119+0.061*sin(16.7*p.y-0.67);
    let shoulder=mix(0.074+0.047*opening,0.154,smoothstep(0.256,0.341,p.y));
    let profile=mix(w,shoulder,smoothstep(0.193,0.261,p.y));
    let flap=clamp(5.2*(p.y-0.15),0.0,1.0);
    let lip=0.327+0.017*cos(5.0*a)+0.011*fold;
    let wall=abs(r-profile-0.018*fold*flap)-0.009;
    let surface=max(max(wall,p.y-lip),0.044-p.y);
    let base=length(vec2f(max(0.0,r-0.104),p.y-0.043))-0.012;
    let cord=length(vec2f(r-profile-0.009*fold-0.008,p.y-0.25))-0.014;
    let loopA=length(vec2f(length(vec2f(abs(p.x)-0.047,p.y-0.247))-0.044,p.z-0.158))-0.007;
    let knot=fxRod(p,vec3f(0,0.249,0.094+opening*0.032),vec3f(0,0.249,0.154))-0.019;
    let strand=fxRod(vec3f(abs(p.x),p.yz),vec3f(0,0.248,0.158),vec3f(0.049,0.151,0.18))-0.006;
    let point=length(vec3f(abs(p.x)-0.049,p.y-0.149,p.z-0.18))-0.011;
    let hide=min(surface,base);
    let rope=min(min(cord,loopA),strand);
    let copper=min(knot,point);
    var best=select(vec2f(hide,0),vec2f(rope,1),rope<hide);
    if copper<best.x {best=vec2f(copper,2);}
    let q=vec3f(fxRotate(-0.39+0.49*cos(2.26*t))*(p.xy-vec2f(0.024*sin(t),0.446+0.047*opening)),p.z);
    let radius=length(q.xz);
    let vial=length(vec2f(radius,max(0.0,abs(q.y)-0.044)))-0.045;
    let neck=length(vec2f(max(radius-0.038,0.0),q.y-0.077))-0.013;
    let top=max(radius-0.029,abs(q.y-0.102)-0.016)-0.004;
    if vial<best.x {best=vec2f(vial,3);}
    if neck<best.x {best=vec2f(neck,2);}
    if top<best.x {best=vec2f(top,4);}
    return best;
}

fn loot(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let turn=fxRotate(0.31*cos(1.7*t));
    let x=turn*ro.xz;
    let y=turn*rd.xz;
    let o=vec3f(x.x,ro.y-0.018,x.y);
    let d=vec3f(y.x,rd.y,y.y);
    let gold=vec3f(0.98,0.57,0.14);
    let blue=vec3f(0.121,0.56,1.0);
    let leaf=vec3f(0.29,0.91,0.24);
    var c=fxFloor(ro,rd,gold*0.149,0.296);
    let clip=boxRange(o,d,vec3f(-0.224,0.011,-0.224),vec3f(0.224,0.663,0.224));
    var depth=clip.x;
    var cut=7.0;
    for(var i=0;i<144 && depth<clip.y;i++){
        let p=o+d*depth;
        let h=leather(p,t);
        if h.x<0.00039 {
            cut=depth;
            let e=vec2f(0.00071,-0.00071);
            let n=normalize(e.xyy*leather(p+e.xyy,t).x+e.yyx*leather(p+e.yyx,t).x
                            +e.yxy*leather(p+e.yxy,t).x+e.xxx*leather(p+e.xxx,t).x);
            let r=length(p.xz);
            let a=atan2(p.z,p.x);
            let diffuse=0.29+0.71*max(0.0,dot(n,normalize(vec3f(-0.56,0.69,0.53))));
            let grain=noise3(p*265.0);
            if h.y<0.5 {
                let tint=mix(vec3f(0.27,0.057,0.027),vec3f(0.56,0.194,0.081),grain);
                let seam=fxGlow(p.y-0.081,0.0026)*smoothstep(-0.36,0.11,sin(a*52.0));
                let stud=length(vec2f(p.y-0.129,0.048*sin(5.0*a)))-0.018;
                c=tint*diffuse+vec3f(0.093,0.043,0.021);
                c+=gold*(seam+0.53*fxGlow(stud,0.0016));
                c+=blue*exp(-21.0*length(p-vec3f(0,0.33,0)))*2.1;
            } else if h.y<1.5 {c=gold*(0.87+0.17*sin(a*52.0))*diffuse;}
            else if h.y<2.5 {c=fxBrass(n,d,gold);}
            else if h.y<3.5 {
                c=fxBrass(n,d,blue)*0.6+blue*(0.47+0.14*sin(53.0*p.y+t*2.7));
                c+=vec3f(0.79,0.88,0.98)*pow(1.0-abs(dot(n,d)),2.16);
            } else {c=gold*diffuse*(0.71+0.33*grain);}
            break;
        }
        depth+=h.x*0.39;
    }
    let glow=vec3f(0,0.326,0)-o;
    c+=blue*fxGlow(fxRay(glow,d),0.056)*0.39;
    for(var i=0;i<44;i++){
        let f=f32(i);
        let seed=hash21(vec2f(f*17.3,4.13));
        let age=fract(f*0.612+t*(0.42+0.18*seed));
        let side=fxPolar(5.32*f+age*2.17)*(0.065+0.23*age);
        let q=vec3f(side.x,0.291+0.391*age,side.y);
        let delta=q-o;
        if dot(delta,d)>cut {continue;}
        let fade=sin(age*3.14159);
        if i%3==0 {
            let n=normalize(vec3f(sin(t+f),cos(2.1*t+f),0.77));
            let axis=normalize(cross(n,vec3f(0,1,0)));
            let h=fxPlane(-delta,d,n,0.0);
            let b=d*h-delta;
            let v=fxRotate(f+t*2.41)*vec2f(dot(b,axis),dot(b,cross(n,axis)));
            let blade=select(length(vec2f(0.49*v.x,v.y))-0.015,abs(v.x)*0.52+abs(v.y)-0.015,i%2==1);
            let mid=fxGlow(v.y,0.0011)+0.31*fxGlow(sin(492.0*v.x-205.0*abs(v.y)),0.21);
            let tint=select(leaf,blue,i%2==1);
            c+=(tint*(0.61+0.21*sign(v.y))+gold*mid*0.5)*fade*(1.0-smoothstep(0.0,0.001,blade));
            c+=tint*fxGlow(blade,0.0012)*fade*0.35;
        } else {
            c+=gold*fxStar(delta,d,0.0026)*fade;
        }
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.234;
    return 0.5*(loot(ro,normalize(rd+delta),time)+loot(ro,normalize(rd-delta),time));
}
