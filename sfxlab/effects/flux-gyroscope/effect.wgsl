// Three frames, each pivoting on the previous one's local axis.
fn localGimbal(p:vec3f,t:f32,layer:i32) -> vec3f {
    let xz=fxRotate(t*0.71-0.41)*p.xz;
    let q=vec3f(xz.x,p.y,xz.y);
    let a=vec3f(q.x,fxRotate(t*1.38)*q.yz);
    if layer==0 {return a;}
    let b=vec3f(fxRotate(-t*1.97+1.36)*a.xy,a.z);
    if layer==1 {return b;}
    return vec3f(b.x,fxRotate(2.71*t)*b.yz);
}

fn gimbal(p:vec3f,t:f32)->vec3f {
    var hit=vec3f(length(p)-0.092,4,-1);
    for(var i=0;i<3;i++){
        let q=localGimbal(p,t,i);
        let f=f32(i);
        let r=0.329-f*0.078;
        let radius=length(q.xz);
        let ring=max(abs(radius-r)-0.011,abs(q.y)-0.020)-0.004;
        let axis=select(q.xzy,q.zxy,i==0);
        let axle=fxRod(abs(axis),vec3f(r-0.085,0,0),vec3f(r+0.017,0,0))-0.012;
        let edge=length(vec2f(radius-r,abs(q.y)-0.021))-0.005;
        let bearing=length(vec3f(abs(axis.x)-r,axis.yz))-0.035;
        let housing=min(min(edge,bearing),axle);
        let cap=length(vec3f(abs(axis.x)-r-0.027,axis.yz))-0.018;
        let strip=length(vec2f(radius-r-0.015,q.y))-0.0035;
        if ring<hit.x {hit=vec3f(ring,1,f);}
        if housing<hit.x {hit=vec3f(housing,2,f);}
        let emit=min(cap,strip);
        if emit<hit.x {hit=vec3f(emit,3,f);}
    }
    return hit;
}

fn shade(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let o=ro-fxCenter;
    let edge=fxBall(o,rd,0.39);
    let aether=vec3f(0.12,0.71,1);
    let surge=pow(0.5+0.5*sin(time*3.4+0.96),4.0);
    var col=fxFloor(ro,rd,aether*(0.10+0.11*surge),0.35);
    var solid=10.0;
    var t=edge.x;
    var pulseLight=0.0;
    for(var i=0;i<99 && t<edge.y;i++) {
        let p=o+rd*t;
        let obj=gimbal(p,time);
        if obj.x<0.00065 {
            let e=vec2f(0.00085,-0.00085);
            let n=normalize(e.xyy*gimbal(p+e.xyy,time).x+e.yxy*gimbal(p+e.yxy,time).x
                     +e.yyx*gimbal(p+e.yyx,time).x+e.xxx*gimbal(p+e.xxx,time).x);
            let light=0.33+0.64*max(0.0,dot(n,normalize(vec3f(-0.71,0.72,0.45))));
            let hue=mix(aether,vec3f(0.91,0.23,0.04),obj.z*0.5);
            let material=select(vec3f(0.091,0.20,0.33),vec3f(0.96,0.56,0.206),obj.y==2);
            col=fxBrass(n,rd,material)*(0.49+light*0.62);
            col+=aether*(0.16+0.28*surge)*max(dot(n,-normalize(p)),0.0);
            if obj.y==1.0 {
                let q=localGimbal(p,time,i32(obj.z));
                let mark=fxFold(q.xz,48.0);
                let grooves=abs(abs(mark.y)-0.004)+max(0.0,abs(q.y)-0.013);
                col+=hue*fxGlow(grooves,0.0012)*(0.35+0.21*sin(mark.z*0.5236+time*6));
            }
            if obj.y==3.0 {col=hue*(0.7+0.31*surge+0.35*abs(dot(n,rd)));}
            if obj.y==4.0 {
                let cloud=fbm3(p*26.0-vec3f(0,t,time*1.1));
                let crack=fxGlow(cloud-0.49,0.027);
                col=aether*(0.11+0.78*crack+0.46*cloud)+vec3f(0.9)*pow(1.0-abs(dot(n,rd)),2);
            }
            solid=t;
            break;
        }
        let step=0.91*obj.x;
        pulseLight+=exp(-51.0*obj.x)*step*1.55;
        t+=step;
    }
    col+=pulseLight*aether;
    // Assemble each coil in the ring's local space. The ray undergoes the
    // same transform as the frame to keep the discharge on the metal.
    for(var k=0;k<3;k++){
        let view=localGimbal(o,time,k);
        let look=localGimbal(rd,time,k);
        let radius=0.329-0.078*f32(k);
        let axis=vec3f(radius*cos(time*3),0,radius*sin(time*3));
        let hue=mix(aether,vec3f(1.0,0.31,0.08),0.5*f32(k));
        let band=fxPlane(view,look,vec3f(0,1,0),0);
        if band>0.0 && band<solid {
            let p=(view+band*look).xz;
            let r=length(p);
            let a=atan2(p.y,p.x);
            let trail=exp(-3.5*fract((3.0*time-a)/fxTau));
            col+=hue*fxGlow(r-radius-0.038,0.0038)*trail;
        }
        if dot(axis-view,look)<solid+0.026 {col+=hue*fxStar(axis-view,look,0.009);}
        var prev=axis;
        var vein=0.0;
        for(var j=1;j<=12;j++){
            let h=f32(j)/12.0;
            let u=vec3f(f32(k),f32(j),time*12);
            let noise=vec3f(noise3(u),noise3(u+3.7),noise3(u-4.1))-0.5;
            let point=mix(axis,vec3f(0),0.83*h)+noise*0.078*sin(h*3.14159);
            let bolt=fxTrail(view,look,prev,point);
            if bolt.z<solid {vein=max(vein,fxGlow(bolt.x,0.002));}
            prev=point;
        }
        col+=hue*vein*(0.33+0.94*surge);
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
