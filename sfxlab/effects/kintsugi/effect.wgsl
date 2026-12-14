// A wheel-thrown vase, separated into 21 glazed pieces. Split each
// angular wedge before testing thickness so the broken rims remain hollow.
fn displacement(t:f32)->f32 {
    return smoothstep(-0.80,0.82,cos(t*1.62+0.24));
}

fn profile(y:f32)->f32 {
    let bowl=0.111+0.102*pow(max(0.0,cos((y-0.206)*5.12)),1.42);
    let shoulder=1.0-smoothstep(0.306,0.491,y);
    let neck=0.084+0.052*smoothstep(0.494,0.594,y);
    return mix(neck,bowl,shoulder);
}

fn fragment(p:vec3f,t:f32) -> vec4f {
    let warp=0.058*sin(p.y*47.0)+0.039*sin(p.y*19.0)+0.026*cos(p.y*123.0);
    let k=fxFold(fxRotate(warp)*p.xz,7.0);
    let gap=displacement(t);
    let shift=0.071+0.023*sin(4.7*k.z);
    let q=vec2f(k.x-gap*shift,k.y);
    let a=atan2(q.y,q.x)+k.z*fxTau/7.0-warp;
    let fissure=(0.012*sin(11.0*a)+0.009*sin(21.0*a)+0.003*sin(41.0*a));
    let y=p.y-0.068*gap;
    let band=round((y-0.286-fissure)/(0.198+gap*0.045));
    let layer=clamp(band,-1.0,1.0);
    let local=y-gap*layer*0.045;
    let fracture=local-0.286-fissure;
    let across=select(0.099-abs(fracture),0.099+fracture*layer-0.198,abs(layer)>0.5);
    let vertical=(q.x*0.4816-abs(q.y))*0.90;
    let jagged=0.011*sin(local*55.0)+0.005*sin(local*137.0);
    let edges=vertical-abs(jagged)*0.6*gap;
    let seam=min(edges,across*0.58);
    let r=length(q);
    let wall=max(abs(r-profile(local))-0.008,abs(local-0.292)-0.279);
    let lip=length(vec2f(r-0.133,local-0.57))-0.012;
    let foot=max(r-0.125,abs(local-0.021)-0.012);
    let vase=0.61*min(min(wall,foot),lip);
    let hit=max(vase,-seam);
    return vec4f(hit,seam,local,a);
}

fn trace(ro:vec3f,rd:vec3f,time:f32) -> vec3f {
    let tilt=fxRotate(0.33*time);
    let plane=tilt*ro.xz;
    let dir=tilt*rd.xz;
    let o=vec3f(plane.x,ro.y,plane.y);
    let d=vec3f(dir.x,rd.y,dir.y);
    let volume=boxRange(o,d,vec3f(-0.36,0,-0.36),vec3f(0.36,0.743,0.36));
    let brass=vec3f(1.0,0.62,0.082);
    let split=displacement(time);
    var col=fxFloor(ro,rd,vec3f(0.143,0.081,0.043),0.34);
    var t=volume.x;
    var depth=9.0;
    for(var i=0;i<136 && t<volume.y;i++){
        let q=o+t*d;
        let h=fragment(q,time);
        if h.x<0.00046 {
            let e=vec2f(0.00068,-0.00068);
            let n=normalize(e.xyy*fragment(q+e.xyy,time).x+e.yyx*fragment(q+e.yyx,time).x
                           +e.yxy*fragment(q+e.yxy,time).x+e.xxx*fragment(q+e.xxx,time).x);
            depth=t;
            let y=h.z;
            let a=h.w;
            let band=abs(y-0.214);
            let motif=abs(abs(y-0.226+0.032*sin(a*8.0))-0.013);
            let crest=abs(abs(y-0.226-0.032*sin(8.0*a))-0.013);
            let filigree=1.0-smoothstep(0.0022,0.0042,min(crest,motif));
            let strip=1.0-smoothstep(0.0012,0.0036,abs(abs(band-0.103)-0.008));
            let scallop=y+0.041*cos(a*14.0);
            let indigo=vec3f(0.032,0.161,0.41);
            let china=vec3f(0.97,0.923,0.79);
            let blue=mix(china,indigo,max(max(strip,filigree),smoothstep(0.411,0.414,scallop)));
            let key=max(0.0,dot(n,normalize(vec3f(-0.71,0.68,0.7))));
            let rim=pow(1.0-clamp(-dot(d,n),0.0,1.0),3.0);
            let refl=reflect(d,n);
            let spot=pow(max(0.0,dot(refl,normalize(vec3f(0.51,0.67,0.43)))),33.0);
            col=blue*(0.32+0.67*key)+vec3f(0.24,0.331,0.42)*rim+vec3f(0.61)*spot;
            let shrink=0.002+0.0017*sin(a*10.0+y*226.0);
            let solder=1.0-smoothstep(shrink,shrink+0.0026,h.y);
            let gilt=max(solder,select(0.0,1.0,y>0.552 || y<0.036 || abs(y-0.503)<0.006));
            let pulse=0.47+0.53*cos(17.0*y-time*4.0);
            let gold=fxBrass(n,d,brass)+brass*0.25;
            let inner=1.0-smoothstep(-0.28,0.0,dot(n.xz,normalize(q.xz)));
            col=mix(col,0.38*col+brass*(0.21+0.6*split)*exp(-abs(y-0.32)*5.5),inner);
            col=mix(col,gold,gilt);
            col+=vec3f(1.0,0.53,0.076)*solder*(0.24+0.41*pulse+0.18*split);
            col+=brass*0.16*fxGlow(h.y,0.0074);
            break;
        }
        t+=h.x*0.72;
    }
    for(var k=0;k<72;k++) {
        let f=f32(k);
        let age=fract(time*0.38+f*0.61803);
        let angle=fxTau*(f+0.5)/7.0;
        let y=age*0.58;
        let r=profile(y)+0.011+split*(0.024+0.078*hash21(vec2f(f,17.1)));
        let pos=fxPolar(angle+0.025*sin(5.7*age+f))*r;
        let delta=vec3f(pos.x,y+0.069*split,pos.y)-o;
        if dot(delta,d)<depth+0.013 {
            col+=brass*fxStar(delta,d,0.0018+0.0012*hash21(vec2f(f,7.0)))*sin(3.14159*age);
        }
    }
    let inside=fxRay(fxCenter-o,d);
    col+=brass*0.25*split*exp(-inside*inside*22.0)*smoothstep(-0.16,0.05,depth-dot(fxCenter-o,d));
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (trace(ro, normalize(rd + offset), time)
                + trace(ro, normalize(rd - offset), time));
}
