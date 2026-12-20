fn tunnelFrame(p:vec3f) -> vec2f {
    let q=vec3f(abs(p.x),p.yz);
    let rim=length(vec2f(length(q.xy-vec2f(0.139,0))-0.113,q.z))-0.008;
    let bridge=max(max(length(vec2f(length(vec2f(q.x,p.y+0.028))-0.045,p.z))-0.006,q.x-0.032),-p.y-0.009);
    let pin=length(q-vec3f(0.251,0.017,0))-0.019;
    let temple=fxRod(q,vec3f(0.253,0.017,0),vec3f(0.231,0.017,-0.249))-0.008;
    let tip=fxRod(q,vec3f(0.231,0.017,-0.249),vec3f(0.221,-0.061,-0.291))-0.012;
    let gold=min(min(rim,bridge),min(pin,temple));
    return vec2f(min(gold,tip),select(0.0,1.0,tip<gold));
}

fn tunnelRay(ro0:vec3f,rd0:vec3f,t: f32) -> vec3f {
    let turn=fxRotate(0.66*sin(1.41*t-2.62));
    let tilt=fxRotate(0.17*sin(2.1*t));
    let o=ro0-vec3f(0,0.331+0.023*sin(2.83*t),0.061);
    let local=vec3f(turn*o.xz,o.y).xzy;
    let axis=vec3f(turn*rd0.xz,rd0.y).xzy;
    let ro=vec3f(tilt*local.xy,local.z)/1.139;
    let rd=vec3f(tilt*axis.xy,axis.z);
    let dark=vec3f(0.431,0.143,0.889);
    let aqua=vec3f(0.083,0.859,1.193);
    let narrow=0.5+0.5*sin(t*2.73-0.61);
    var rgb=fxFloor(ro0,rd0,dark*0.153,0.246);
    var block=8.0;
    let span=boxRange(ro,rd,vec3f(-0.28,-0.147,-0.31),vec3f(0.28,0.147,0.032));
    var d=span.x;
    for(var j=0;j<54;j++){
        if d>span.y {break;}
        let p=ro+rd*d;
        let shape=tunnelFrame(p);
        if shape.x<0.00038 {
            let e=vec2f(0.00048,0);
            let n=normalize(vec3f(tunnelFrame(p+e.xyy).x,tunnelFrame(p+e.yxy).x,tunnelFrame(p+e.yyx).x)-shape.x);
            rgb=fxBrass(n,rd,vec3f(1.4,0.689,0.179));
            if shape.y>0.5 {rgb*=vec3f(0.37,0.12,0.18);}
            block=d;
            break;
        }
        d+=shape.x*0.87;
    }
    for(var j=0;j<2;j++){
        let s=select(-1.0,1.0,j==1);
        let center=vec3f(s*0.139,0,0);
        let scale=vec3f(0.113,0.113,0.018);
        let o1=(ro-center)/scale;
        let d1=rd/scale;
        let lens=fxBall(o1,normalize(d1),1.0);
        if lens.x<lens.y && lens.x/length(d1)<block {
            let p=ro+rd*lens.x/length(d1)-center;
            let n=normalize(p/(scale*scale));
            let q=fxRotate(t*s*0.87)*p.xy;
            let r=length(q);
            let size=0.017+0.073*narrow;
            let a=atan2(q.y,q.x);
            let lattice=cos(11.0*a+32.0*r);
            let speck=noise3(vec3f(q*56.0,t));
            let darken=smoothstep(size-0.013,size+0.007,r+0.007*lattice);
            let iris=aqua*(0.19+0.37*speck+0.18*lattice);
            let cloud=dark*(0.056+0.38*speck);
            rgb=mix(iris,cloud,darken);
            rgb+=aqua*fxGlow(r-size+0.003*lattice,0.0024);
            rgb+=vec3f(0.84,0.78,1.14)*fxGlow(r,0.0081);
            rgb+=0.17*fxBrass(n,rd,vec3f(0.381,0.31,0.89));
        }
        let start=center+vec3f(0,0,0.016);
        let end=start+vec3f(0,0,0.207+0.081*narrow);
        let beam=fxTrail(ro,rd,start,end);
        if beam.z<block {
            rgb+=aqua*fxGlow(beam.x,0.0024+0.019*narrow)*(1.0-beam.y)*0.43;
        }
    }
    for(var i=0;i<33;i++){
        let f=f32(i);
        let s=select(-1.0,1.0,i%2==1);
        let age=fract(0.72*t+hash21(vec2f(f,58)));
        let a=f*2.39+age*3.9;
        let origin=vec3f(0.139*s,0,0);
        let offset=vec3f(fxPolar(a)*(0.184-0.142*age),0.11*(1.0-age));
        let pos=origin+offset;
        if dot(pos-ro,rd)<block {
            rgb+=mix(dark,aqua,age)*fxStar(pos-ro,rd,0.0021)*sin(3.14159*age)*(1.11-0.7*narrow);
        }
    }
    let flare=vec3f(-0.205,0.092,0.007);
    if dot(flare-ro,rd)<block+0.021 {rgb+=vec3f(1.53,0.93,0.278)*fxStar(flare-ro,rd,0.006);}
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (tunnelRay(ro, normalize(rd + diagonal), time)
                + tunnelRay(ro, normalize(rd - diagonal), time));
}
