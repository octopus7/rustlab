// A logarithmic spiral sweeps a ridged, gradually flaring tube.
// Separate the shell's outer enamel and dark nacre lining at the opening.
fn conch(p: vec3f) -> vec3f {
    let angle=atan2(p.y,p.x);
    var result=vec3f(1.0,0.0,0.0);
    for(var i=0;i<3;i++){
        let u=angle+3.14159265+f32(i)*fxTau;
        let end=15.60;
        let a=clamp(u,0.0,end);
        let body=0.015*exp(0.173*a);
        let rib=pow(0.5+0.5*cos(35.0*a),2.9);
        let bore=0.006+body*(0.524+0.027*rib);
        let centre=fxPolar(a-3.14159265)*body;
        let q=vec3f(p.xy-centre,p.z*0.86);
        let shaft=length(q)-bore;
        let lip=abs(a-end);
        let side=max(shaft,-shaft-0.007-0.105*smoothstep(0.74,1.47,lip));
        let tip0=fxPolar(end-3.14159265);
        let tip1=vec2f(-tip0.y,tip0.x);
        let cap=dot(p.xy-centre,tip1);
        let shell=select(side,max(side,cap),lip<0.36);
        if shell<result.x {result=vec3f(shell,a,rib);}
    }
    return result;
}

fn nautical(ro: vec3f, rd: vec3f, t: f32) -> vec3f {
    let center=ro-fxCenter-vec3f(-0.036,0.026*sin(2.36*t),0);
    let turn=fxRotate(0.37*sin(t*1.12));
    let tilt=fxRotate(-0.61+0.108*cos(2.1*t));
    let u=turn*center.xz;
    let v=turn*rd.xz;
    let o=vec3f(tilt*vec2f(u.x,center.y),u.y);
    let d=vec3f(tilt*vec2f(v.x,rd.y),v.y);
    let pearl=vec3f(0.83,1.0,0.96);
    let cyan=vec3f(0.041,0.72,0.81);
    let coral=vec3f(0.95,0.29,0.22);
    var col=fxFloor(ro,rd,cyan*0.18,0.36);
    let span=boxRange(o,d,vec3f(-0.32,-0.33,-0.194),vec3f(0.38,0.32,0.194));
    var ray=span.x;
    var stop=12.0;
    for(var i=0;i<106 && ray<span.y;i++){
        let p=o+ray*d;
        let s=conch(p);
        if s.x<0.00039 {
            let e=vec2f(0.00041,-0.00041);
            let n=normalize(e.xyy*conch(p+e.xyy).x+e.yyx*conch(p+e.yyx).x
                        +e.yxy*conch(p+e.yxy).x+e.xxx*conch(p+e.xxx).x);
            let light=0.31+0.69*max(0.0,dot(n,normalize(vec3f(-0.61,0.73,0.53))));
            let sheen=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.6);
            let zebra=pow(0.5+0.5*cos(s.y*17.0),5.0);
            let tint=mix(vec3f(1.0,0.72,0.51),coral,zebra);
            col=tint*light*(0.74+0.18*s.z)+0.24*fxBrass(n,d,pearl)+0.31*cyan*sheen;
            let crawl=pow(0.5+0.5*cos(s.y*1.2-t*3.4),14.0);
            col+=pearl*crawl*0.48*(0.46+s.z);
            if s.y>15.56 {col+=vec3f(0.92,0.61,0.23)*0.5;}
            stop=ray;
            break;
        }
        ray+=s.x*0.62;
    }
    let mouth=vec3f(0.231,0.114+0.024*cos(3.0*t),0.021);
    let globe=fxBall(o-mouth,d,0.051);
    if globe.x<globe.y && globe.x<stop {
        let n=normalize(o+d*globe.x-mouth);
        col=mix(cyan,pearl,0.62+0.36*n.y)+fxBrass(n,d,pearl)*0.29;
        stop=globe.x;
    }
    if dot(mouth-o,d)<stop+0.052 {col+=cyan*0.54*fxGlow(fxRay(mouth-o,d),0.069);}
    for(var j=0;j<28;j++) {
        let k=f32(j);
        let seed=hash21(vec2f(k,5.7));
        let age=fract(t*(0.21+0.137*seed)+k*0.618);
        let a=age*7.52+2.4*k;
        let q=fxPolar(a)*(0.24+0.14*seed);
        let z=vec3f(q.x,-0.286+age*0.64,q.y)-o;
        let size=0.008+0.018*seed;
        let info=fxBall(-z,d,size);
        if info.x<info.y && info.x<stop {
            let n=normalize(d*info.x-z);
            let edge=pow(clamp(1.0+dot(n,d),0.0,1.0),1.34);
            let sun=pow(max(0.0,dot(n,normalize(vec3f(-0.57,0.34,0.76)))),27.0);
            col+=(cyan*(edge+0.13)+pearl*sun)*sin(3.14159*age);
        }
    }
    // Steam-like spirals trace the call's winding path to the pearl.
    for(var j=0;j<3;j++){
        let f=f32(j);
        var trail=0.0;
        var point=vec3f(0);
        for(var k=0;k<=32;k++){
            let h=f32(k)/32.0;
            let angle=7.5*h+2.0943951*f-t*3.0;
            let ring=fxPolar(angle)*(0.091-0.055*h);
            let next=mix(vec3f(0.218,-0.031,0),mouth,h)+vec3f(ring.x,0.0,ring.y);
            if k>0 {
                let s=fxTrail(o,d,point,next);
                if s.z<stop {trail=max(trail,fxGlow(s.x,0.0019)*(1.0-h));}
            }
            point=next;
        }
        col+=mix(cyan,pearl,0.32)*trail;
    }
    let floorT=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    if floorT>0.0 && floorT<stop {
        let p=(ro+rd*floorT).xz;
        let caustic=abs(fbm3(vec3f(p*16.0,t*0.6))-0.49);
        col+=cyan*exp(-abs(caustic)*41.0)*exp(-dot(p,p)*16.0)*0.45;
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(nautical(ro,normalize(rd+0.23*(du+dv)),time)
             + nautical(ro,normalize(rd-0.23*(du+dv)),time));
}
