fn unite(a: vec2f, b: vec2f) -> vec2f {
    return select(a,b,b.x<a.x);
}

fn smoothMin(a: f32, b: f32, k: f32) -> f32 {
    let u=max(k-abs(a-b),0.0)/k;
    return min(a,b)-0.25*u*u*k;
}

// A ring of inward-facing fangs. Coordinates are measured down the axis
// of each tooth so the point can swing forward as the creature bites.
fn teeth(q: vec3f, radius: f32, z: f32, count: f32, size: f32, arc: f32) -> f32 {
    let fold=fxFold(q.xy,count);
    let s=fxRotate(-arc)*vec2f(radius-fold.x,q.z-z);
    let u=s.x/size;
    let thickness=size*(0.22-0.217*u);
    let profile=length(vec2f(fold.y,s.y+size*0.23*u*u))-thickness;
    return max(profile,-s.x)*0.68;
}

fn hunger(p: vec3f, bite: f32, time: f32) -> vec2f {
    let r=length(p.xy);
    let z=p.z;
    let angle=atan2(p.y,p.x);
    let q=fxRotate(-time*0.64)*p.xy;
    let spiral=sin(angle*8.0+time*2.48-12.0*z);
    let radius=0.222+0.032*bite;
    let h=clamp((z+0.201)*4.7,0.0,1.0);
    let neck=length(vec2f(r,(z+0.048)*1.26))-radius+0.008*spiral;
    let cave=r-(0.043+0.173*h+0.018*bite+0.007*sin(z*161.0));
    let body=max(max(neck,-cave*0.65),z-0.04);
    let iris=length(vec2f(r-radius+0.016,z-0.031))-0.052;
    var hit=vec2f(smoothMin(body,iris,0.029)*0.62,1);
    let tongue=length((p+vec3f(0,0,0.183))*vec3f(0.97,0.97,1.28))-0.084;
    hit=unite(hit,vec2f(tongue*0.75,4));
    let outer=teeth(p,radius-0.024,0.062,17.0,0.114,0.36+0.92*bite);
    let inner=teeth(vec3f(q,z),radius-0.066,-0.017,22.0,0.078,0.31+0.63*bite);
    hit=unite(hit,vec2f(min(inner,outer),2));
    // Tapering horns bend at different rates around the aperture.
    let fold=fxFold(fxRotate(0.29)*p.xy,11);
    let u=clamp((fold.x-radius+0.018)/0.145,0,1);
    let swing=sin(3.17*time+fold.z*2.47);
    let center=0.013-0.14*u+0.138*swing*u*u;
    let barb=length(vec2f(fold.y-0.041*u,0.67*(z-center)))-0.046*(1.0-u);
    let horn=max(barb,abs(fold.x-radius-0.054)-0.071);
    hit=unite(hit,vec2f(horn*0.52,3));
    let spike=fxFold(fxRotate(0.19)*p.xy,11);
    let pupil=length(vec3f(spike.x-radius-0.008,spike.y,z-0.078))-0.016;
    return unite(hit,vec2f(pupil,5));
}

fn swallow(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let pitch=0.59+0.18*sin(time*1.47);
    let yaw=0.61*sin(1.13*time-1.74);
    let f=vec3f(sin(yaw),0,cos(yaw));
    let y=vec3f(0,1,0);
    let basis=mat3x3f(cross(y,f),y*cos(pitch)-f*sin(pitch),y*sin(pitch)+f*cos(pitch));
    let center=vec3f(0,0.336+0.029*sin(2.16*time),0);
    let o=(ro-center)*basis;
    let d=rd*basis;
    let bite=0.5+0.5*cos(3.1*time-0.47);
    let iris=vec3f(1.16,0.079,0.38);
    let teal=vec3f(0.053,0.74,0.84);
    let dark=vec3f(0.21,0.053,0.43);
    var color=fxFloor(ro,rd,dark*0.53,0.343);
    let box=fxBall(o,d,0.477);
    var t=box.x;
    var depth=9.0;
    for(var k=0;k<155 && t<box.y;k++){
        let p=o+t*d;
        let h=hunger(p,bite,time);
        if h.x<0.00052 {
            depth=t;
            let e=vec2f(0.00063,-0.00063);
            let n=normalize(e.xyy*hunger(p+e.xyy,bite,time).x+e.yyx*hunger(p+e.yyx,bite,time).x
                +e.yxy*hunger(p+e.yxy,bite,time).x+e.xxx*hunger(p+e.xxx,bite,time).x);
            let lit=max(0.0,dot(n,normalize(vec3f(-0.52,0.68,0.71))));
            let rim=pow(clamp(1.0+dot(d,n),0,1),2.23);
            let wet=pow(max(0.0,dot(reflect(d,n),normalize(vec3f(0.34,-0.28,0.91)))),14.0);
            let r=length(p.xy);
            let grain=fbm3(p*36.0);
            let vein=fxGlow(grain-0.52,0.029);
            let base=mix(vec3f(0.036,0.011,0.061),dark,grain);
            color=base*(0.34+0.92*lit)+teal*(0.34*rim+0.27*wet);
            color+=iris*(0.057+0.43*vein+0.62*wet)*smoothstep(0.29,0.35,0.526-r);
            if h.y==2.0 {
                color=vec3f(0.97,0.856,0.65)*(0.17+0.76*lit)+teal*rim*0.57;
                color+=iris*0.41*smoothstep(0.093,0.24,r);
            }
            if h.y==3.0 {
                color+=teal*(0.33+0.27*vein+0.41*rim)*smoothstep(0.22,0.38,r);
            }
            if h.y==4.0 {
                let pulse=sin(119.0*r-time*6.89);
                let slit=length(p.xy*vec2f(2.9,1.0));
                color=iris*(0.71+0.32*pulse+0.43*wet)*smoothstep(0.026,0.036,slit);
                color+=vec3f(1,0.63,0.32)*fxGlow(slit-0.037,0.004);
                color+=fxGlow(length(p.xy-vec2f(-0.014,0.019)),0.0055)*vec3f(1.12,0.94,0.82);
            }
            if h.y==5.0 {color=teal*(0.33+1.03*rim+0.53*lit)+vec3f(1.0,0.92,0.76)*wet;}
            break;
        }
        t+=h.x*0.84;
    }
    for(var k=0;k<11;k++){
        let a=f32(k)*fxTau/11.0-0.19;
        let v=vec3f(fxPolar(a)*(0.23+0.032*bite),0.078)-o;
        if dot(v,d)<depth+0.023 {color+=teal*0.58*fxStar(v,d,0.0042);}
    }
    // Vapour collects in the lee of the horns and is drawn in through the rim.
    let extent=min(box.y,depth)-box.x;
    if extent>0 {
        let ds=extent/49.0;
        for(var k=0;k<49;k++){
            let p=o+d*(box.x+(f32(k)+0.5)*ds);
            let r=length(p.xy);
            if r<0.229 || p.z>0.19 { continue; }
            let swirl=fxRotate(time*1.53+r*8.0)*p.xy;
            let wind=vec3f(swirl*9.0,p.z*4.78+time*2.9);
            let q=fbm3(wind);
            let fade=(1.0-smoothstep(0.31,0.46,length(p)))*smoothstep(0.226,0.307,r);
            color+=ds*fade*mix(dark,teal,q*q)*smoothstep(0.37,0.84,q)*3.22;
        }
    }
    // Ash is pulled inward along a widening helix.
    for(var i=0;i<89;i++){
        let id=f32(i);
        let u=fract(time*0.47+id*0.618);
        let angle=1.96*id+3.97*u*u;
        let r=(0.217+0.19*hash21(vec2f(id,2.37)))*(1.0-u*u);
        let p=vec3f(fxPolar(angle)*r,0.138+0.09*sin(2.87*id)-0.28*u*u*u);
        let delta=p-o;
        if dot(delta,d)<depth {
            color+=mix(teal,iris,u)*fxGlow(fxRay(delta,d),0.0026)*sin(3.14159*u);
        }
    }
    return color;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let e=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(swallow(ro,normalize(rd+e),time)+swallow(ro,normalize(rd-e),time));
}
