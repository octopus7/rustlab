const ochre=vec3f(0.89,0.41,0.09);
const dye=vec3f(0.055,0.54,0.52);
const sky=vec3f(0.21,0.89,1);

fn carving(p:vec3f,t:f32)->vec4f {
    let index=clamp(round((p.y-0.329)/(0.197+0.014*sin(3.3*t))),-1.0,1.0);
    let tilt=0.33*sin(t*2.6-index*1.6)+0.113*index;
    let q=fxFold(fxRotate(tilt)*p.zx,3.0);
    return vec4f(q.y,p.y-0.329-index*(0.197+0.014*sin(3.3*t)),q.x,index);
}

fn idol(p:vec3f,t:f32)->vec2f {
    let frame=carving(p,t);
    let q=vec3f(abs(frame.x),frame.y,frame.z);
    let r=length(p.xz);
    let rim=length(vec2f(r-0.117,abs(q.y)-0.073))-0.0084;
    let trunk=max(r-0.122,abs(q.y)-0.077);
    let mask=fxBox(q-vec3f(0,0,0.095),vec3f(0.088,0.048,0.014))-0.019;
    var hit=vec2f(min(mask,trunk),1);
    let nose=0.79*(dot(abs(q-vec3f(0,0.003,0.131)),vec3f(0.83,0.44,0.81))-0.025);
    let brow=fxRod(q,vec3f(0.017,0.021,0.134),vec3f(0.079,0.05,0.121))-0.011;
    let eye=length(vec3f((q.x-0.052)*0.73,q.y-0.011,q.z-0.131))-0.017;
    let temple=length(vec3f(q.x-0.093,q.y-0.003,q.z-0.104))-0.023;
    let lip=fxBox(q-vec3f(0,-0.042,0.128),vec3f(0.049,0.006,0.003))-0.009;
    let tooth=fxBox(q-vec3f(0.014+0.027*clamp(round((q.x-0.014)/0.027),0.0,1.0),-0.042,0.139),
                    vec3f(0.011,0.008,0.004))-0.0018;
    let plated=min(rim,min(temple,brow));
    if plated<hit.x {hit=vec2f(plated,2);}
    if min(lip,nose)<hit.x {hit=vec2f(min(lip,nose),3);}
    if eye<hit.x {hit=vec2f(eye,4);}
    if tooth<hit.x {hit=vec2f(tooth,5);}
    let cap=length(vec2f(r-0.071,abs(q.y)-0.079))-0.009;
    if cap<hit.x {hit=vec2f(cap,2);}
    return hit;
}

fn rite(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let spin=fxRotate(0.24*cos(1.14*t));
    let a=spin*ro.xz;
    let b=spin*rd.xz;
    let o=vec3f(a.x,ro.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    var col=fxFloor(ro,rd,vec3f(0.049,0.181,0.169),0.32);
    let span=boxRange(o,d,vec3f(-0.193,0.02,-0.193),vec3f(0.193,0.635,0.193));
    var depth=9.0;
    var z=span.x;
    for(var i=0;i<89 && z<span.y;i++){
        let p=o+d*z;
        let hit=idol(p,t);
        if hit.x<0.0004 {
            let e=vec2f(0.00046,-0.00046);
            let n=normalize(e.xyy*idol(p+e.xyy,t).x+e.yyx*idol(p+e.yyx,t).x
                           +e.yxy*idol(p+e.yxy,t).x+e.xxx*idol(p+e.xxx,t).x);
            let q=carving(p,t);
            let charge=0.5+0.5*cos(t*4.1-q.w*2.094);
            let wood=fbm3(p*vec3f(81.0,11.0,81.0));
            let grain=0.57+0.31*cos(17.4*wood)+0.33*wood;
            let pigment=mix(vec3f(0.51,0.17,0.071),dye,0.5+0.5*q.w);
            col=pigment*grain*(0.71+0.31*n.y+0.23*n.z);
            let stripe=abs(abs(q.x)-0.071-0.31*q.y);
            col+=ochre*fxGlow(stripe,0.0031);
            if hit.y==2.0 {col=fxBrass(n,d,ochre)+ochre*0.18;}
            if hit.y==3.0 {col=fxBrass(n,d,vec3f(0.61,0.073,0.037));}
            if hit.y==4.0 {
                let pupil=abs(abs(q.x)-0.052);
                col=sky*(0.44+charge*1.3)*(0.24+0.76*smoothstep(0.002,0.0064,pupil));
            }
            if hit.y==5.0 {col=vec3f(0.94,0.79,0.58)*(0.78+0.21*n.y);}
            col+=sky*charge*0.207*exp(-122.0*abs(abs(q.y)-0.079));
            depth=z;
            break;
        }
        z+=hit.x*0.76;
    }
    for(var i=0;i<2;i++) {
        let side=2.0*f32(i)-1.0;
        let start=vec3f(0.102*side,0.113,0.079);
        var prior=start;
        var dist=1.0;
        for(var j=1;j<=47;j++){
            let h=f32(j)/47.0;
            let m=vec3f(f32(j),t*7.4,side*3.7);
            let jitter=vec3f(noise3(m),noise3(m.zxy+4.13),noise3(m.yzx+2.33))-0.5;
            let point=start+vec3f(0,0.424*h,0)
                +sin(h*3.14159)*(vec3f(side*0.174,0,0.089*sin(t*3.3+side))+0.081*jitter);
            let s=fxTrail(o,d,prior,point);
            if s.z<depth {dist=min(dist,s.x);}
            prior=point;
        }
        let pulse=0.66+0.34*sin(t*5.31+side*1.57);
        col+=pulse*(sky*fxGlow(dist,0.0071)+vec3f(1)*fxGlow(dist,0.0022));
    }
    for(var i=0;i<4;i++){
        let k=f32(i)-1.5;
        let y=0.329+k*(0.197+0.014*sin(3.3*t));
        var prior=vec3f(0.161,y,0);
        var dist=1.0;
        for(var j=1;j<=52;j++){
            let angle=f32(j)*fxTau/52.0;
            let q=vec3f(0.161*cos(angle),y,0.161*sin(angle));
            let arc=fxTrail(o,d,prior,q);
            if arc.z<depth {dist=min(dist,arc.x);}
            prior=q;
        }
        let pulse=0.5+0.5*cos(k*2.17-t*4.11);
        col+=mix(dye,sky,pulse)*fxGlow(dist,0.00185)*(0.49+0.42*pulse);
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let r=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(rite(ro,normalize(rd+r),time)+rite(ro,normalize(rd-r),time));
}
