fn rootBody(p:vec3f,t:f32,cycle:f32)->vec3f {
    let h=clamp(-p.y/0.224,0.0,1.0);
    let point=p.xz+vec2f(h*h*h*0.059*sin(4.7*t),0.029*h*h);
    let r=length(point);
    let roundRoot=length(vec2f(r,p.y*1.13))-0.142;
    let lower=max(length(point)-0.142*pow(max(0.0,1.0-h*h),2.2)-0.008*h,-p.y-0.224);
    var hit=vec3f(select(roundRoot,lower,p.y<0.0),1,p.y);
    // Paired roots cheer in time with the jump.
    let lift=sin(3.14159*cycle);
    let q=vec3f(abs(p.x),p.y,p.z);
    let start=vec3f(0.111,-0.012,0.017);
    let hand=vec3f(0.201,0.142*lift-0.053,0.069);
    let elbow=vec3f(0.164,0.061*lift-0.052,0.052);
    let arm=min(fxRod(q,start,elbow)-0.019,fxRod(q,elbow,hand)-0.014);
    let fingers=length(q-hand)-0.023;
    if min(arm,fingers)<hit.x {hit=vec3f(min(arm,fingers),1,p.y-0.062);}
    let fold=fxFold(fxRotate(0.131)*p.xz,6.0);
    let u=clamp(fold.x/0.172,0.0,1.0);
    let power=sin(3.14*u);
    let sway=sin(2.86*fold.z+5.58*t);
    let wy=0.113+0.117*sin(u*2.44)+u*(0.046*sway-0.042*lift)-0.34*abs(fold.y);
    let blade=max(max(-fold.x,fold.x-0.172),max(abs(p.y-wy)-0.0059,abs(fold.y)-0.046*power));
    if blade<hit.x {hit=vec3f(blade,2,fold.y);}
    let stalk=fxRod(p,vec3f(0,0.091,0),vec3f(-0.028,0.211,0.01))-0.013;
    if stalk<hit.x {hit=vec3f(stalk,2,0.017);}
    let bud=p-vec3f(-0.029,0.227,0.012);
    let bloom=length(bud)-0.028;
    if bloom<hit.x {hit=vec3f(bloom,3,0);}
    return hit;
}

fn sprint(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let cycle=fract(t*0.96);
    let lift=4.0*cycle*(1.0-cycle);
    let bob=sin(t*3.01593);
    let impact=1.0-smoothstep(0.0,0.14,min(cycle,1.0-cycle));
    let stretch=0.952+0.079*lift-0.23*impact;
    let center=vec3f(0.132*cos(t*3.01593),0.224*stretch+0.211*lift,0.064*sin(t*2.21));
    let tilt=fxRotate(-0.22*bob);
    let turn=fxRotate(0.46*bob);
    let scale=vec3f(sqrt(stretch),1.0/stretch,sqrt(stretch));
    let honey=vec3f(1.0,0.62,0.17);
    let blush=vec3f(1.0,0.17,0.33);
    let leaf=vec3f(0.31,0.76,0.079);
    var color=fxFloor(ro,rd,vec3f(0.156,0.117,0.04),0.341);
    let ground=fxPlane(ro,rd,vec3f(0,1,0),0.001);
    if ground>0.0 {
        let p=ro+rd*ground;
        color*=1.0-0.79*exp(-57.0*dot(p.xz-center.xz,p.xz-center.xz))*(1.0-0.74*lift);
        let old=t-cycle/0.96;
        let centerXZ=vec2f(0.132*cos(old*3.01593),0.064*sin(old*2.21));
        let ring=length(p.xz-centerXZ);
        color+=honey*0.73*fxGlow(ring-0.279*sqrt(cycle),0.006)*(1.0-cycle)*(1.0-cycle);
    }
    let span=fxBall(ro-center,rd,0.343);
    var z=span.x;
    var stop=7.0;
    for(var j=0;j<122 && z<span.y;j++){
        let world=ro+rd*z-center;
        let orient=vec3f(turn*world.xz,world.y).xzy;
        let p=vec3f(tilt*orient.xy,orient.z)*scale;
        let m=rootBody(p,t,cycle);
        if m.x<0.00053 {
            let e=vec2f(0.00066,-0.00066);
            let local=normalize(e.xyy*rootBody(p+e.xyy,t,cycle).x+e.yyx*rootBody(p+e.yyx,t,cycle).x+
                                e.yxy*rootBody(p+e.yxy,t,cycle).x+e.xxx*rootBody(p+e.xxx,t,cycle).x)*scale;
            let unroll=vec3f(transpose(tilt)*local.xy,local.z);
            let n=normalize(vec3f(transpose(turn)*unroll.xz,unroll.y).xzy);
            let light=0.49+0.55*max(0.0,dot(n,normalize(vec3f(-0.55,0.86,0.52))));
            let edge=pow(clamp(1.0+dot(n,rd),0.0,1.0),2.5);
            let cap=smoothstep(0.041,0.102,m.z+0.007*sin(61.0*p.x+24.0*p.z));
            color=mix(vec3f(1.0,0.925,0.79),vec3f(0.72,0.147,0.64),cap)*light;
            color+=0.048*noise3(p*118.0)+honey*0.24*edge;
            if m.y==1.0 && p.z>0.066 {
                let q=vec2f(abs(p.x),p.y);
                let blink=0.15+0.85*smoothstep(0.0,0.063,abs(cycle-0.091));
                let eye=(q-vec2f(0.048,0.013))/vec2f(1.0,1.27*blink);
                let smile=length(vec2f(q.x,(p.y+0.029-17.0*q.x*q.x)*2.43));
                let ink=vec3f(0.096,0.037,0.084);
                color=mix(color,blush,0.72*exp(-2350.0*dot(q-vec2f(0.079,-0.019),q-vec2f(0.079,-0.019))));
                color=mix(ink,color,smoothstep(0.013,0.014,length(eye)));
                color=mix(ink,color,smoothstep(0.018,0.021,smile));
                color+=vec3f(0.98)*exp(-53000.0*dot(eye-vec2f(-0.004,0.005),eye-vec2f(-0.004,0.005)));
            }
            if m.y==2.0 {color=leaf*light+honey*0.315*fxGlow(m.z,0.0021)+leaf*0.28*edge;}
            if m.y==3.0 {color=honey*(light+0.34)+0.48*edge;}
            stop=z;
            break;
        }
        z+=0.48*m.x;
    }
    for(var i=0;i<41;i++){
        let f=f32(i);
        let seed=hash21(vec2f(f,8.69));
        let impactTime=t-cycle/0.96;
        let start=vec3f(0.132*cos(impactTime*3.01593),0.009,0.064*sin(impactTime*2.21));
        let v=fxPolar(f*2.39996)*(0.038+sqrt(cycle)*(0.121+0.192*seed));
        let p=start+vec3f(v,lift*(0.026+0.173*seed)).xzy;
        let d=p-ro;
        if dot(d,rd)>stop {continue;}
        let pulse=1.0-smoothstep(0.18,0.899,cycle);
        color+=mix(leaf,honey,seed)*pulse*fxGlow(fxRay(d,rd),0.0045);
    }
    return color;
}

fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let dx=0.232*(dpdx(rd)+dpdy(rd));
    return 0.5*(sprint(ro,normalize(rd+dx),t)+sprint(ro,normalize(rd-dx),t));
}
