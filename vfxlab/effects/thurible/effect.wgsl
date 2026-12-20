// The vessel swings from one point. Smoke particles retain the previous
// position of the swinging lid, so the plume lags the pendulum.
const brass = vec3f(0.94,0.57,0.22);
const incense = vec3f(0.23,0.99,0.80);
const anchor = vec3f(0,0.651,0);

fn swing(t: f32) -> f32 {
    return 0.32*sin(2.4*t)+0.043*cos(1.2*t);
}

fn censer(p: vec3f) -> vec2f {
    let q=vec3f(p.x,p.y+0.45,p.z);
    let r=length(q.xz);
    let dome=length(vec2f(r,q.y*1.07))-0.126;
    let lower=max(dome,q.y-0.003);
    let top=max(dome*0.94,-q.y);
    let f=fxFold(p.xz,14.0);
    let holes=abs(f.y)+0.55*abs(q.y-0.067)-0.016;
    let shell=max(top, -holes*0.84);
    let rim=length(vec2f(r-0.128,abs(q.y-0.004)-0.012))-0.008;
    let band=max(r-0.128,abs(q.y-0.004)-0.012);
    let inlay=abs(q.y+0.051+0.014*sin(87.3*f.y));
    let pendant=length(vec2f(r,(q.y+0.128)*0.64))-0.030;
    let cap=max(r-0.033, abs(q.y-0.118)-0.011);
    var s=vec2f(min(min(lower,shell),min(min(rim,band),min(pendant,cap))),1.0);
    if band<rim && band<0.002 {s.y=2.0;}
    if lower<s.x+0.0001 && inlay>0.003 && q.y< -0.018 && q.y> -0.109 {s.y=2.0;}
    let fire=length(vec2f(r,q.y*1.07))-0.113;
    if fire<s.x {s=vec2f(fire,3);}
    let hanger=length(vec2f(length(p.xy)-0.039,p.z))-0.006;
    s.x=min(s.x,hanger);
    let hook=fxFold(p.xz,3.0);
    let u=fxRotate(-0.307)*vec2f(hook.x,p.y+0.026);
    let link=round((u.y+0.45)/0.019);
    let flip=cos(link*3.14159)<0.0;
    let chainPoint=vec2f(u.x,hook.y);
    let crossSection=select(chainPoint,chainPoint.yx,flip);
    let chain=length(vec2f(length(vec2f(crossSection.x,(u.y+0.45-link*0.019)*0.62))-0.007,crossSection.y))-0.0029;
    let chainBase=length(vec3f(hook.x-0.139,hook.y,q.y))-0.013;
    let links=max(chain,max(p.y+0.022,-0.452-p.y));
    if min(links,chainBase)<s.x {s=vec2f(min(links,chainBase),1);}
    return s;
}

fn vapor(p: vec3f, t: f32) -> vec4f {
    let age=clamp((p.y-0.26)/0.485,0.0,1.0);
    let lag=swing(t-1.72*age);
    let plume=vec2f(0.34*sin(lag)*(1.0-0.33*age),0.058*cos(1.2*(t-1.72*age))+0.028*sin(10.4*age-1.9*t)*age);
    let u=p.xz-plume;
    let q=vec3f(u.x,p.y-0.24*t,u.y)*13.0;
    let eddy=vec2f(noise3(q),noise3(q.zxy+vec3f(9,0,14)))-0.50;
    let path=u+eddy*(0.045+0.127*age);
    let grit=fbm3(q*1.83+vec3f(eddy,0.0)*1.8);
    let width=0.048+age*0.093;
    let r=length(path)/width;
    let tendril=smoothstep(0.18,0.91,grit+0.12*sin(9.2*r+7.2*age));
    let density=exp(-r*r*1.16)*tendril*14.9*(1.0-smoothstep(0.40,1.0,age))*smoothstep(0.251,0.29,p.y);
    let tint=mix(vec3f(0.30,1.0,0.68),vec3f(0.54,0.65,0.99),age);
    return vec4f(tint*density,density);
}

fn censerRay(ro:vec3f, rd:vec3f, t:f32)->vec3f {
    let a=fxRotate(-swing(t));
    let b=fxRotate(0.17*cos(t*1.2));
    let q=ro-anchor;
    let v=vec3f(a*q.xy,q.z);
    let w=vec3f(a*rd.xy,rd.z);
    let o=vec3f(v.x,b*v.yz);
    let d=vec3f(w.x,b*w.yz);
    var color=fxFloor(ro,rd,vec3f(0.094,0.079,0.025),0.24);
    let box=boxRange(o,d,vec3f(-0.165,-0.645,-0.165),vec3f(0.165,0.05,0.165));
    var k=box.x;
    var depth=8.0;
    for(var i=0;i<120 && k<box.y;i++){
        let p=o+k*d;
        let hit=censer(p);
        if hit.x<0.00036 {
            depth=k;
            let e=vec2f(0.00063,-0.00063);
            let n=normalize(e.xyy*censer(p+e.xyy).x+e.yyx*censer(p+e.yyx).x
                          +e.yxy*censer(p+e.yxy).x+e.xxx*censer(p+e.xxx).x);
            let finish=select(brass,vec3f(0.049,0.32,0.28),hit.y>1.5);
            color=fxBrass(n,d,finish)*(0.89+noise3(p*179.0)*0.21);
            if hit.y>2.5 {color=incense*1.28+0.17;}
            let port=fxFold(p.xz,14);
            let rim=abs(port.y)+0.55*abs(p.y+0.383)-0.016;
            let glow=exp(-86.0*abs(rim))*smoothstep(0.04,0.11,length(p.xz));
            color+=incense*(0.46+0.15*sin(3.7*t))*glow;
            if hit.y>1.5 && hit.y<2.5 {color+=vec3f(0.024,0.103,0.091)*smoothstep(-0.58,-0.45,p.y);}
            break;
        }
        k+=hit.x*0.79;
    }
    let bounds=boxRange(ro,rd,vec3f(-0.39,0.251,-0.29),vec3f(0.39,0.758,0.29));
    let span=min(depth,bounds.y)-bounds.x;
    if span>0.0 {
        let ds=span/71.0;
        var fog=vec3f(0.0);
        var trans=1.0;
        for(var i=0;i<71;i++){
            let p=ro+rd*(bounds.x+(f32(i)+0.5)*ds);
            let gas=vapor(p,t);
            let atten=exp(-gas.w*ds);
            fog+=trans*gas.xyz*ds;
            trans*=atten;
        }
        color=fog+trans*color;
    }
    for(var i=0;i<37;i++){
        let f=f32(i);
        let age=fract(f*0.618+0.47*t);
        let orbit=fxPolar(f*2.58+age*3.3)*(0.10+0.095*age);
        let lag=swing(t-age*1.6);
        let spot=vec3f(0.34*sin(lag)+orbit.x,0.23+0.44*age,orbit.y)-ro;
        if dot(spot,rd)<depth {
            color+=mix(brass,incense,age)*sin(3.14159*age)*fxStar(spot,rd,0.0024);
        }
    }
    return color;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let dx=dpdx(rd);
    let dy=dpdy(rd);
    return (censerRay(ro,normalize(rd+0.31*dx+0.12*dy),time)
            +censerRay(ro,normalize(rd-0.23*dx+0.28*dy),time)
            +censerRay(ro,normalize(rd-0.11*dx-0.29*dy),time))/3.0;
}
