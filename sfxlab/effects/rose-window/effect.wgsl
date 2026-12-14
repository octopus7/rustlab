const lead=vec3f(0.97,0.59,0.23);
const lamp=vec3f(1.0,0.78,0.28);

// A petal is hinged at the inner collar; folding its plane rather than
// deforming a screen texture keeps the facets legible from the side.
fn glass(p:vec3f,room:f32)->vec2f {
    let x=p.x;
    let y=abs(p.y);
    let width=min(0.056*sin(13.9*x)+0.002,room);
    let edge=max(max(0.0-x,x-0.221), y-width);
    let inner=abs(length(vec2f(x-0.150,y))-0.031);
    let bar=abs(abs(x-0.072)*0.55+y-0.026);
    let ribs=abs(y-0.031*abs(sin(22.1*x)));
    let dist=min(abs(edge),min(inner,min(bar,ribs)));
    let leaded=max(dist-0.002,abs(p.z)-0.009);
    let slab=max(edge,abs(p.z)-0.005);
    let raised=max(leaded,edge-0.0035);
    var hue=1.0;
    if inner<0.012 {hue=2.0;}
    if bar<0.016 {hue=3.0;}
    if raised<slab {hue=4.0;}
    return vec2f(min(slab,raised),hue);
}

fn panel(p:vec3f,t:f32)->vec2f {
    let r=length(p.xy);
    let strip=length(vec2f(abs(r-0.326)-0.018,p.z))-0.005;
    let base=max(abs(r-0.325)-0.017,abs(p.z)-0.004);
    let cap=length(vec2f(r-0.068,p.z))-0.008;
    let gem=length(vec3f(p.xy,p.z*1.6))-0.061;
    var s=vec2f(min(strip,cap),4);
    if base<s.x {s=vec2f(base,5);}
    if gem*0.6<s.x {s=vec2f(gem*0.6,6);}
    let frame=fxFold(p.xy,24.0);
    let crest=abs(frame.x-0.352)+0.64*abs(frame.y)-0.024;
    let bead=max(crest,abs(p.z)-0.009);
    if bead<s.x {s=vec2f(bead,7);}
    for(var i=0;i<2;i++){
        let layer=f32(i);
        let q=fxFold(fxRotate(layer*0.261799)*p.xy,12.0);
        let phase=0.5+0.5*cos(2.31*t+q.z*0.523599);
        let pitch=select(0.21+0.81*phase,-0.22-0.62*phase,i==1);
        let v=fxRotate(-pitch)*vec2f(q.x-0.077,p.z);
        let local=vec3f(v.x,q.y,v.y);
        let h=glass(local,max(0.005,0.256*q.x-0.005));
        if h.x<s.x {s=vec2f(h.x,select(h.y,h.y+7.0,i==1));}
    }
    return vec2f(s.x*0.65,s.y);
}

fn rosette(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let r=fxRotate(0.36*sin(1.3*t));
    let theta=fxRotate(0.21*t);
    let a=r*ro.xz;
    let b=r*rd.xz;
    let o=vec3f(theta*vec2f(a.x,ro.y-0.311),a.y);
    let d=vec3f(theta*vec2f(b.x,rd.y),b.y);
    var color=fxFloor(ro,rd,vec3f(0.22,0.04,0.10),0.31);
    let bounds=boxRange(o,d,vec3f(-0.39,-0.39,-0.22),vec3f(0.39,0.39,0.22));
    var k=bounds.x;
    var depth=8.0;
    var glow=vec3f(0);
    for(var j=0;j<106 && k<bounds.y;j++){
        let p=o+d*k;
        let h=panel(p,t);
        let radius=length(p.xy);
        let angle=atan2(p.y,p.x);
        if h.x<0.00039 {
            depth=k;
            let e=vec2f(0.00056,-0.00056);
            let n=normalize(e.xyy*panel(p+e.xyy,t).x+e.yyx*panel(p+e.yyx,t).x
                           +e.yxy*panel(p+e.yxy,t).x+e.xxx*panel(p+e.xxx,t).x);
            let flakes=fbm3(p*72.0);
            let glitter=pow(max(0.0,dot(reflect(d,n),normalize(vec3f(0.32,0.62,0.71)))),17.0);
            let lum=0.57+0.31*cos(angle*3.0-2.1*t)+0.40*flakes;
            let rear=h.y>7.5;
            let material=select(h.y,h.y-7.0,rear);
            let ruby=select(vec3f(0.97,0.10,0.29),vec3f(0.13,0.41,1.0),rear);
            color=ruby*lum;
            if material>1.5 {color=vec3f(0.13,0.87,0.73)*lum;}
            if material>2.5 {color=vec3f(1.0,0.47,0.12)*lum;}
            if material>3.5 {color=fxBrass(n,d,lead)*0.63+0.19*lead;}
            if material>4.5 {
                let stripe=fxFold(p.xy,48.0);
                color=vec3f(0.036,0.18,0.5)*lum+lamp*fxGlow(stripe.y,0.0019);
            }
            if material>5.5 {
                let sector=fxFold(p.xy,8.0);
                let star=abs(abs(sector.x-0.032)*0.37+abs(sector.y)-0.009);
                color=vec3f(0.72,0.19,0.08)+lamp*fxGlow(star,0.0021);
            }
            if material>6.5 {
                let outer=fxFold(p.xy,24.0);
                let gem=abs(outer.x-0.352)+0.67*abs(outer.y);
                color=fxBrass(n,d,lead)+0.18*lead;
                if gem<0.011 {color=vec3f(0.15,0.62,0.75)*lum;}
            }
            color+=vec3f(0.81,0.71,0.57)*glitter;
            break;
        }
        let ds=0.84*h.x;
        glow+=mix(vec3f(0.55,0.16,0.12),vec3f(0.11,0.32,0.72),smoothstep(0.20,0.36,radius))*exp(-h.x*113.0)*ds;
        k+=ds;
    }
    for(var j=0;j<12;j++){
        let theta=f32(j)*fxTau/12.0;
        let v=fxPolar(theta);
        let tip=vec3f(v*0.355,0)-o;
        let k=0.5+0.5*cos(theta*2.0+3.1*t);
        if dot(tip,d)<depth+0.024 {color+=lamp*fxStar(tip,d,0.003+0.0023*k);}
    }
    for(var i=0;i<27;i++){
        let f=f32(i);
        let h=fract(f*0.618034+t*0.41);
        let dir=fxPolar(f*2.38+h*0.96);
        let point=vec3f(dir*(0.08+0.32*h),0.12+0.13*sin(f+h*3.3))-o;
        if dot(point,d)<depth {
            color+=mix(lamp,vec3f(0.42,0.91,1),h)*fxGlow(fxRay(point,d),0.0026)*sin(3.14159*h);
        }
    }
    return color+glow*3.1;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let dx=(dpdx(rd)+dpdy(rd))*0.24;
    return 0.5*(rosette(ro,normalize(rd+dx),time)+rosette(ro,normalize(rd-dx),time));
}
