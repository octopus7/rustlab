const silver=vec3f(0.78,0.85,0.94);
const marine=vec3f(0.055,0.53,0.93);
const cobalt=vec3f(0.024,0.081,0.30);

fn fountain(p:vec3f)->vec2f {
    let y=p.y;
    let r=length(p.xz);
    let base=max(r-0.135+0.51*y,abs(y-0.020)-0.018);
    let stem=max(r-0.026,abs(y-0.096)-0.069);
    let knob=length(vec2f(r,(y-0.088)*1.13))-0.054;
    let moulding=length(vec2f(r-0.051,abs(y-0.088)-0.015))-0.006;
    let cavity=length(vec2f(r,1.72*(y-0.251)))-0.191;
    let shell=max(0.53*(abs(cavity)-0.009),y-0.243);
    let rim=length(vec2f(r-0.191,y-0.244))-0.011;
    let ring=length(vec2f(r-0.119,y-0.037))-0.006;
    var s=vec2f(min(min(base,stem),min(moulding,min(ring,rim))),1);
    if min(knob,shell)<s.x {s=vec2f(min(knob,shell),2);}
    let f=fxFold(p.xz,16.0);
    let metal=max(max(abs(f.y)-0.005,abs(cavity-0.007)*0.57-0.006),y-0.246);
    if metal<s.x {s=vec2f(metal,1);}
    let gem=length(vec3f(f.x-0.185,(y-0.208)*0.73,f.y))-0.012;
    if gem<s.x {s=vec2f(gem,3);}
    let bowl=length(vec2f(abs(p.x)-0.201,y-0.199))-0.054;
    let handle=length(vec2f(bowl,p.z))-0.008;
    if handle<s.x {s=vec2f(handle,1);}
    return s;
}

fn stream(p:vec3f,t:f32)->f32 {
    let h=clamp((p.y-0.231)/0.362,0.0,1.0);
    let angle=5.07*h-2.16*t;
    let ring=fxRotate(angle)*p.xz;
    let jets=fxFold(ring,5.0);
    let radius=(0.089+0.047*sin(5.72*h-0.32))*(1.0-smoothstep(0.60,1.0,h));
    let r=0.009+0.005*sin(h*17.4-t*5.61)+0.004*cos(h*9.6-t*2.4);
    let jet=max(max(p.y-0.598,0.226-p.y),length(jets.xy-vec2f(radius,0.0))-r);
    let neck=1.0+4.3*max(p.y-0.591,0.0);
    let crest=vec3f(p.x*neck,(p.y-0.587)*0.71,p.z*neck);
    let tip=length(crest)-0.054-0.007*sin(7.2*t+crest.y*59.0);
    let basin=max(length(p.xz)-0.185,abs(p.y-0.226)-0.008-0.004*sin(107.0*length(p.xz)-5.28*t));
    return min(0.42*jet,min(0.71*tip,basin*0.85));
}

fn fontColor(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    var c=fxFloor(ro,rd,vec3f(0.06,0.136,0.218),0.35);
    let plane=fxPlane(ro,rd,vec3f(0,1,0),0);
    if plane>0 {
        let p=ro+rd*plane;
        let r=length(p.xz);
        let n=fbm3(vec3f(p.xz*18.0,time*0.72));
        let rays=pow(0.5+0.5*cos(n*33.0+24.0*r),13.0);
        c+=marine*rays*0.32*exp(-33.0*pow(abs(r-0.197),2.0));
        c*=0.23+0.77*smoothstep(0.111,0.163,r);
    }
    let bounds=boxRange(ro,rd,vec3f(-0.43,0,-0.43),vec3f(0.43,0.821,0.43));
    let spin=fxRotate(0.39*sin(time*0.72));
    let u=spin*ro.xz;
    let v=spin*rd.xz;
    let o=vec3f(u.x,ro.y,u.y);
    let d=vec3f(v.x,rd.y,v.y);
    var k=bounds.x;
    var last=9.0;
    var glow=0.0;
    for(var j=0;j<150 && k<bounds.y;j++){
        let p=o+k*d;
        let solid=fountain(p);
        let water=stream(p,time);
        let dist=min(solid.x,water);
        if dist<0.00034 {
            last=k;
            let e=vec2f(0.00043,-0.00043);
            if water<solid.x {
                let n=normalize(e.xyy*stream(p+e.xyy,time)+e.yyx*stream(p+e.yyx,time)
                            +e.yxy*stream(p+e.yxy,time)+e.xxx*stream(p+e.xxx,time));
                let reflection=reflect(d,n);
                let gleam=pow(max(dot(reflection,normalize(vec3f(0.5,0.9,-0.43))),0.0),12.0);
                let fresnel=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
                let noise=fbm3(36.0*p-vec3f(0,3.7*time,0));
                c=marine*(0.51+1.01*noise)+vec3f(0.56,0.91,1.0)*(0.89*fresnel+0.83*gleam);
                c+=vec3f(0.58,0.81,1.0)*pow(abs(reflection.y),9.0);
            } else {
                let n=normalize(e.xyy*fountain(p+e.xyy).x+e.yyx*fountain(p+e.yyx).x
                               +e.yxy*fountain(p+e.yxy).x+e.xxx*fountain(p+e.xxx).x);
                c=fxBrass(n,d,select(silver,cobalt,solid.y>1.5))*0.78;
                if p.y<0.044 {
                    let r=length(p.xz);
                    let angle=fxFold(p.xz,18.0);
                    let etch=abs(abs(angle.x-0.083)*0.46+abs(angle.y)-0.011);
                    c*=0.63+0.37*smoothstep(0.063,0.117,r);
                    c=mix(c,marine,1.0-smoothstep(0.0009,0.0025,etch));
                }
                c+=marine*max(0.0,dot(n,normalize(vec3f(0,0.31,0)-p)))*0.29;
                if solid.y>2.5 {c=vec3f(0.06,0.88,0.77)+c*0.28;}
            }
            break;
        }
        let step=0.87*dist;
        glow+=exp(-79.0*water)*step;
        k+=step;
    }
    for(var j=0;j<32;j++){
        let f=f32(j);
        let age=fract(0.59*time+f*0.61803);
        let u=fxPolar(6.28318*hash21(vec2f(f,3.4))+age*1.74);
        let spread=0.045+0.121*sin(age*3.14159);
        let p=vec3f(spread*u.x,0.592+0.051*age-0.421*age*age,spread*u.y);
        let radius=0.0037+0.0041*hash21(vec2f(f,0.8));
        let bead=fxBall(o-p,d,radius*(0.83+0.17*age));
        if bead.x<bead.y && bead.x<last {
            last=bead.x;
            let n=normalize(o+d*last-p);
            c=marine+vec3f(0.63,0.83,0.94)*pow(abs(n.y),2.6);
        }
    }
    return c+marine*glow*4.5;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let offset=0.24*(dpdx(rd)+dpdy(rd));
    return 0.5*(fontColor(ro,normalize(rd+offset),time)+fontColor(ro,normalize(rd-offset),time));
}
