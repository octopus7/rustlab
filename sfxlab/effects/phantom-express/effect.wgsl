fn unite(a: vec2f, b: vec2f) -> vec2f {
    return select(a,b,b.x<a.x);
}



// A narrow-gauge spirit engine. Wheels turn through the distance travelled
// so the eccentric pins and coupling rods stay locked to the sleepers below.
fn engine(p: vec3f, distance: f32) -> vec2f {
    let x=p.x;
    let y=p.y;
    let z=abs(p.z);
    let q=vec3f(x,y,z);
    let boiler=vec2f(y-0.272,p.z);
    let r=length(boiler);
    let barrel=max(r-0.111,abs(x-0.054)-0.213);
    let chassis=fxBox(p-vec3f(-0.022,0.168,0),vec3f(0.304,0.033,0.116))-0.005;
    var h=vec2f(min(barrel,chassis),1);
    let k=round(clamp((x-0.029)/0.107,-1.0,2.0));
    let band=length(vec2f(r-0.111,x-0.029-0.107*k))-0.009;
    let front=max(abs(x-0.274)-0.009,r-0.095);
    let edge=length(vec2f(x-0.283,r-0.087))-0.008;
    h=unite(h,vec2f(min(band,edge),2));
    h=unite(h,vec2f(front,1));
    let light=length(vec3f(x-0.229,y-0.394,z))-0.032;
    let shroud=length(vec2f(length(vec2f(y-0.394,z))-0.031,x-0.233))-0.006;
    h=unite(h,vec2f(shroud,2));
    h=unite(h,vec2f(light,3));
    let funnel=length(vec2f(p.x-0.124,p.z));
    let cone=max(funnel-0.026-0.28*(y-0.375),abs(y-0.429)-0.075);
    let bore=max(funnel-0.047,0.471-y);
    h=unite(h,vec2f(max(cone,-bore)*0.82,1));
    let crown=length(vec2f(funnel-0.059,y-0.499))-0.013;
    let trim=length(vec2f(funnel-0.037,y-0.411))-0.007;
    h=unite(h,vec2f(min(crown,trim),2));
    let cab=p-vec3f(-0.209,0.315,0);
    let shell=fxBox(cab,vec3f(0.102,0.131,0.132))-0.007;
    let sideWindow=fxBox(cab-vec3f(0,0.042,0),vec3f(0.073,0.047,0.156))-0.009;
    let window=fxBox(vec3f(cab.xy,z)-vec3f(0,0.043,0.061),vec3f(0.129,0.047,0.037))-0.006;
    h=unite(h,vec2f(max(shell,-min(sideWindow,window)),1));
    let glass=fxBox(cab,vec3f(0.096,0.102,0.126));
    h=unite(h,vec2f(glass,3));
    let bar=fxBox(q-vec3f(-0.209,0.356,0.131),vec3f(0.005,0.062,0.009));
    h=unite(h,vec2f(bar,2));
    let roof=fxBox(cab-vec3f(0,0.146-1.43*p.z*p.z,0),vec3f(0.123,0.017,0.154))-0.006;
    h=unite(h,vec2f(roof*0.81,2));
    let lamp=length(vec3f(x+0.297,y-0.282,z-0.143))-0.024;
    h=unite(h,vec2f(lamp,3));
    let cow=vec3f(x-0.321+0.416*z+0.44*(y-0.106),y-0.097,z);
    let gap=abs(fract(z/0.03+0.5)-0.5)*0.03;
    let grille=max(max(abs(cow.x)-0.015,abs(cow.y)-0.058),max(z-0.158,gap-0.008));
    let lip=length(vec2f(cow.x,cow.y+0.055))-0.009;
    h=unite(h,vec2f(min(grille,max(lip,z-0.159))*0.69,2));
    let dome=length(vec3f(x+0.017,max(y-0.401,0.0),p.z))-0.044;
    let plume=max(dome,0.364-y);
    let band0=length(vec2f(length(vec2f(x+0.017,z))-0.044,y-0.398))-0.005;
    h=unite(h,vec2f(min(plume,band0),2));
    // Three coupled drivers on either side of the firebox.
    let wheel=round(clamp((x+0.034)/0.183,-1,1));
    let a=vec2f(x+0.034-0.183*wheel,y-0.123);
    let angle=distance/0.084;
    let spoke=fxFold(fxRotate(angle)*a,9.0);
    let radius=length(a);
    let disc=max(radius-0.084,abs(z-0.13)-0.017);
    let slots=min(0.063-radius,radius-0.022);
    h=unite(h,vec2f(max(disc,min(slots,abs(spoke.y)-0.006)),1));
    let tyre=length(vec2f(radius-0.078,z-0.146))-0.009;
    let hub=length(vec3f(a,z-0.147))-0.023;
    h=unite(h,vec2f(min(tyre,hub),2));
    let pin=fxPolar(-angle)*0.043;
    let link=fxBox(q-vec3f(pin.x-0.034,pin.y+0.123,0.165),vec3f(0.187,0.009,0.007))-0.003;
    let stud=length(vec3f(a-pin,z-0.173))-0.013;
    h=unite(h,vec2f(link,2));
    return unite(h,vec2f(stud,3));
}

fn express(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let distance=0.391*time;
    let turn=fxRotate(-0.767+0.16*sin(time*0.92));
    let a=turn*ro.xz;
    let b=turn*rd.xz;
    let o=vec3f(a.x,ro.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let cyan=vec3f(0.066,0.941,0.748);
    let blue=vec3f(0.13,0.18,0.505);
    let gold=vec3f(0.94,0.48,0.17);
    var color=fxFloor(ro,rd,cyan*0.163,0.312);
    var depth=8.0;
    let bounds=boxRange(o,d,vec3f(-0.401,0.023,-0.193),vec3f(0.394,0.521,0.193));
    var t=bounds.x;
    for(var k=0;k<137 && t<bounds.y;k++){
        let p=o+d*t;
        let h=engine(p,distance);
        if h.x<0.0004 {
            depth=t;
            let e=vec2f(0.00064,-0.00064);
            let n=normalize(e.xyy*engine(p+e.xyy,distance).x+e.yyx*engine(p+e.yyx,distance).x
                +e.yxy*engine(p+e.yxy,distance).x+e.xxx*engine(p+e.xxx,distance).x);
            let coat=select(vec3f(0.091,0.123,0.147),gold,h.y==2.0);
            let rim=pow(clamp(1.0+dot(n,d),0,1),2.1);
            let fire=fbm3(p*30.0-vec3f(0,3.14*time,0));
            color=fxBrass(n,d,coat)*(0.67+0.29*noise3(p*173.0))+cyan*rim*0.34;
            if h.y==3 {
                color=cyan*(0.39+0.57*fire+0.68*rim);
                color+=vec3f(0.21,0.61,0.66)*max(0.0,n.y);
            }
            if h.y==1 && p.y>0.197 && p.y<0.296 && abs(p.z)>0.126 {
                let emblem=p.xy-vec2f(-0.206,0.249);
                color+=gold*fxGlow(abs(emblem.x)*0.51+abs(emblem.y)-0.033,0.0019);
                color+=cyan*fxGlow(length(emblem)-0.013,0.0022);
            }
            if p.x>0.281 && p.y>0.186 && p.y<0.361 && abs(p.z)<0.076 {
                let q=vec2f(abs(p.z),p.y-0.267);
                let face=min(length(q-vec2f(0,0.016))-0.051,max(q.x-0.031,abs(q.y+0.027)-0.024));
                let eye=length(vec2f(q.x-0.023,q.y-0.011+0.29*q.x))-0.013;
                let tooth=max((abs(fract(q.x*69.0)-0.5)-0.12)*0.014,q.y+0.034);
                color+=cyan*fxGlow(face,0.0018);
                color=mix(color,cyan*(0.76+0.24*fire),1.0-smoothstep(-0.001,0.001,max(face,-min(eye,tooth))));
            }
            break;
        }
        t+=h.x*0.79;
    }
    let floorT=fxPlane(o,d,vec3f(0,1,0),0.039);
    if floorT>0.0 && floorT<depth {
        let q=o+d*floorT;
        let rail=abs(abs(q.z)-0.131);
        let ties=abs(fract(11.0*(q.x+distance))-0.5);
        let fade=1.0-smoothstep(0.317,0.418,abs(q.x));
        color+=cyan*fade*fxGlow(rail,0.0045);
        color+=blue*fade*(1.0-smoothstep(0.173,0.197,abs(q.z)))*fxGlow(ties,0.149);
    }
    let source=vec3f(0.229,0.394,0)-o;
    if dot(source,d)<depth+0.039 {color+=cyan*fxStar(source,d,0.011)*0.86;}
    // Glowing steam is advected back as the engine advances.
    for(var k=0;k<21;k++){
        let id=f32(k);
        let age=fract(time*0.86+id/21.0);
        let puff=vec3f(0.124-0.411*age*age,0.499+0.139*sin(2.24*age),0.043*sin(8.1*age+time*2.9));
        let delta=puff-o;
        if dot(delta,d)<depth {
            let side=delta-d*dot(delta,d);
            let r=length(side);
            let width=0.029+0.067*age;
            if r<1.9*width {
                let mist=fbm3(side*25.0+vec3f(id,time,age));
                let w=(1.0-smoothstep(0.29,1.86,r/width))*mist*(1.0-age)*smoothstep(0.0,0.041,age);
                color+=mix(cyan,blue,age)*w*0.39;
            }
        }
    }
    // The rails throw hot embers behind the drivers.
    for(var j=0;j<66;j++){
        let id=f32(j);
        let lane=f32(j%3);
        let age=fract(time*1.22+id*0.618);
        let side=select(-1.0,1.0,j%2==0);
        let speed=0.086+0.17*hash21(vec2f(id,8.16));
        let point=vec3f(-0.217+lane*0.183-age*speed,0.042+0.37*age*(1.0-age),
            side*(0.134+0.107*age));
        let tail=point+vec3f(0.031*speed,0.047*(age-0.5),-0.007);
        let trail=fxTrail(o,d,point,tail);
        if trail.z<depth {
            color+=mix(gold,cyan,age)*sin(age*3.14159)*fxGlow(trail.x,0.0018)*(1.0-0.69*trail.y);
        }
    }
    for(var j=0;j<31;j++){
        let id=f32(j);
        let age=fract(time*0.49+0.618*id);
        let orbit=fxPolar(id*1.36+3.81*age)*(0.067+0.082*age);
        let point=vec3f(0.163-0.51*age,0.491+0.11*age+orbit.x,orbit.y);
        let delta=point-o;
        if dot(delta,d)<depth {color+=cyan*fxStar(delta,d,0.0021)*sin(3.14159*age);}
    }
    return color;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let e=0.24*(dpdx(rd)-dpdy(rd));
    let origin=fxCenter+(ro-fxCenter)/0.913;
    return 0.5*(express(origin,normalize(rd+e),time)+express(origin,normalize(rd-e),time));
}
