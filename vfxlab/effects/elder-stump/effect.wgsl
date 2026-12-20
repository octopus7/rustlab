// The bark and face are one moving trunk. Chevron-shaped eye cavities close
// during a blink; lifting the eyebrows also moves the adjoining branch stubs.
fn oak(p:vec3f,t:f32)->vec2f{
    let h=clamp(p.y/0.506,0.0,1.0);
    let turn=fxRotate(0.165*h*sin(1.6*t));
    let q=turn*p.xz;
    let R=length(q);
    let tips=fxFold(fxRotate(0.12*sin(5.2*h))*q,15.0);
    let grooves=length(vec2f(tips.x-0.163,tips.y*1.17));
    let flare=0.021*pow(1.0-h,4.0)+0.019*sin(3.1*h);
    let crown=0.488+0.033*sin(4.7*tips.z);
    let grain=0.009*sin(65.0*tips.y)*sin(h*4.3+18.0*tips.z);
    let low=max(R-0.165-flare,abs(p.y-0.224)-0.219);
    let board=max(grooves-0.018-flare-grain,max(-p.y,p.y-crown));
    var trunk=min(low,max(board,0.104-R));
    let eyeZ=0.293+0.012*cos(1.92*t);
    let eyeXY=fxRotate(-0.19)*vec2f(abs(q.x)-0.077,p.y-eyeZ);
    let border=vec3f(eyeXY.x*0.82,eyeXY.y*1.12,(q.y-0.165)*0.78);
    let eye=length(border)-0.051;
    let cheek=fxRod(vec3f(abs(q.x),p.y,q.y),vec3f(0.013,0.328,0.184),vec3f(0.154,0.392,0.143))-0.031;
    trunk=min(trunk,cheek);
    let nose=length((vec3f(q.x,p.y,q.y)-vec3f(0,0.241,0.189))*vec3f(1.31,0.64,0.97))-0.045;
    trunk=min(trunk,nose);
    let mouth=length(vec3f(q.x*0.32,p.y-0.143-3.6*q.x*q.x,0.57*(q.y-0.17)))-(0.031+0.005*sin(3.0*t));
    var hit=vec2f(max(trunk,-min(eye,mouth)),1.0);
    let blink=1.0-pow(0.5+0.5*cos(2.74*t-1.4),30.0);
    let light=length(vec3f(eyeXY.x*0.77,eyeXY.y/(0.09+0.91*blink),q.y-0.162))-0.027;
    if light<hit.x {hit=vec2f(light,2);}
    let toe=fxFold(fxRotate(-1.12)*p.xz,7.0);
    let foot=fxRod(vec3f(toe.x,p.y*1.3,toe.y),vec3f(0.137,0.106,0),vec3f(0.334,0.021,0.017))
                -max(0.009,0.072-0.26*(toe.x-0.14));
    if max(-p.y,foot)<hit.x {hit=vec2f(max(-p.y,foot),1);}
    let side=vec3f(abs(q.x),p.y,q.y);
    let tip=vec3f(0.310,0.53+0.032*sign(q.x),-0.04);
    let joint=vec3f(0.275,0.428,-0.022);
    let branch=fxRod(side,vec3f(0.102,0.27,-0.04),joint)-0.043;
    let fork=fxRod(side,joint,tip)-0.027;
    let offshoot=fxRod(side,joint,vec3f(0.364,0.445,0.03))-0.016;
    if min(min(branch,fork),offshoot)<hit.x {hit=vec2f(min(min(branch,fork),offshoot),1);}
    let twigs=fxFold(fxRotate(0.72)*q,8.0);
    let shrub=vec3f(twigs.x-0.136,p.y-0.468-0.026*q.x+0.032*q.y,twigs.y);
    let moss=length(shrub*vec3f(0.85,1,0.88))-0.083;
    if moss<hit.x {hit=vec2f(moss,3);}
    let leaf=fxRotate(-0.47-0.19*cos(t*2.1))*vec2f(side.x-tip.x,side.y-tip.y);
    let fan=length(vec3f((leaf.x-0.025)*0.72,leaf.y*2.6,side.z-tip.z))-0.052;
    if fan<hit.x {hit=vec2f(fan,3);}
    let blossom=length(p-vec3f(0.0,0.602+0.041*sin(2.37*t),0.0))-0.047;
    if blossom<hit.x {hit=vec2f(blossom,4);}
    return hit;
}

fn guardian(ro:vec3f,rd:vec3f,t:f32) -> vec3f {
    var col=fxFloor(ro,rd,vec3f(0.14,0.087,0.024),0.365);
    let bounds=boxRange(ro,rd,vec3f(-0.423,0,-0.379),vec3f(0.425,0.725,0.390));
    var depth=bounds.x;
    var stop=4.0;
    let honey=vec3f(1,0.54,0.071);
    for(var i=0;i<136 && depth<bounds.y;i++){
        let p=ro+rd*depth;
        let m=oak(p,t);
        if m.x<0.00068 {
            stop=depth;
            let e=vec2f(0.0017,-0.0017);
            let n=normalize(e.xyy*oak(p+e.xyy,t).x + e.yyx*oak(p+e.yyx,t).x
                          + e.yxy*oak(p+e.yxy,t).x + e.xxx*oak(p+e.xxx,t).x);
            let light=0.32+0.77*max(0.0,dot(n,normalize(vec3f(-0.67,0.73,0.61))));
            let rim=pow(clamp(1.0+dot(rd,n),0.0,1.0),2.0);
            let ao=clamp(oak(p+n*0.031,t).x/0.031,0.09,1.0);
            let bark=fbm3(p*vec3f(98.0,13.0,98.0));
            col=mix(vec3f(0.21,0.095,0.045),vec3f(0.89,0.52,0.19),bark)*light;
            let q=fxRotate(0.165*clamp(p.y/0.506,0.0,1.0)*sin(1.6*t))*p.xz;
            let eye=vec3f(abs(q.x)-0.077,p.y-0.293-0.012*cos(1.92*t),q.y-0.162);
            if m.y>2.5 {
                col=mix(vec3f(0.064,0.16,0.062),vec3f(0.66,0.92,0.26),fbm3(p*55.0))*light;
            }
            col=col*(0.32+0.68*ao)+vec3f(0.52,0.69,0.23)*rim*0.62;
            if m.y==2.0 {
                let pupil=smoothstep(0.007,0.009,length(vec2f(eye.x+0.005+0.009*sin(2.2*t)*sign(q.x),eye.y*0.52)));
                col=mix(vec3f(0.04,0.016,0.017),honey*1.48+vec3f(0.53,0.16,0.042)*light,pupil);
                col+=0.86*exp(-52000.0*dot(eye.xy-vec2f(0,0.012),eye.xy-vec2f(0,0.012)));
            }
            if m.y==1.0 {
                let arc=fxFold(fxRotate(0.12*sin(5.2*clamp(p.y/0.506,0.0,1.0)))*q,15.0);
                let rune=abs(abs(arc.y) + 0.41*abs(p.y-0.249) - 0.022);
                let mask=smoothstep(0.0,0.19,0.16-q.y)*exp(-114.0*pow(abs(p.y-0.249),2.0));
                col+=honey*fxGlow(rune,0.0019)*mask*(0.55+0.41*sin(t*3.6+arc.z));
            }
            col+=honey*0.58*exp(-427.0*dot(eye,eye))*smoothstep(0.033,0.056,length(eye));
            if m.y==4.0 {col=vec3f(0.65,0.98,0.38)+vec3f(0.52,0.91,0.21)*rim;}
            break;
        }
        depth+=0.49*m.x;
    }
    let flicker=vec3f(0,0.602+0.041*sin(2.37*t),0)-ro;
    if dot(flicker,rd)<stop+0.095 {col+=vec3f(0.32,0.72,0.15)*fxGlow(fxRay(flicker,rd),0.047);}
    let gust=0.5+0.5*cos(1.35*t);
    for (var j=0;j<41;j++){
        let k=f32(j);
        let age=fract(k*0.617+0.44*t);
        let dir=fxPolar(3.75*k+age*2.1);
        let radial=dir*(0.24+0.14*hash21(vec2f(k,0)));
        let pos=vec3f(radial.x,0.076+0.603*age,radial.y)-ro;
        let hit=dot(pos,rd);
        if hit>stop {continue;}
        let leaf=fxTrail(ro,rd,ro+pos,ro+pos+vec3f(0.017*sin(k+t),0.016,0.019*cos(age*11.0)));
        let fade=sin(age*3.14)*(0.48+0.6*gust);
        let w=0.0018+0.0037*sin(leaf.y*3.14);
        col+=honey*fade*fxGlow(leaf.x,w);
    }
    for(var i=0;i<14;i++){
        let f=f32(i);
        let a=fract(t*0.59+f*0.618034);
        let u=fxPolar(7.3*f+3.0*a);
        let point=vec3f(0.036*sin(t*1.6)+u.x*a*0.19,0.14+0.38*a*a,0.167+0.263*a+u.y*0.067*a);
        let offset=point-ro;
        if dot(offset,rd)<stop {
            let dust=fxStar(offset,rd,0.0017+0.0014*a);
            col+=vec3f(0.66,0.96,0.24)*dust*sin(a*3.14);
        }
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let jitter=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(guardian(ro,normalize(rd+jitter),time)+guardian(ro,normalize(rd-jitter),time));
}
