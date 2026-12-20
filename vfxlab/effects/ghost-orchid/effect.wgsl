// Separate, curled lobes, sepals and the lower lip. The deformation is
// evaluated in the same coordinates as the veins, so they flutter together.
fn petal(p: vec3f, angle: f32, tilt: f32, size: vec2f) -> vec4f {
    let u=fxRotate(-angle)*vec2f(abs(p.x),p.y);
    let v=fxRotate(-tilt)*vec2f(u.x,p.z);
    let l=v.x/size.x;
    let q=(u.y+0.021*l*l)/size.y;
    let wave=sin(10.0*q+3.1*l);
    let height=v.y-0.031*q*q-0.013*l*wave+0.072*l*l;
    let shell=abs(height)-0.0038;
    let boundary=length(vec2f(2.0*l-1.0,q*(1.71-0.97*l)))-1.0;
    return vec4f(max(shell,boundary*0.046),l,q,boundary);
}

fn ghost(p: vec3f, cycle: f32) -> vec4f {
    let flight=0.18+0.41*cycle;
    let upper=petal(p,0.27,flight,vec2f(0.341,0.128));
    let lower=petal(p+vec3f(0,0,0.036),-0.69,0.31*cycle,vec2f(0.282,0.085));
    let crown=petal(p+vec3f(0,0,0.055),1.43,0.14+0.27*cycle,vec2f(0.228,0.079));
    let lip=petal(p-vec3f(0,-0.006,0.027),-1.31,0.96+0.23*cycle,vec2f(0.194,0.066));
    var surface=vec4f(upper.x,1.0,upper.zw);
    if lower.x<surface.x {surface=vec4f(lower.x,2.0,lower.zw);}
    if crown.x<surface.x {surface=vec4f(crown.x,3.0,crown.zw);}
    if lip.x<surface.x {surface=vec4f(lip.x,4.0,lip.zw);}
    let fleck=vec3f(abs(p.x)-0.016,p.y+0.015,p.z-0.085);
    let pollen=length(fleck*vec3f(1.04,0.81,1.14))-0.020;
    let column=fxRod(p,vec3f(0,0,-0.05),vec3f(0,-0.026,0.084))-0.022;
    if min(pollen,column)<surface.x {surface=vec4f(min(pollen,column),5.0,0,0);}
    return surface;
}

fn orchid(ro: vec3f,rd: vec3f,t:f32) -> vec3f {
    let center=vec3f(0,0.419+0.033*cos(1.73*t),0.0);
    let turn=fxRotate(0.27*cos(t*1.17)+0.17);
    let lean=fxRotate(0.18+0.126*sin(t*2.42));
    let h=turn*(ro-center).xz;
    let k=turn*rd.xz;
    let o=vec3f(h.x,lean*vec2f(ro.y-center.y,h.y));
    let d=vec3f(k.x,lean*vec2f(rd.y,k.y));
    let cycle=0.5+0.5*sin(t*2.42);
    var color=fxFloor(ro,rd,vec3f(0.06,0.08,0.17),0.27);
    let bounds=fxBall(o,d,0.55);
    var z=bounds.x;
    var limit=3.5;
    var scatter=0.0;
    for(var i=0; i<100 && z<bounds.y; i++){
        let p=o+d*z;
        let m=ghost(p,cycle);
        if m.x<0.00038 {
            let e=vec2f(0.00064,-0.00064);
            let n=normalize(e.xyy*ghost(p+e.xyy,cycle).x + e.yyx*ghost(p+e.yyx,cycle).x
                +e.yxy*ghost(p+e.yxy,cycle).x + e.xxx*ghost(p+e.xxx,cycle).x);
            let v=pow(0.5+0.5*sin(51.0*m.z+0.67*sin(1.3*m.z)),13.0);
            let light=0.48+0.38*max(dot(n,normalize(vec3f(-0.51,0.61,0.93))),0.0);
            let edge=fxGlow(m.w,0.034);
            let radiance=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let daylight=vec3f(0.59,0.96,1.0);
            var tint=mix(vec3f(0.37,0.094,0.61),daylight,smoothstep(0.043,0.26,length(p)));
            if m.y==4.0 {
                tint=mix(vec3f(0.8,0.064,0.39),vec3f(1.0,0.47,0.76),abs(m.z));
            }
            color=tint*(light+0.28*v+0.052*noise3(p*310.0))+daylight*(0.48*edge+0.25*radiance);
            color+=vec3f(0.46,0.18,0.66)*fxGlow(length(p)-0.32*fract(t*0.42),0.014)*v;
            if m.y==4.0 {
                let spot=noise3(p*130.0);
                color*=1.0-0.61*smoothstep(0.64,0.82,spot)*smoothstep(-0.126,-0.062,p.y);
            }
            if m.y>4.5 {
                color=vec3f(1.0,0.61,0.17)*(0.66+0.50*noise3(p*159.0)+0.27*cycle)+vec3f(0.50,0.32,0.025)*radiance;
            }
            limit=z; break;
        }
        scatter+=exp(-m.x*85.0)*m.x*1.96*(1.0-smoothstep(0.327,0.5,length(p)));
        z+=0.61*m.x;
    }
    color+=vec3f(0.14,0.54,0.94)*scatter;
    color+=vec3f(0.67,0.33,0.097)*fxGlow(fxRay(o-vec3f(0,-0.026,0.084),d),0.032);
    // Root streamers are finite world-space filaments with travelling light.
    for (var j=0; j<12; j++){
        let f=f32(j);
        let a=f*2.40;
        var u=vec3f(0,0,-0.05);
        for (var i=1;i<=15;i++){
            let l=f32(i)/15.0;
            let radial=fxPolar(a+2.7*l-t*0.39)*(0.113+0.054*sin(t+a+l*4.5))*l;
            let next=vec3f(radial.x,-(0.237+0.145*hash21(vec2f(f,0)))*l,radial.y-0.05-0.12*l);
            let cord=fxTrail(o,d,u,next);
            u=next;
            if cord.z>limit || cord.x>0.042 {continue;}
            let pulse=pow(0.5+0.5*sin(8.3*l-t*5.2+a),4.0);
            color+=vec3f(0.16,0.74,1.0)*(0.22+pulse*0.7)*fxGlow(cord.x,0.0016);
        }
        if dot(u-o,d)<limit {
            color+=vec3f(0.62,0.69,1.0)*fxStar(u-o,d,0.0028);
        }
    }
    for(var i=0;i<36;i++){
        let f=f32(i);
        let age=fract(t*0.23+0.618*f);
        let radial=fxPolar(f*4.71+age)*0.26*sin(age*2.8);
        let delta=vec3f(radial.x,-0.12+0.40*age,radial.y+0.083)-o;
        if dot(delta,d)<limit {
            color+=vec3f(0.87,0.62,0.96)*sin(age*3.14159)*fxStar(delta,d,0.0018);
        }
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let jitter=(dpdx(rd)+dpdy(rd))*0.25;
    return 0.5*(orchid(ro,normalize(rd+jitter),time)+orchid(ro,normalize(rd-jitter),time));
}
