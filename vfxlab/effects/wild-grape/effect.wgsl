fn grapeVine(p:vec3f,t:f32)->vec3f {
    let stem=fxRod(p,vec3f(0,0.22,0),vec3f(0.006,0.576,0))-0.014;
    let branch=fxRod(p,vec3f(0,0.567,0),vec3f(-0.092,0.672,0.017))-0.021;
    var m=vec3f(min(stem,branch),1,0);
    let fold=fxFold(fxRotate(t*0.27)*p.xz,4.0);
    let u=clamp(fold.x/0.278,0.0,1.0);
    let width=0.104*sin(u*3.14159)+0.007*cos(107.4*fold.y+u*19.17);
    let y=0.559+0.081*sin(3.61*u)-0.057*u*u-0.38*abs(fold.y)+0.034*u*sin(fold.z*2.4+t*3.17);
    let leaf=max(max(abs(fold.y)-width,abs(p.y-y)-0.0056),max(-fold.x,fold.x-0.278));
    if leaf<m.x {m=vec3f(leaf,2,fold.y);}
    let p0=p-vec3f(0.184,0.506,0);
    let a=atan2(p0.y,p0.x);
    let circle=length(vec2f(length(p0.xy)-0.089,p0.z))-0.0054;
    let sprout=fxRod(p,vec3f(0,0.531,0),vec3f(0.097,0.506,0))-0.006;
    if min(circle,sprout)<m.x {m=vec3f(min(circle,sprout),1,a);}
    return m;
}
fn harvest(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let purple=vec3f(0.443,0.104,0.873);
    let frost=vec3f(0.328,0.793,1.0);
    let green=vec3f(0.342,0.794,0.18);
    let gold=vec3f(1.0,0.67,0.157);
    var color=fxFloor(ro,rd,purple*0.19,0.271);
    let span=boxRange(ro,rd,vec3f(-0.343,0.197,-0.343),vec3f(0.343,0.703,0.343));
    var z=span.x;
    var stop=4.0;
    for(var k=0;k<123 && z<span.y;k++){
        let p=ro+rd*z;
        let m=grapeVine(p,t);
        if m.x<0.00055 {
            let e=vec2f(0.00069,-0.00069);
            let n=normalize(e.xyy*grapeVine(p+e.xyy,t).x+e.yyx*grapeVine(p+e.yyx,t).x+
                           e.yxy*grapeVine(p+e.yxy,t).x+e.xxx*grapeVine(p+e.xxx,t).x);
            let light=0.49+0.54*abs(dot(n,normalize(vec3f(-0.53,0.74,0.52))));
            color=vec3f(0.52,0.26,0.07)*light;
            if m.y==2.0 {
                let veins=pow(abs(cos(75.7*(length(p.xz)-0.88*abs(m.z)))),12.0);
                color=green*(0.54+0.64*noise3(p*81.0))*light;
                color+=gold*(0.41*fxGlow(m.z,0.0021)+0.19*veins);
            }
            stop=z;
            break;
        }
        z+=0.462*m.x;
    }
    var lights=vec3f(0);
    for(var i=0;i<36;i++){
        let f=f32(i);
        let row=ceil((sqrt(8.0*f+9.0)-3.0)*0.5);
        let start=row*(row+1.0)*0.5;
        let u=row/7.0;
        let a=fxTau*(f-start)/(row+1.0)+row*1.84+t*0.46;
        let r=0.012+0.137*u;
        let seed=hash21(vec2f(f,2.14));
        let ripe=0.5+0.5*sin(t*2.19+u*4.2+0.61*seed);
        let radius=0.046+0.017*seed+0.007*ripe;
        let center=vec3f(r*cos(a)+0.036*(1.0-u)*sin(2.21*t),0.114+0.371*u,r*sin(a));
        let delta=center-ro;
        let spanGrape=fxBall(-delta,rd,radius);
        if spanGrape.x<spanGrape.y && spanGrape.x<stop {
            let n=normalize(rd*spanGrape.x-delta);
            let rim=pow(clamp(1.0+dot(n,rd),0.0,1.0),2.0);
            let tone=mix(green,purple,smoothstep(0.04,0.71,ripe));
            let skin=noise3(7.13*n+center*24.7);
            let reflection=fxBrass(n,rd,tone);
            let scatter=0.19+0.42*max(0.0,dot(n,normalize(vec3f(-0.67,0.83,0.74))));
            color=tone*scatter+0.524*reflection+frost*(0.21*rim+0.09*skin);
            color+=frost*0.42*fxGlow(ripe-0.71,0.041);
            stop=spanGrape.x;
        }
        let age=fract(0.447*t+0.618034*f);
        let bubble=center+vec3f(cos(a)*age,age*0.61,sin(a)*age)*(0.101+0.079*seed);
        let q=bubble-ro;
        if dot(q,rd)<stop {
            let power=sin(3.14159*age);
            let radiusB=0.003+0.019*age;
            let d=fxRay(q,rd);
            let speck=q+vec3f(-0.59,0.56,0.31)*radiusB;
            lights+=frost*power*0.57*fxGlow(fxRay(speck,rd),0.0028);
            lights+=mix(purple,frost,seed)*power*(fxGlow(d-radiusB,0.0017)+0.29*fxGlow(d,radiusB));
        }
    }
    return color+lights;
}
fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let j=0.235*(dpdx(rd)-dpdy(rd));
    return 0.5*(harvest(ro,normalize(rd+j),t)+harvest(ro,normalize(rd-j),t));
}
