// Rollers retract as the parchment unspools. The paper remains tangent to
// the back of each roll, whose outer radius shrinks as the ends separate.
fn scrollShape(p: vec3f, span: f32, stamp: f32, ink: vec3f) -> vec2f {
    let r=0.065-0.11*span;
    let x=abs(p.x);
    let y=abs(p.y);
    let roll=length(vec2f(y-span,p.z-r));
    let tube=max(roll-r,x-0.212);
    let bow=0.009*(1.0-p.y*p.y/(span*span));
    let sheet=max(abs(p.z-bow)-0.0022,max(x-0.211,y-span));
    let rod=max(roll-0.018,x-0.276);
    let endCap=length(vec2f(x-0.272,roll))-0.025;
    let band=max(roll-r-0.008,abs(x-0.226)-0.012)-0.003;
    let handle=min(rod,min(endCap,band));
    var hit=vec2f(min(tube,sheet),1.0);
    if handle<hit.x {hit=vec2f(handle,2);}
    let disk=p-vec3f(0.123,-0.129,0.024+0.22*(1.0-stamp));
    let edge=length(disk.xy)-0.061-0.004*cos(9.0*atan2(disk.y,disk.x));
    let seal=max(edge,abs(disk.z)-0.012)-0.004;
    if stamp>0.06 && seal<hit.x {hit=vec2f(seal,3);}
    let feather=p-ink;
    let q=fxRotate(-0.79)*feather.xy;
    let u=clamp(q.x/0.262,0.0,1.0);
    let curve=0.041*sin(3.14159*u);
    let pen=max(length(vec2f(q.y-curve,feather.z-0.069*u))-0.004,abs(q.x-0.131)-0.131);
    let barb=abs(q.y-curve);
    let slit=smoothstep(0.5,1.0,sin(194.0*(q.x-barb*0.66)))*0.006;
    let vane=barb-0.044*sin(3.14159*u)*smoothstep(0.18,0.48,u)+slit;
    let blade=max(vane,max(abs(feather.z-0.069*u)-0.0023,abs(q.x-0.158)-0.104));
    if min(blade,pen)<hit.x {hit=vec2f(min(blade,pen),select(5.0,4.0,pen<blade));}
    return hit;
}

fn textInk(uv: vec2f) -> f32 {
    let q=uv*vec2f(58.0,39.0);
    let row=hash21(vec2f(1.0,floor(q.y)));
    let seed=hash21(floor(q));
    let cell=fract(q)-0.5;
    let down=abs(cell.x+cell.y*(seed-0.51)*1.7);
    let bar=abs(abs(cell.y)-0.23);
    let mark=min(down,min(bar+max(0.0,abs(cell.x)-0.23),abs(cell.y-cell.x*seed*2.7)));
    let mask=1.0-smoothstep(0.35,0.43,max(abs(cell.x),abs(cell.y)));
    let s=select(1.0,0.0,seed<0.17 || uv.x>0.09+0.076*row);
    return (1.0-smoothstep(0.018,0.082,mark))*mask*s;
}

fn quest(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let beat=fract(time*0.29);
    let open=smoothstep(0.021,0.183,beat)*(1.0-smoothstep(0.821,0.98,beat));
    let span=0.072+0.202*open;
    let signed=smoothstep(0.20,0.394,beat)*(1.0-smoothstep(0.751,0.834,beat));
    let stamp=smoothstep(0.406,0.50,beat)*(1.0-smoothstep(0.753,0.82,beat));
    let tilt=fxRotate(-0.095+0.041*cos(1.5*time));
    let yaw=fxRotate(0.32*sin(time*1.173));
    let eye=ro-vec3f(0,0.299+0.017*sin(time*2.71),0);
    let u=yaw*eye.xz;
    let v=yaw*rd.xz;
    let o=vec3f(tilt*vec2f(u.x,eye.y),u.y);
    let d=vec3f(tilt*vec2f(v.x,rd.y),v.y);
    let begin=vec2f(-0.142,-0.102);
    let pivot=vec2f(-0.096,-0.149);
    let finish=vec2f(0.019,-0.031);
    let s1=clamp(signed*3.41,0.0,1.0);
    let s2=clamp((signed-0.293)/0.707,0.0,1.0);
    let tip=mix(mix(begin,pivot,s1),finish,s2);
    let fly=1.0-smoothstep(0.126,0.219,beat)+smoothstep(0.39,0.549,beat);
    let ink=vec3f(tip+vec2f(fly*0.122,fly*0.085),0.015+0.12*fly);
    let box=boxRange(o,d,vec3f(-0.38,-0.35,-0.024),vec3f(0.41,0.37,0.281));
    var t=box.x;
    var last=7.0;
    let gold=vec3f(1.0,0.66,0.21);
    let teal=vec3f(0.018,0.78,0.70);
    var color=fxFloor(ro,rd,vec3f(0.23,0.11,0.049),0.28);
    for(var i=0;i<97 && t<box.y;i++){
        let p=o+d*t;
        let hit=scrollShape(p,span,stamp,ink);
        if hit.x<0.00043 {
            last=t;
            let e=vec2f(0.00051,-0.00051);
            let n=normalize(e.xyy*scrollShape(p+e.xyy,span,stamp,ink).x+
               e.yyx*scrollShape(p+e.yyx,span,stamp,ink).x+e.yxy*scrollShape(p+e.yxy,span,stamp,ink).x+
               e.xxx*scrollShape(p+e.xxx,span,stamp,ink).x);
            let light=0.64+0.36*max(0.0,dot(n,normalize(vec3f(-0.64,0.9,0.73))));
            let mat=i32(hit.y);
            color=fxBrass(n,d,gold)+gold*0.093;
            if mat==1 {
                let grain=fbm3(p*30.0)+0.27*noise3(p*241.0);
                let border=max(abs(p.x)-0.181,abs(p.y)-0.199);
                let margin=abs(abs(border)-0.005);
                let line=1.0-smoothstep(0.0,0.0016,margin);
                let fresh=vec3f(1.0,0.824,0.493)*(0.85+grain*0.24);
                let brown=vec3f(0.41,0.16,0.058);
                color=mix(fresh,brown,smoothstep(0.016,0.039,border)*0.71)*light;
                if p.z<0.022 && n.z>0.0 {
                    color*=1.0-line*0.61;
                    if border < -0.014 && p.y>0.024 {
                        let markings=textInk(p.xy);
                        color=mix(color,brown,0.86*markings);
                        color=mix(color,brown,1.0-smoothstep(0.0,0.002,abs(p.y-0.034)));
                    }
                    let a=fxRod(vec3f(p.xy,0.0),vec3f(begin,0.0),vec3f(mix(begin,pivot,s1),0.0));
                    let b=fxRod(vec3f(p.xy,0.0),vec3f(pivot,0),vec3f(mix(pivot,finish,s2),0));
                    let check=min(a,select(1.0,b,s1>0.999));
                    let width=0.011*smoothstep(0.0,0.083,signed);
                    color=mix(color,vec3f(0.018,0.21,0.16),1.0-smoothstep(width,width+0.001,check));
                    color+=teal*0.76*fxGlow(check,0.005)*signed;
                } else if p.z<0.021 && n.z<0.0 {
                    let f=fxFold(fxRotate(-0.31)*p.xy,5.0);
                    let star=abs(0.46*f.x+abs(f.y)-0.045);
                    let imprint=min(star,abs(length(p.xy)-0.123));
                    color=mix(color,brown,0.86*(1.0-smoothstep(0.0,0.0026,imprint)));
                    color*=1.0-line*0.52;
                }
            }
            if mat==3 {
                let q=p.xy-vec2f(0.123,-0.129);
                let v0=fxFold(fxRotate(-0.31416)*q,5.0);
                let shape=abs(0.43*v0.x+abs(v0.y)-0.0127);
                let ridges=min(abs(length(q)-0.044),shape);
                color=vec3f(0.73,0.016,0.044)*light+gold*fxGlow(ridges,0.0019);
            }
            if mat==5 {
                let q=fxRotate(-0.79)*(p-ink).xy;
                let ribs=0.5+0.5*sin(351.0*(q.x-abs(q.y-0.04)*0.73));
                color=mix(vec3f(0.03,0.19,0.38),teal,smoothstep(0.01,0.244,q.x))*(0.62+ribs*0.45);
            }
            break;
        }
        t+=hit.x*0.66;
    }
    let point=ink-o;
    if dot(point,d)<last+0.008 {color+=teal*fxStar(point,d,0.009)*(1.0-fly);}
    let delay=clamp((beat-0.47)*3.83,0.0,1.0);
    for(var j=0;j<31;j++){
        let k=f32(j);
        let radial=fxPolar(k*2.39996);
        let burst=vec3f(0.123,-0.129,0.04)+vec3f(radial,0.23+hash21(vec2f(k,7)))*delay*0.23;
        if dot(burst-o,d)<last {color+=gold*fxStar(burst-o,d,0.0037)*sin(3.14159*delay);}
    }
    return color;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(quest(ro,normalize(rd+footprint),time) + quest(ro,normalize(rd-footprint),time));
}
