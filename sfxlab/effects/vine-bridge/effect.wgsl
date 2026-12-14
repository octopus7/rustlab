fn arch(x:f32)->f32 {
    return 0.247+0.143*(1.0-11.11*x*x);
}
fn bridge(p:vec3f,t:f32)->vec3f {
    let side=sign(p.x);
    let q=vec3f(abs(p.x)-0.31,p.y-0.246,p.z);
    let ground=fbm3(p*15.0);
    let r=max(abs(q.x)*1.13,max(abs(q.z)*0.91,dot(abs(q.xz),vec2f(0.78,0.68))));
    let radius=0.128+0.343*min(0.0,q.y)+0.068*(ground-0.52);
    let top=q.y-0.041*(ground-0.38);
    var hit=vec3f(max(max(r-radius,top),-p.y),1,top);
    // Eight twisted runners sprout from opposite ends.
    let span=clamp((p.x+0.307)/0.614,0.0,1.0);
    let lift=sin(span*3.141592);
    let phase=t*1.88;
    let limit=0.535+0.465*smoothstep(-0.76,0.61,sin(t*1.54-1.25));
    for(var i=0;i<8;i++){
        let f=f32(i);
        let ramp=select(1.0-span,span,i%2==0);
        let ang=f*2.98+span*12.56;
        let height=arch(p.x)+lift*(0.012*sin(ang)+0.008*sin(phase+ang));
        let z=(f-3.5)*0.025+0.015*cos(ang);
        let d=length(p.yz-vec2f(height,z))-0.019+0.008*smoothstep(limit-0.24,limit,ramp);
        let runner=max(max(abs(p.x)-0.314,(ramp-limit)*0.614),d);
        if runner<hit.x {hit=vec3f(runner,2+0.12*f,ramp);}
    }
    // The long outer stems form bowed handrails and wrap between the stakes.
    let dx=p.x-clamp(round(p.x/0.12),-2.0,2.0)*0.12;
    let y=p.y-arch(p.x);
    let z=abs(p.z)-0.099;
    let crown=0.103+0.021*cos(p.x*52.36)-0.079*smoothstep(0.24,0.299,abs(p.x))+0.008*sin(t*2.4+13.4*p.x);
    let rail=max(abs(p.x)-0.299,length(vec2f(y-crown,z))-0.0081);
    let post=max(length(vec2f(dx,z))-0.0105,max(-y-0.018,y-0.131));
    let knot=length(vec3f(dx,y-0.137,z))-0.017;
    if min(rail,post)<hit.x {hit=vec3f(min(rail,post),3,y);}
    if knot<hit.x {hit=vec3f(knot,4,p.x);}
    let mound=fxFold(fxRotate(0.28*side)*q.xz,8.0);
    let u=clamp(mound.x/0.116,0.0,1.0);
    let blade=0.026*sin(u*3.14);
    let sy=0.027+0.026*sin(2.18*mound.z);
    let by=(0.077+sy)*sin(u*2.52)+0.01*u*cos(t*3.31+mound.z)-0.32*abs(mound.y);
    let sprig=0.64*max(max(-mound.x,mound.x-0.116),max(abs(mound.y)-blade,abs(q.y-by)-0.0042));
    if sprig<hit.x {hit=vec3f(sprig,5,mound.y);}
    return hit;
}
fn crossing(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let mint=vec3f(0.15,0.98,0.62);
    let gold=vec3f(1.0,0.66,0.24);
    let violet=vec3f(0.27,0.19,0.52);
    let box=boxRange(ro,rd,vec3f(-0.47,0,-0.23),vec3f(0.47,0.58,0.23));
    var depth=box.x;
    var stop=5.0;
    var rgb=fxFloor(ro,rd,violet*0.29,0.35);
    for(var i=0;i<166 && depth<box.y;i++){
        let p=ro+rd*depth;
        let hit=bridge(p,t);
        if hit.x<0.00054 {
            let e=vec2f(0.0007,-0.0007);
            let n=normalize(e.xyy*bridge(p+e.xyy,t).x+e.yyx*bridge(p+e.yyx,t).x+
                         e.yxy*bridge(p+e.yxy,t).x+e.xxx*bridge(p+e.xxx,t).x);
            let light=0.33+0.78*max(0.0,dot(n,normalize(vec3f(-0.66,0.78,0.39))));
            let fresnel=pow(clamp(1.0+dot(rd,n),0.0,1.0),2.3);
            let grit=fbm3(99.0*p);
            let jade=vec3f(0.23,0.61,0.169);
            rgb=vec3f(0.34,0.275,0.49)*(0.57+0.81*grit)*light;
            if hit.y==1.0 {
                let moss=smoothstep(-0.04,0.011,hit.z+(grit-0.5)*0.087);
                rgb=mix(rgb,jade*light*(0.48+1.22*grit),moss);
                rgb+=violet*fxGlow(0.084+hit.z+0.028*grit,0.004)*0.35;
            } else if hit.y<4.0 {
                let bark=noise3(vec3f(p.x*13.1,167.0*(p.y-arch(p.x)),p.z*122.0));
                rgb=mix(vec3f(0.25,0.14,0.065),jade,bark)*light;
                rgb+=mint*0.58*fxGlow(hit.z-fract(t*0.51),0.024)*smoothstep(2.0,2.93,hit.y);
            } else if hit.y==4.0 {
                rgb=gold*(0.71+0.37*sin(t*3.61+hit.z*12.6))+gold*light;
            } else {
                rgb=jade*light*(0.62+0.78*grit)+mint*0.44*fxGlow(hit.z,0.0015);
            }
            rgb+=mint*0.24*fresnel;
            stop=depth;
            break;
        }
        depth+=0.45*hit.x;
    }
    for(var i=0;i<60;i++){
        let f=f32(i);
        let age=fract(t*0.39+f*0.6180339);
        let x=(age-0.5)*0.63;
        let seed=hash21(vec2f(f,2.29));
        let y=arch(x)+0.072+0.128*sin(2.6*age)+0.026*sin(14.6*age+f*4.1);
        let z=0.096*sin(10.1*age+f*0.426);
        let h=vec3f(x,y,z)-ro;
        if dot(h,rd)>stop {continue;}
        let pulse=smoothstep(0.0,0.16,age)*(1.0-smoothstep(0.85,1.0,age));
        let d=fxRay(h,rd);
        rgb+=mix(mint,gold,seed*seed)*fxGlow(d,0.0026+0.0022*seed)*pulse;
        if i%8==0 {rgb+=mint*0.66*fxStar(h,rd,0.0056)*pulse;}
    }
    for(var k=0;k<30;k++){
        let f=f32(k);
        let signX=select(-1.0,1.0,k%2==0);
        let rise=fract(0.24*t+f*0.7823);
        let a=fxPolar(rise*4.1+f*2.4);
        let d=vec3f(0.302*signX+a.x*0.113,rise*0.39,0.164*a.y)-ro;
        if dot(d,rd)<stop {rgb+=violet*1.41*fxGlow(fxRay(d,rd),0.0046)*sin(rise*3.14);}
    }
    return rgb;
}
fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let jitter=0.23*(dpdx(rd)+dpdy(rd));
    return 0.5*(crossing(ro,normalize(rd-jitter),t)+crossing(ro,normalize(rd+jitter),t));
}
