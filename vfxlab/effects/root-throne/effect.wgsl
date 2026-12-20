fn woodwork(p:vec3f,t:f32)->vec3f {
    let x=abs(p.x);
    let r=length(p.xz);
    let h=clamp(p.y/0.191,0.0,1.0);
    let knot=fxFold(fxRotate(0.29*h)*p.xz,12.0);
    let dr=0.152-0.043*h*h+0.14*exp(-5.4*h)+0.023*cos(h*5.7+2.33*knot.z);
    let foot=length(vec2f(knot.x-dr,knot.y))-0.029-0.014*h;
    let root=0.47*max(max(-p.y,p.y-0.186),foot);
    var best=vec3f(root,1,knot.z);
    let seat=fxBox(vec3f(p.x,p.y-0.188,p.z+0.014),vec3f(0.172,0.019,0.146))-0.022;
    let base=max(max(-p.y,p.y-0.189),r-0.119+0.013*sin(23.0*p.y));
    if min(base,seat)<best.x {best=vec3f(min(base,seat),2,p.y);}
    let bolster=fxBox(p-vec3f(0,0.225,0.007),vec3f(0.124,0.012,0.116))-0.021;
    if bolster<best.x {best=vec3f(bolster,3,p.y);}
    let u=clamp((p.y-0.116)/0.541,0.0,1.0);
    let outer=0.164+0.055*sin(4.82*u)-0.072*u;
    let railZ=-0.121-0.064*u;
    let timber=length(vec2f(x-outer,p.z-railZ))-0.045*(1.0-u*u)-0.006;
    let rail=max(max(0.093-p.y,p.y-0.659),timber);
    if rail<best.x {best=vec3f(rail,1,u);}
    // Stagger the growth of the narrow spindles along the back.
    let shift=0.013*sin(p.y*15.6+t*1.26)*u;
    let spindle=clamp(round((p.x-shift)/0.042),-4.0,4.0);
    let tip=0.653-0.048*abs(spindle)+0.032*cos(2.31*t+2.4*spindle);
    let shaft=vec2f(p.x-spindle*0.042-shift,p.z-railZ+0.018);
    let upright=max(length(shaft)-0.023+0.014*smoothstep(tip-0.12,tip,p.y),max(0.157-p.y,p.y-tip));
    if upright<best.x {best=vec3f(upright,1,spindle);}
    let gem=length(vec3f(shaft,(p.y-tip)*0.58))-0.017;
    if gem<best.x {best=vec3f(gem,4,spindle);}
    let arm=fxRod(vec3f(x,p.y,p.z),vec3f(0.17,0.183,0.095),vec3f(0.188,0.314,0.128))-0.028;
    let rest=max(abs(p.z)-0.158,length(vec2f(x-0.19,p.y-0.327-0.026*cos(17.8*p.z)))-0.031);
    if min(arm,rest)<best.x {best=vec3f(min(arm,rest),1,p.z);}
    let knotTip=length(vec3f(x-0.19,p.y-0.313,p.z-0.147))-0.035;
    if knotTip<best.x {best=vec3f(knotTip,4,0);}
    let y=p.y-0.503-0.048*sin(2.78*t);
    let fold=fxFold(fxRotate(0.93*t)*p.xz,7.0);
    let facet=abs(fold.x-0.078-y*0.23)-0.007;
    let points=max(max(-y-0.037,y-0.052+1.74*abs(fold.y)),facet);
    let circlet=max(abs(y+0.032)-0.011,abs(r-0.077)-0.008);
    if min(points,circlet)<best.x {best=vec3f(min(points,circlet),5,y);}
    return best;
}
fn throne(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let golden=vec3f(1.0,0.596,0.134);
    let green=vec3f(0.21,1.0,0.54);
    let crown=vec3f(0,0.503+0.048*sin(2.78*t),0);
    var color=fxFloor(ro,rd,green*0.11,0.37);
    let bounds=boxRange(ro,rd,vec3f(-0.387,0,-0.394),vec3f(0.387,0.729,0.394));
    var depth=bounds.x;
    var stop=5.0;
    for(var i=0;i<164 && depth<bounds.y;i++){
        let p=ro+depth*rd;
        let m=woodwork(p,t);
        if m.x<0.00052 {
            let e=vec2f(0.00065,-0.00065);
            let n=normalize(e.xyy*woodwork(p+e.xyy,t).x+e.yyx*woodwork(p+e.yyx,t).x+
                         e.yxy*woodwork(p+e.yxy,t).x+e.xxx*woodwork(p+e.xxx,t).x);
            let light=0.32+0.73*max(0.0,dot(n,normalize(vec3f(-0.83,0.94,0.61))));
            let rim=pow(clamp(dot(n,rd)+1.0,0.0,1.0),2.3);
            let grain=fbm3(p*vec3f(142,21,123));
            let bark=mix(vec3f(0.116,0.032,0.021),vec3f(0.69,0.35,0.128),grain);
            color=bark*light+golden*0.16*rim;
            color+=green*max(0.0,dot(normalize(crown-p),n))*0.029/max(0.071,length(crown-p));
            if m.y==1.0 {color+=green*0.23*fxGlow(p.y-0.72*fract(t*0.33),0.0063);}
            if m.y==2.0 {color+=golden*0.77*fxGlow(p.y-0.189,0.0034);}
            if m.y==3.0 {
                color=vec3f(0.023,0.368,0.218)*light*(0.78+0.39*grain)+green*0.22*rim;
                let pleat=abs(cos(75.1*(p.x+p.z))*cos(75.1*(p.x-p.z)));
                color+=golden*0.39*pow(pleat,12.0);
                color+=golden*fxGlow(p.y-0.236,0.0025)*0.41;
            }
            if m.y==4.0 {
                color=fxBrass(n,rd,green)+green*(0.41+0.19*sin(3.7*t+m.z));
            }
            if m.y==5.0 {color=0.89*fxBrass(n,rd,golden)+golden*0.43+green*fxGlow(m.z+0.021,0.0041);}
            stop=depth;
            break;
        }
        depth+=0.52*m.x;
    }
    let d=fxRay(crown-ro,rd);
    color+=green*0.33*fxGlow(d,0.077);
    for(var j=0;j<68;j++){
        let f=f32(j);
        let seed=hash21(vec2f(f,14.12));
        let a=fract(t*0.38+f*0.618034);
        let dir=fxPolar(f*2.39996+3.21*a+t*0.47);
        let extent=0.283*(1.0-a)+0.063+0.056*seed;
        let pos=vec3f(dir*extent,0.059+a*crown.y+0.057*sin(6.283*a+f)).xzy;
        let delta=pos-ro;
        if dot(delta,rd)<stop {
            let pulse=sin(a*3.14159);
            color+=mix(golden,green,seed)*pulse*fxGlow(fxRay(delta,rd),0.0034);
            if j%9==0 {color+=green*0.47*pulse*fxStar(delta,rd,0.0049);}
        }
    }
    return color;
}
fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let j=0.245*(dpdx(rd)+dpdy(rd));
    return 0.5*(throne(ro,normalize(rd+j),t)+throne(ro,normalize(rd-j),t));
}
