// Hexagonally packed cones with smooth capillary necks. The nearest
// lattice site alone is not sufficient at unequal spike heights, so blend
// cones from both offset rectangular lattices.
fn softJoin(a:f32,b:f32,k:f32)->f32 {
    let h=max(k-abs(a-b),0.0);
    return min(a,b)-0.25*h*h/k;
}

fn uplift(site:vec2f,t:f32)->f32 {
    let r=length(site);
    let wave=0.5+0.5*cos(19.0*r-3.8*t+site.x*4.8);
    return (0.44+0.18*wave)*(1.0-smoothstep(0.0,0.386,r))*(0.64+0.36*wave);
}

fn needle(p:vec3f,site:vec2f,t:f32)->f32 {
    let h=uplift(site,t)*(1.0-smoothstep(0.242,0.301,length(site)));
    let bend=site*min(p.y,0.55)*0.31;
    let radius=length(p.xz-site-bend);
    let neck=sqrt(radius*radius+0.000144)-0.012;
    let cone=neck+(p.y-h)*0.070;
    return mix(cone,0.032,smoothstep(0.049,0.071,radius));
}

fn mercury(p:vec3f,time:f32) -> f32 {
    let pitch=vec2f(0.116,0.20092);
    let q=p.xz/(1.0+clamp(p.y,0.0,0.55)*0.31);
    let first=round(q/pitch)*pitch;
    let second=(round(q/pitch-0.5)+0.5)*pitch;
    let a=needle(p,first,time);
    let b=needle(p,second,time);
    let radius=length(p.xz);
    let drop=0.035*sin(43.0*radius-time*3.7);
    let face=max((p.y-0.024-0.011*exp(-6.0*radius)-drop*0.16)*0.59,radius-0.347);
    return softJoin(softJoin(a,b,0.018),face,0.065);
}

fn chrome(n:vec3f,d:vec3f,p:vec3f,t:f32) -> vec3f {
    let r=reflect(d,n);
    let sky=smoothstep(0.12,0.9,r.y);
    let edge=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
    let warm=exp(-15.0*abs(r.y+0.14));
    let blade=pow(max(0.0,dot(r,normalize(vec3f(-0.62,0.19,0.24)))),18.0);
    let panel=(1.0-smoothstep(0.03,0.10,abs(r.x+0.14)))*abs(r.z);
    let strip=exp(-18.0*(r.y-0.25)*(r.y-0.25))*pow(abs(r.z),1.3);
    let colorShift=0.5+0.5*cos(vec3f(0,2,4)+7.0*r.y+21.0*p.y-2.12*t);
    var c=vec3f(0.058,0.061,0.094)+vec3f(0.26,0.34,0.45)*sky;
    c+=vec3f(0.93,0.47,0.18)*warm+vec3f(0.68,0.86,1.0)*(blade+panel*0.81+strip*0.64);
    c+=colorShift*(0.091+0.18*edge);
    return c;
}

fn metalRay(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let turn=fxRotate(0.67*time);
    let q=turn*ro.xz;
    let v=turn*rd.xz;
    let o=vec3f(q.x,ro.y-0.049,q.y);
    let d=vec3f(v.x,rd.y,v.y);
    let span=boxRange(o,d,vec3f(-0.404,-0.049,-0.404),vec3f(0.404,0.67,0.404));
    let amber=vec3f(1.0,0.33,0.041);
    let cyan=vec3f(0.21,0.86,0.91);
    var t=span.x;
    var depth=10.0;
    var col=fxFloor(ro,rd,vec3f(0.041,0.092,0.17),0.37);
    for(var i=0;i<142 && t<span.y;i++){
        let p=o+t*d;
        let r=length(p.xz);
        let field=max(mercury(p,time),r-0.325);
        let ring=length(vec2f(r-0.339,p.y-0.035))-0.017;
        let cup=max(abs(p.y+0.013)-0.030,r-0.35);
        let shape=min(min(cup,ring),field);
        if shape<0.00059 {
            depth=t;
            if shape==field && r<0.338 {
                let e=vec2f(0.0016,-0.0016);
                let px=p+0.84*shape*d;
                let n=normalize(e.xyy*mercury(px+e.xyy,time)+e.yyx*mercury(px+e.yyx,time)
                    +e.yxy*mercury(px+e.yxy,time)+e.xxx*mercury(px+e.xxx,time));
                let clear=smoothstep(0.01,0.14,p.y);
                col=chrome(n,d,p,time)*(0.54+clear*0.6);
                col+=amber*exp(-abs(p.y-0.032)*39.0)*0.48;
            } else {
                col=mix(vec3f(0.088,0.088,0.17),cyan,fxGlow(p.y-0.020,0.003)*0.61);
                col+=amber*fxGlow(p.y+0.032,0.0025);
                col+=cyan*fxGlow(r-0.339,0.0028)*smoothstep(0.018,0.052,p.y);
            }
            break;
        }
        t+=shape*0.72;
    }
    for(var k=0;k<19;k++){
        let idx=f32(k);
        let first=fxPolar((idx+select(0.0,0.5,k>=12))*fxTau/6.0);
        let site=select(first*0.116,first*select(0.232,0.20092,k>=12),k>=6);
        let coord=select(site,vec2f(0),k==18);
        let level=uplift(coord,time);
        let age=fract(idx*0.618+time*0.93);
        let height=level+0.025+age*0.105;
        let pos=coord*(1.0+0.31*height);
        let delta=vec3f(pos.x,height,pos.y)-o;
        if dot(delta,d)<depth {
            let w=0.004+0.002*sin(idx);
            col+=mix(cyan,amber,age)*fxStar(delta,d,w)*sin(3.14159*age);
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (metalRay(ro, normalize(rd + offset), time)
                + metalRay(ro, normalize(rd - offset), time));
}
