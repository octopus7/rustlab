fn unite(a: vec2f, b: vec2f) -> vec2f {
    return select(a,b,b.x<a.x);
}



// Six pointed windows and a steepled cap on a suspended mortuary lamp.
fn cage(p: vec3f) -> vec2f {
    let side=fxFold(p.xz,6.0);
    let r=length(p.xz);
    let u=side.x;
    let v=abs(side.y);
    let y=p.y;
    let width=0.129+0.063*y;
    let wall=abs(u-width)-0.0074;
    let stay=abs(v-width*0.577);
    let edge=length(vec2f(u-width,stay))-0.011;
    let frame=0.62*v+1.86*v*v+abs(y-0.007)-0.156;
    let pane=max(max(wall,-frame),abs(y)-0.157);
    var h=vec2f(min(pane,max(edge,abs(y)-0.157)),1);
    let cornice=length(vec2f(u-width-0.008,frame))-0.0044;
    h=unite(h,vec2f(max(cornice,abs(y)-0.15)*0.79,2));
    let bars=max(abs(u-width)-0.018,abs(abs(y)-0.155)-0.011);
    let deck=max(u-width,abs(abs(y)-0.156)-0.012);
    h=unite(h,vec2f(min(bars,deck),2));
    let lip=max(abs(u-width)-0.021,abs(abs(y)-0.144)-0.004);
    h=unite(h,vec2f(lip,1));
    let panel=max(0.55*(u+(abs(y)-0.165)*1.73-width-0.006),0.164-abs(y));
    h=unite(h,vec2f(panel,1));
    let seam=length(vec2f((u+(abs(y)-0.165)*1.73-width-0.009)*0.51,stay))-0.005;
    h=unite(h,vec2f(max(seam,0.164-abs(y)),2));
    let chain=length(vec2f(r-0.052,abs(y)-0.219))-0.008;
    h=unite(h,vec2f(chain,2));
    let pitch=fxFold(p.xz,24.0);
    let studs=length(vec3f(u-width-0.018,abs(y)-0.155,pitch.y))-0.005;
    h=unite(h,vec2f(studs,3));
    let finial=length(vec2f(r,abs(y)-0.235))-0.03;
    let gem=length(vec2f(r,y+0.268))-0.021;
    h=unite(h,vec2f(finial,2));
    h=unite(h,vec2f(gem,3));
    let bail=length(vec2f(length(p.xy-vec2f(0,0.283))-0.047,p.z))-0.009;
    h=unite(h,vec2f(bail,2));
    let trim=length(vec3f(u-width-0.009,y,v-width*0.577))-0.016;
    return unite(h,vec2f(trim,3));
}

fn lantern(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let yaw=0.31+0.41*cos(time*0.89);
    let tilt=0.16*sin(time*2.08);
    let a=vec3f(cos(yaw),0,sin(yaw));
    let b=vec3f(-a.z,0,a.x);
    let basis=mat3x3f(a*cos(tilt)+vec3f(0,sin(tilt),0),
        vec3f(0,cos(tilt),0)-a*sin(tilt),b);
    let center=vec3f(0.08*sin(time*2.08),0.339+0.024*cos(time*2.59),0);
    let o=(ro-center)*basis;
    let d=rd*basis;
    let spark=vec3f(0.12,0.82,1.16);
    let cobalt=vec3f(0.067,0.186,1.09);
    let brass=vec3f(0.86,0.48,0.18);
    let flicker=0.76+0.24*noise3(vec3f(time*6.8,5,9));
    var color=fxFloor(ro,rd,spark*0.18*flicker,0.28);
    let span=boxRange(o,d,vec3f(-0.21,-0.314,-0.21),vec3f(0.21,0.359,0.21));
    var depth=8.0;
    var t=span.x;
    for(var i=0;i<115 && t<span.y;i++){
        let p=o+t*d;
        let h=cage(p);
        if h.x<0.00047 {
            depth=t;
            let e=vec2f(0.00071,-0.00071);
            let n=normalize(e.xyy*cage(p+e.xyy).x+e.yyx*cage(p+e.yyx).x
                +e.yxy*cage(p+e.yxy).x+e.xxx*cage(p+e.xxx).x);
            let coat=mix(vec3f(0.103,0.135,0.193),brass,step(1.5,h.y));
            let patina=0.64+0.42*fbm3(p*96.0);
            let inside=clamp(dot(n,normalize(-p)),0,1);
            color=fxBrass(n,d,coat)*patina+spark*flicker*inside*exp(-7.1*length(p));
            let q=fxFold(p.xz,6.0);
            let jewel=abs(p.y)+0.74*abs(abs(q.y)-q.x*0.577);
            if h.y==1.0 && abs(p.y)>0.17 {
                let rune=abs(abs(p.y)-0.193)+0.78*abs(q.y);
                color+=spark*fxGlow(rune-0.016,0.0014);
                color+=brass*fxGlow(abs(p.y)-0.211,0.0024);
            }
            if h.y==3.0 {
                color=spark*(0.48+0.49*abs(n.y))+vec3f(0.63)*fxGlow(jewel-0.009,0.002);
            }
            break;
        }
        t+=h.x*0.75;
    }
    let range=boxRange(o,d,vec3f(-0.136,-0.15,-0.136),vec3f(0.136,0.151,0.136));
    let extent=min(depth,range.y)-range.x;
    if extent>0 {
        let ds=extent/58.0;
        for(var k=0;k<58;k++){
            let p=o+(range.x+(f32(k)+0.5)*ds)*d;
            let u=clamp((p.y+0.127)*3.67,0.0,1.0);
            let flame=vec3f(p.x+0.028*sin(7.4*u-time*3.6)*u,p.y,p.z+0.036*cos(9.1*u-time*2.9)*u);
            let f=flame*vec3f(17,8,17)-vec3f(0,2.7*time,0);
            let noise=fbm3(f);
            let turb=fbm3(f*1.96+vec3f(2.5*noise));
            let r=length(flame.xz);
            let thickness=0.066*pow(max(0.0,1.0-u),0.77)*smoothstep(-0.138,-0.074,p.y);
            let rim=thickness-r+0.093*(0.59*noise+0.41*turb-0.49);
            let edge=smoothstep(-0.019,0.018,rim)*(1.0-smoothstep(0.84,1.0,u));
            color+=ds*(spark*(edge*7.9+fxGlow(rim,0.006)*2.9)
                +vec3f(0.82,1.19,1.33)*smoothstep(0.01,0.058,rim)*17.0
                +cobalt*exp(-15.0*r)*3.1);
        }
    }
    color+=spark*fxGlow(fxRay(o+vec3f(0,0.271,0),d),0.013)*0.36;
    color+=cobalt*exp(-43.0*pow(fxRay(o,d),2.0))*0.13;
    // Little revenants circle in opposite directions. Each tail follows
    // the same arc at decreasing radii and at progressively earlier times.
    for(var j=0;j<5;j++){
        let id=f32(j);
        let angle=2.41*id+time*select(1.21,-1.49,j%2==0);
        let dist=0.287+0.032*sin(id*3.71+time*0.97);
        var tail=0.0;
        var prev=vec3f(0);
        for(var k=0;k<=18;k++){
            let u=f32(k)/18.0;
            let t0=angle-u*select(1.26,-1.26,j%2==0);
            let xz=fxPolar(t0)*dist;
            let point=vec3f(xz.x,0.117*sin(t0*2.0+id)+0.137*cos(id*3.28)-0.10*u,xz.y);
            if k>0 {
                let trail=fxTrail(o,d,prev,point);
                if trail.z<depth {
                    tail=max(tail,fxGlow(trail.x,0.0017+0.011*(1.0-u))*(1.0-u));
                }
            }
            if k==0 && dot(point-o,d)<depth {
                color+=vec3f(0.73,1.17,1.32)*fxStar(point-o,d,0.0075);
            }
            prev=point;
        }
        color+=mix(cobalt,spark,id*0.23)*tail*0.65;
    }
    for(var i=0;i<67;i++) {
        let id=f32(i);
        let age=fract(time*0.29+0.618*id);
        let orbit=fxPolar(2.07*id+age*4.6)*(0.191+0.13*hash21(vec2f(5,id)));
        let delta=vec3f(orbit.x,0.607*age-0.312,orbit.y)-o;
        if dot(delta,d)<depth {
            let hue=0.5+0.5*sin(1.78*id);
            color+=mix(spark,vec3f(1.23,0.74,0.28),hue*hue)*fxGlow(fxRay(delta,d),0.0016+0.0013*hue)*sin(3.14159*age);
        }
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(lantern(ro,normalize(rd+e),time)+lantern(ro,normalize(rd-e),time));
}
