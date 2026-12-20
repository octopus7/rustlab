fn acid(p: vec3f,t: f32) -> vec2f {
    let y=p.y;
    let r=length(p.xz);
    let a=atan2(p.z,p.x);
    let twist=t*0.54+0.71*sin(t*1.3)*y*4.0;
    let wave=0.009*cos(4.33*t+4.0*a);
    let z=abs(y+wave)-0.256;
    let rim=length(vec2f(r-0.244,z))-0.015;
    let h=0.223+0.048*cos(2.13*t+5.4*y);
    let radius=mix(h,0.244,smoothstep(0.159,0.246,abs(y)));
    let theta=fxFold(fxRotate(twist)*p.xz,7.0);
    let water=0.5+0.5*cos(26.0*y+5.1*t+theta.z*4.0);
    let width=0.005+0.008*water+0.011*pow(water,8.0);
    let column=max(length(theta.xy-vec2f(radius,0))-width,z);
    let edge=fxFold(fxRotate(-twist)*p.xz,7.0);
    let coil=max(length(edge.xy-vec2f(radius+0.017,0))-0.005,z);
    let volume=min(min(column,coil),rim);
    let heartbeat=0.5+0.5*sin(t*5.9);
    let heartP=p+vec3f(0.0,0.054-0.24*sqrt(abs(p.x)+0.00003),0.0);
    let heart=length(heartP*vec3f(0.972,1.0,1.17))-0.136-0.018*heartbeat;
    let base=length(vec2f(r-0.226,y+0.253))-0.007;
    let wall=min(volume,base);
    return select(vec2f(wall,0),vec2f(heart,1),heart<wall);
}

fn prison(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let o=ro-vec3f(0,0.309+0.018*sin(1.73*t),0);
    let jade=vec3f(0.061,0.91,0.52);
    let lime=vec3f(0.62,1.0,0.063);
    let pink=vec3f(0.99,0.059,0.491);
    var c=fxFloor(ro,rd,jade*0.19,0.326);
    let range=boxRange(o,rd,vec3f(-0.382,-0.342,-0.382),vec3f(0.382,0.342,0.382));
    var depth=range.x;
    var cut=7.0;
    var halo=0.0;
    for(var i=0;i<147 && depth<range.y;i++) {
        let p=o+rd*depth;
        let h=acid(p,t);
        halo=max(halo,0.15*exp(-59.0*abs(h.x)));
        if h.x<0.00039 {
            cut=depth;
            let e=vec2f(0.00071,-0.00071);
            let n=normalize(e.xyy*acid(p+e.xyy,t).x+e.yyx*acid(p+e.yyx,t).x
                            +e.yxy*acid(p+e.yxy,t).x+e.xxx*acid(p+e.xxx,t).x);
            let edge=pow(1.0-clamp(-dot(n,rd),0.0,1.0),2.21);
            if h.y<0.5 {
                let tint=mix(jade,lime,0.5+0.5*sin(14.0*p.y+t*4.71));
                c=fxBrass(n,rd,tint)*0.61+tint*(0.42+0.44*edge)+vec3f(0.47,0.71,0.49)*edge;
            } else {
                let veins=fxGlow(fbm3(p*21.0+vec3f(0,1.34*t,0))-0.46,0.008);
                c=fxBrass(n,rd,pink)*0.44+pink*(0.231+0.61*edge+veins*0.38);
            }
            break;
        }
        depth+=h.x*0.437;
    }
    c+=jade*halo;
    for(var i=0;i<53;i++){
        let f=f32(i);
        let seed=hash21(vec2f(f*7.67,3.22));
        let age=fract(f*0.613+0.73*t);
        let side=fxPolar(f*3.724+t*0.54)*(0.223+0.083*seed);
        let q=vec3f(side.x,0.257-age*0.512,side.y);
        let delta=q-o;
        if dot(delta,rd)>cut {continue;}
        let fade=sin(age*3.14159);
        let trail=fxTrail(o,rd,q,q+vec3f(0,0.019+0.028*seed,0));
        let tint=mix(jade,lime,seed);
        c+=tint*fxGlow(trail.x,0.0014)*(1.0-trail.y)*fade*0.81;
        c+=tint*fxGlow(fxRay(delta,rd)-seed*0.0048,0.0018)*fade;
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.236;
    return 0.5*(prison(ro,normalize(rd+delta),time)+prison(ro,normalize(rd-delta),time));
}
