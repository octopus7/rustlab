const brass=vec3f(1.0,0.56,0.14);
const teal=vec3f(0.07,0.63,0.66);
const sail=vec3f(0.79,0.127,0.16);

fn ship(p:vec3f,t:f32)->vec2f {
    let x=abs(p.x);
    let r=length(p.yz);
    let f=fxFold(p.yz,14.0);
    let radius=0.142*(1.0-0.033*pow(clamp(abs(f.y)/0.028,0.0,1.0),2.0));
    let envelope=(length(vec2f(x*0.508,r))-radius)*0.95;
    let bands=abs(abs(x-0.129)-0.078);
    let rib=length(vec2f(bands,r-0.142+0.912*x*x+1.43*x*x*x*x))-0.007;
    var metal=min(rib,length(vec2f(x-0.269,r))-0.034);
    let lines=vec3f(x,p.y,abs(p.z));
    let stay=fxRod(lines,vec3f(0.051,-0.108,0.073),vec3f(0.083,-0.208,0.041))-0.0032;
    let stay2=fxRod(lines,vec3f(0.207,-0.064,0.066),vec3f(0.104,-0.208,0.037))-0.0032;
    metal=min(metal,min(stay,stay2));
    let q=vec3f(p.x,p.y+0.233,p.z);
    let hull=length(vec3f(q.x*0.45,q.y,q.z))-0.061;
    let deck=fxBox(q-vec3f(0,0.032,0),vec3f(0.127,0.004,0.047))-0.004;
    metal=min(metal,deck);
    let keel=length(vec2f(length(vec2f(q.x*0.45,q.z))-0.061,q.y+0.007))-0.0051;
    metal=min(metal,keel);
    let index=clamp(round(q.x/0.038),-2.0,2.0);
    let window=vec3f(p.x-index*0.038,q.y-0.011,abs(p.z)-0.056+0.44*x*x);
    metal=min(metal,length(vec2f(length(window.xy)-0.013,window.z))-0.0038);
    let glow=length(window)-0.012;
    let prop=fxFold(fxRotate(10.31*t)*p.yz,3.0);
    let blade=length(vec3f(p.x+0.318,(prop.x-0.054)*0.22,prop.y*0.74))-0.012;
    metal=min(metal,min(blade,max(r-0.011,abs(p.x+0.309)-0.026)));
    let fins=fxFold(p.yz,4.0);
    let offset=p.x+0.213+0.29*(fins.x-0.103);
    let rudder=max(abs(fins.y)-0.003,max(abs(offset)+0.24*(fins.x-0.116)-0.048,abs(fins.x-0.112)-0.061))-0.002;
    var hit=vec2f(metal,1);
    if envelope<hit.x {hit=vec2f(envelope,2);}
    if hull<hit.x {hit=vec2f(hull,3);}
    if glow<hit.x {hit=vec2f(glow,4);}
    if rudder<hit.x {hit=vec2f(rudder,5);}
    return hit;
}

fn voyage(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let turn=fxRotate(0.53*cos(t*1.33+1.21));
    let tilt=fxRotate(0.19*sin(t*2.13));
    let a=turn*ro.xz;
    let b=turn*rd.xz;
    let o=vec3f(tilt*vec2f(a.x,ro.y-0.393-0.027*sin(t*3.47)),a.y);
    let d=vec3f(tilt*vec2f(b.x,rd.y),b.y);
    let span=boxRange(o,d,vec3f(-0.344,-0.311,-0.184),vec3f(0.308,0.184,0.184));
    var col=fxFloor(ro,rd,vec3f(0.114,0.121,0.117),0.32);
    var depth=9.0;
    var z=span.x;
    for(var i=0;i<109 && z<span.y;i++){
        let p=o+d*z;
        let hit=ship(p,t);
        if hit.x<0.00044 {
            let e=vec2f(0.00048,-0.00048);
            let n=normalize(e.xyy*ship(p+e.xyy,t).x+e.yyx*ship(p+e.yyx,t).x
                           +e.yxy*ship(p+e.yxy,t).x+e.xxx*ship(p+e.xxx,t).x);
            col=fxBrass(n,d,brass)+0.13*brass;
            if hit.y==2.0 {
                let q=fxFold(p.yz,14.0);
                let u=atan2(q.y,q.x);
                let seam=1.0-smoothstep(0.195,0.221,abs(u));
                let stripe=0.5+0.5*cos(q.z*3.14159);
                let silk=mix(sail,vec3f(1.0,0.82,0.51),stripe);
                let knot=abs(abs(u)*0.24+abs(abs(p.x)-0.132)*0.58-0.034);
                let dye=mix(brass,mix(silk,teal,1.0-smoothstep(0.002,0.006,knot)),seam);
                let light=0.66+0.37*n.y+0.17*n.z;
                col=dye*light*(0.89+0.21*noise3(p*181.0))+fxBrass(n,d,dye)*0.21;
            }
            if hit.y==3.0 {col=fxBrass(n,d,teal*0.63)+teal*0.19;}
            if hit.y==4.0 {col=brass+vec3f(0.72,0.46,0.44);}
            if hit.y==5.0 {
                let fins=fxFold(p.yz,4.0);
                let offset=p.x+0.213+0.29*(fins.x-0.103);
                let edge=abs(offset)+0.24*(fins.x-0.116);
                let stripe=min(abs(edge-0.042),abs(fins.x-0.164));
                let dye=mix(sail,brass,1.0-smoothstep(0.002,0.0046,stripe));
                col=fxBrass(n,d,dye)*0.66+dye*0.64;
            }
            depth=z;
            break;
        }
        z+=hit.x*0.74;
    }
    for(var j=0;j<57;j++){
        let k=f32(j);
        let h=fract(0.91*t+hash21(vec2f(k,0.91)));
        let radius=0.161+0.089*hash21(vec2f(1.14,k));
        let angle=k*2.41+0.42*h;
        let p=vec3f(0.361-0.72*h,fxPolar(angle)*radius);
        let w=fxTrail(o,d,p,p+vec3f(0.088,0.009*cos(k),0.01*sin(k)));
        if w.z<depth {
            col+=teal*fxGlow(w.x,0.0017)*(1.0-w.y)*sin(h*3.14159);
        }
    }
    for(var j=0;j<3;j++){
        let k=f32(j);
        let h=fract(t*1.69+k/3.0);
        let s=fxPlane(o,d,vec3f(1,0,0),-0.314-0.072*h);
        if s>0 && s<depth {
            let p=o+d*s;
            col+=teal*0.77*sin(h*3.14159)*fxGlow(length(p.yz)-0.047-0.114*h,0.0037);
        }
    }
    for(var i=0;i<5;i++){
        let x=(f32(i)-2.0)*0.038;
        let port=vec3f(x,-0.222,sign(o.z)*(0.064-0.44*x*x));
        if dot(port-o,d)<depth+0.008 {
            col+=brass*fxGlow(fxRay(port-o,d),0.019)*(0.26+0.12*cos(t*6.1+f32(i)));
        }
    }
    let tip=vec3f(0.291,0,0);
    if dot(tip-o,d)<depth+0.017 {col+=brass*fxStar(tip-o,d,0.009);}
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let r=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(voyage(ro,normalize(rd+r),time)+voyage(ro,normalize(rd-r),time));
}
