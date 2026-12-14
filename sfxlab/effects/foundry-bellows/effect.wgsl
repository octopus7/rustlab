fn pressure(t:f32)->f32 {
    return 0.5+0.5*cos(4.82*t);
}

fn bellows(p:vec3f,t:f32)->vec2f{
    let u=clamp((-p.x-0.024)/0.28,0.0,1.0);
    let flex=pressure(t);
    let halfGap=0.023+u*(0.029+0.092*flex);
    let radius=0.043+0.125*smoothstep(0.0,0.91,u);
    let v=abs(p.y);
    let mask=length(vec2f(min(0.0,p.x+0.21),p.z))-radius;
    let cap=max(mask,max(v-halfGap-0.016,max(halfGap-0.015-v,p.x+0.016)));
    let pleat=abs(fract((v/halfGap)*3.04+0.4)-0.5);
    let interior=max(mask+0.019+0.04*pleat,max(v-halfGap,p.x+0.025));
    var hit=vec2f(cap,1.0);
    if interior<hit.x {hit=vec2f(interior,0.0);}
    let body=fxRod(p,vec3f(-0.049,0,0),vec3f(0.073,0,0))-0.036;
    let mouth=length(vec2f(p.x-0.067,length(p.yz)-0.039))-0.011;
    let nib=length(vec2f(p.x-0.016,length(p.yz)-0.041))-0.008;
    let neck=min(body,min(mouth,nib));
    if neck<hit.x {hit=vec2f(neck,2.0);}
    let hub=vec2f(p.x+0.206,p.z);
    let rim=length(vec2f(length(hub)-0.068,v-halfGap-0.017))-0.008;
    let badge=max(length(hub)-0.04,abs(v-halfGap-0.014)-0.009);
    let rivet=length(vec2f(mask+0.014,v-halfGap-0.016))-0.004;
    let rail=min(min(rim,badge),max(rivet,p.x+0.032));
    if rail<hit.x {hit=vec2f(rail,2.0);}
    let handle=fxRod(vec3f(p.x,v,p.z),vec3f(-0.331,0.052+0.092*flex,0),
                     vec3f(-0.421,0.061+0.104*flex,0))-0.019;
    if handle<hit.x {hit=vec2f(handle,select(1.0,2.0,p.x< -0.404));}
    return hit;
}

fn trace(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let lift=0.075*sin(2.41*time);
    let pitch=fxRotate(-0.559-lift);
    let pivot=vec3f(-0.018,0.338,0);
    let yaw=fxRotate(-0.621+0.097*cos(time*2.41));
    let origin=yaw*(ro-pivot).xz;
    let dir=yaw*rd.xz;
    let o=vec3f(pitch*vec2f(origin.x,ro.y-pivot.y),origin.y);
    let d=vec3f(pitch*vec2f(dir.x,rd.y),dir.y);
    let bounds=boxRange(o,d,vec3f(-0.452,-0.199,-0.202),vec3f(0.089,0.199,0.202));
    let gold=vec3f(1,0.598,0.113);
    let red=vec3f(1,0.139,0.014);
    let azure=vec3f(0.053,0.49,1.0);
    var col=fxFloor(ro,rd,red*0.19,0.31);
    var t=bounds.x;
    var limit=9.0;
    for(var i=0;i<140 && t<bounds.y;i++){
        let p=o+d*t;
        let h=bellows(p,time);
        if h.x<0.00056 {
            limit=t;
            let e=vec2f(0.00065,-0.00065);
            let n=normalize(e.xyy*bellows(p+e.xyy,time).x+e.yxy*bellows(p+e.yxy,time).x
                           +e.xxx*bellows(p+e.xxx,time).x+e.yyx*bellows(p+e.yyx,time).x);
            let light=0.47+0.41*max(0.0,dot(n,normalize(vec3f(0.52,0.72,0.57))));
            let grain=noise3(181.0*p);
            let fibers=fbm3(p*vec3f(7.0,87.0,56.0));
            col=vec3f(0.61,0.033,0.049)*(0.76+0.53*grain)*light;
            if h.y>0.5 {col=vec3f(0.63,0.286,0.119)*(0.49+1.07*fibers)*light;}
            if h.y>1.5 {col=fxBrass(n,d,gold)+gold*0.16;}
            col+=red*0.29*exp(-abs(p.x+0.011)*9.7);
            break;
        }
        t+=h.x*0.49;
    }
    let ringDomain=boxRange(o,d,vec3f(0.039,-0.256,-0.256),vec3f(0.477,0.256,0.256));
    let len=min(limit,ringDomain.y)-ringDomain.x;
    if len>0.0 {
        let ds=len/83.0;
        var trans=1.0;
        var light=vec3f(0);
        for(var k=0;k<83;k++){
            let p=o+d*(ringDomain.x+(f32(k)+0.5)*ds);
            let s=max(0.0,p.x-0.069);
            let r=length(p.yz);
            let phase=s*5.96-time*4.82/fxTau;
            let f=fract(phase+0.65)-0.5;
            let noise=fbm3(vec3f(p.x-time*0.26,p.yz)*31.1)-0.5;
            let circle=length(vec2f(f/5.96,r-0.026-0.36*s));
            let ring=0.022-circle+0.027*noise;
            let tip=0.043-length(vec2f(s*0.71,r))+0.037*noise;
            let gas=max(tip,ring);
            let fade=smoothstep(0.046,0.079,p.x)*(1.0-smoothstep(0.304,0.427,p.x));
            let density=smoothstep(-0.022,0.017,gas)*fade;
            let opacity=1.0-exp(-ds*density*37.0);
            let c=mix(azure,gold,smoothstep(0.027,0.311,s));
            light+=trans*opacity*(c*1.13+vec3f(0.65)*smoothstep(0.009,0.033,gas));
            trans*=1.0-opacity;
        }
        col=col*trans+light;
    }
    for(var i=0;i<70;i++){
        let f=f32(i);
        let age=fract(0.77*time+f*0.61803);
        let q=fxPolar(f*2.241+age*4.1+hash21(vec2f(f,1.39)))*(0.046+age*0.146);
        let h=vec3f(0.083+0.313*age,q)-o;
        if dot(h,d)<limit {
            col+=mix(azure,gold,age)*fxStar(h,d,0.0019)*sin(3.14*age);
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (trace(ro, normalize(rd + offset), time)
                + trace(ro, normalize(rd - offset), time));
}
