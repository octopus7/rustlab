// A one-piece porcelain shell. The eye apertures are subtracted from both
// faces so the clearing light can be seen from inside the mask as it rises.
fn almond(q:vec2f)->f32 {
    let a=vec2f(q.x-0.085,q.y-0.010);
    let tilted=fxRotate(-0.19)*a;
    return length(vec2f(tilted.x,abs(tilted.y)+0.048))-0.069;
}

fn joinShell(a:f32,b:f32,r:f32)->f32 {
    let u=clamp(0.5+0.5*(b-a)/r,0.0,1.0);
    return mix(b,a,u)-r*u*(1.0-u);
}

fn icon(p:vec3f)->f32 {
    let width=0.168+0.028*smoothstep(-0.14,0.04,p.y);
    let face=vec3f(p.x/width,p.y/0.268,p.z/0.146);
    let plate=max(abs(length(face)-1.0)*0.133-0.006, -p.z-0.018);
    let nasal=length((p-vec3f(0,-0.04,0.136))*vec3f(1,0.36,1.0))-0.023;
    let tip=length((p-vec3f(0,-0.077,0.143))*vec3f(1,1.26,1))-0.023;
    let lip=length((p-vec3f(0,-0.147,0.119))*vec3f(0.41,1,1.43))-0.015;
    let eyes=almond(vec2f(abs(p.x),p.y));
    return max(joinShell(joinShell(plate,joinShell(nasal,tip,0.013),0.026),lip*0.62,0.010),-eyes);
}

fn ivory(p:vec3f,n:vec3f,d:vec3f)->vec3f {
    let q=vec2f(abs(p.x),p.y);
    let eye=abs(almond(q)-0.008);
    let brow=abs(p.y-0.082+7.6*pow(abs(q.x-0.10),2.0));
    let seal=abs(length(q-vec2f(0,0.147))-0.043);
    let f=fxFold(q-vec2f(0,0.147),8);
    let star=abs(abs(f.x-0.032)*0.43+abs(f.y)-0.010);
    let mark=abs(q.x-0.088-0.021*sin(35.0*p.y));
    let drops=max(abs(p.y+0.062)-0.037,mark-0.002);
    let contour=min(eye,min(seal,min(star,max(brow,abs(q.x-0.095)-0.058))));
    let k=max(0.0,dot(n,normalize(vec3f(-0.76,0.84,0.62))));
    let glint=pow(max(0.0,dot(reflect(d,n),normalize(vec3f(-0.8,0.66,0.43)))),31.0);
    let base=vec3f(0.90,0.83,0.72)*(0.36+0.65*k)+vec3f(0.26)*glint;
    let gold=fxBrass(n,d,vec3f(1.0,0.56,0.09));
    let ink=1.0-smoothstep(0.0013,0.0034,min(contour,drops));
    let mouth=smoothstep(0.13,0.14,-p.y)*(1.0-smoothstep(0.002,0.004,abs(p.y+0.148-2.8*q.x*q.x)))*(1.0-smoothstep(0.03,0.054,q.x));
    var c=mix(base,gold,ink);
    c=mix(c,vec3f(0.52,0.08,0.07),mouth);
    return c;
}

fn votive(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let turn=fxRotate(0.48*sin(1.39*t));
    let pos=ro-fxCenter-vec3f(0,0.026*cos(1.67*t),0);
    let u=turn*pos.xz;
    let v=turn*rd.xz;
    let o=vec3f(u.x,pos.y,u.y);
    let d=vec3f(v.x,rd.y,v.y);
    let band=0.273*sin(1.31*t-2.61);
    let bounds=boxRange(o,d,vec3f(-0.22,-0.29,-0.04),vec3f(0.22,0.29,0.21));
    var depth=8.0;
    var color=fxFloor(ro,rd,vec3f(0.12,0.064,0.17),0.22);
    var s=bounds.x;
    let amber=vec3f(1.0,0.51,0.13);
    let violet=vec3f(0.51,0.10,0.87);
    for(var i=0;i<106 && s<bounds.y;i++){
        let p=o+s*d;
        let dist=icon(p);
        if dist<0.00039 {
            depth=s;
            let e=vec2f(0.00053,-0.00053);
            let n=normalize(e.xyy*icon(p+e.xyy)+e.yyx*icon(p+e.yyx)+e.yxy*icon(p+e.yxy)+e.xxx*icon(p+e.xxx));
            let porcelain=ivory(p,n,d)+vec3f(0.68,0.38,0.09)*(1.0-smoothstep(0.001,0.011,p.z+0.018));
            let noise=fbm3(17.0*p+vec3f(4.6,0,3.8));
            let gap=abs(noise-0.48);
            let rim=pow(1.0-clamp(dot(n,-d),0.0,1.0),2.7);
            let curse=vec3f(0.046,0.021,0.093)*(0.62+1.5*noise)+violet*(0.72*rim+0.53*fxGlow(gap,0.017));
            let scan=p.y-band+0.043*(noise-0.5);
            color=mix(porcelain,curse,smoothstep(-0.005,0.005,scan));
            color+=amber*fxGlow(scan,0.0058)+vec3f(0.79,0.94,1.0)*fxGlow(scan,0.002);
            break;
        }
        s+=0.79*dist;
    }
    for(var i=0;i<2;i++){
        let eye=vec3f(select(-0.085,0.085,i==0),0.01,0.082);
        let offset=eye-o;
        let fire=mix(vec3f(0.22,0.89,0.94),violet,smoothstep(-0.024,0.024,-band));
        if dot(offset,d)<depth {color+=fire*fxStar(offset,d,0.008);}
    }
    // The torchlight follows the true circumference of the passing ring.
    for(var j=0;j<72;j++) {
        let angle=f32(j)*fxTau/72.0;
        let u=fxPolar(angle);
        let v=fxPolar(angle+fxTau/72.0);
        let a=vec3f(0.259*u.x,band,0.259*u.y);
        let b=vec3f(0.259*v.x,band,0.259*v.y);
        let edge=fxTrail(o,d,a,b);
        if edge.z<depth && edge.x<0.052 {
            color+=amber*fxGlow(edge.x,0.0026)*(0.61+0.29*sin(angle*8.0+t*3.9));
        }
        let f=f32(j);
        let life=fract(0.73*t+0.618*f);
        let delta=vec3f(u.x*(0.16+0.19*life),band+life*0.19,0.10+u.y*(0.084+0.19*life))-o;
        if dot(delta,d)<depth {
            let tail=fxTrail(o,d,delta+o,delta+o-vec3f(u.x,1.0,u.y)*0.025);
            color+=mix(amber,violet,life)*sin(life*3.14159)*fxGlow(tail.x,0.0033)*(1.0-0.74*tail.y);
        }
    }
    let cloud=boxRange(o,d,vec3f(-0.31,-0.19,-0.17),vec3f(0.31,0.39,0.23));
    let span=min(depth,cloud.y)-cloud.x;
    if span>0.0 {
        let ds=span/39.0;
        var shaft=0.0;
        for(var i=0;i<39;i++){
            let p=o+d*(cloud.x+(f32(i)+0.5)*ds);
            let width=0.175+0.021*sin(p.y*14.3+t*2.2);
            let ring=exp(-74.0*abs(length(p.xz)-width));
            let twist=fbm3(p*19.0+vec3f(0.0,-2.13*t,3.7));
            shaft+=smoothstep(band-0.02,band+0.08,p.y)*(1.0-smoothstep(0.18,0.38,p.y))
                    *smoothstep(-0.19,-0.10,p.y)*ring*ds*twist;
        }
        color+=violet*shaft*7.0;
    }
    return color;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let v=(dpdx(rd)-dpdy(rd))*0.24;
    return 0.5*(votive(ro,normalize(rd+v),time)+votive(ro,normalize(rd-v),time));
}
