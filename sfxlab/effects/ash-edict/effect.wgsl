// Held between two turned spindles. The cloth bends in local space and the
// char front eats into it, exposing a moving strip of incandescent fibres.
fn bow(u: vec2f, t: f32) -> f32 {
    return 0.037*sin(6.1*u.y+0.84+0.48*sin(t*1.75))
          +0.013*sin(23.0*u.x+14.0*u.y-2.4*t)*(1.0-smoothstep(0.10,0.26,abs(u.y)));
}

fn edge(q: vec2f, t: f32) -> f32 {
    let grain=fbm3(vec3f(q*24.0,0.12*t));
    let sweep=0.126*sin(t*1.31+0.74)-0.125;
    return q.y-sweep-0.16*q.x-0.112*(grain-0.5);
}

fn edict(p: vec3f,t: f32) -> vec2f {
    let base=bow(vec2f(0,sign(p.y)*0.257),t);
    let center=vec2f(abs(p.y)-0.257,p.z-base);
    let r=length(center);
    let spool=max(r-0.027,abs(p.x)-0.182);
    let shaft=max(r-0.016,abs(p.x)-0.246);
    let brass=max(r-0.037,abs(abs(p.x)-0.189)-0.012);
    let bead=length(vec2f(abs(p.x)-0.232,r))-0.028;
    let endcap=min(min(shaft,brass),bead);
    let cord = min(abs(abs(p.x)-0.204)-0.002,abs(abs(p.x)-0.216)-0.002);
    let thread = max(max(cord,abs(p.z-bow(vec2f(0,p.y),t))-0.0014),abs(p.y)-0.254);
    let material=max(abs(p.x)-0.18,abs(p.y)-0.26);
    let hull=max(material,0.79*abs(p.z-bow(p.xy,t))-0.0019);
    let cutout=max(hull,-edge(p.xy,t)*0.38);
    let charred=max(hull,p.y+0.235);
    var h=vec2f(min(cutout,charred),1.0);
    if spool<h.x {h=vec2f(spool,2.0);}
    if endcap<h.x {h=vec2f(endcap,3.0);}
    if thread<h.x {h=vec2f(thread*0.72,4.0);}
    return h;
}

fn ink(q:vec2f,t:f32) -> vec3f {
    let edgeDist=edge(q,t);
    let grain=noise3(vec3f(q*195.0,6.7));
    let fibres=fbm3(vec3f(q*17.0,9.3));
    let grainColor=vec3f(1.0,0.78,0.47)*(0.54+0.28*fibres+0.12*grain);
    let trim=abs(abs(q.x)-0.159);
    let line=abs(trim-0.005);
    let stain=abs(fbm3(vec3f(q*35.0,5.0))-0.49);
    var col=grainColor*(0.89+0.11*smoothstep(0.0,0.16,stain));
    let p=q-vec2f(0,0.100);
    // The central seal is a ring of seven flames and a hot lozenge.
    let v=fxFold(p,7.0);
    let ring=min(abs(length(p)-0.097),abs(length(p)-0.104));
    let curl=abs(0.023*sin(38.0*v.x+0.59)+v.y);
    let fire=max(curl-0.009+0.12*(v.x-0.069),abs(v.x-0.066)-0.021);
    let chip=abs(abs(p.x)+0.6*abs(p.y)-0.021);
    let symbol=min(ring,min(fire,chip));
    let glyph=max(abs(length(p)-0.084)-0.04,symbol);
    let mask=min(min(line,abs(abs(q.y)-0.221)),min(glyph,chip));
    col=mix(col,vec3f(0.38,0.034,0.018),1.0-smoothstep(0.0009,0.0031,mask));
    col+=vec3f(0.71,0.20,0.012)*fxGlow(abs(mask),0.0019)*(0.59+0.45*sin(4.0*t+q.y*34.0));
    if q.y< -0.017 && abs(q.x)<0.129 {
        let tile=q*vec2f(31.0,27.0);
        let id=floor(tile);
        let f=fract(tile)-0.5;
        let seed=hash21(id);
        let u=fxRotate(1.570796*floor(4.0*seed))*f;
        let shape=min(abs(u.x+0.22),abs(abs(u.y)-0.83*(u.x+0.33)));
        let stamp=(1.0-smoothstep(0.038,0.084,shape))*(1.0-smoothstep(0.29,0.42,max(abs(u.x),abs(u.y))));
        col=mix(col,vec3f(0.29,0.052,0.030),stamp);
    }
    let cinder=abs(edgeDist);
    let burnt=vec3f(0.097,0.04,0.032)*(0.47+grain*0.51);
    col=mix(burnt,col,smoothstep(0.007,0.047,cinder));
    col+=vec3f(1.67,0.39,0.021)*fxGlow(cinder,0.0058);
    return col;
}

fn trace(ro:vec3f,rd:vec3f,time:f32) -> vec3f {
    let rot=fxRotate(0.39*sin(time*0.91)-0.05);
    let lean=fxRotate(0.18*cos(time*1.79));
    let eye=ro-fxCenter-vec3f(0,0.028+0.022*sin(time*2.2),0);
    let xz=rot*eye.xz;
    let v=rot*rd.xz;
    let o=vec3f(lean*vec2f(xz.x,eye.y),xz.y);
    let d=vec3f(lean*vec2f(v.x,rd.y),v.y);
    let bounds=boxRange(o,d,vec3f(-0.274,-0.31,-0.102),vec3f(0.274,0.31,0.102));
    var t=bounds.x;
    var depth=11.0;
    var col=fxFloor(ro,rd,vec3f(0.12,0.053,0.024),0.31);
    for(var i=0;i<96 && t<bounds.y;i++){
        let p=o+t*d;
        let h=edict(p,time);
        if h.x<0.00039 {
            depth=t;
            let e=vec2f(0.00046,-0.00046);
            let n=normalize(e.xyy*edict(p+e.xyy,time).x+e.yyx*edict(p+e.yyx,time).x
                +e.yxy*edict(p+e.yxy,time).x+e.xxx*edict(p+e.xxx,time).x);
            let light=0.52+0.42*abs(n.z)+0.24*n.y-0.24*n.x;
            if h.y<1.5 {
                col=ink(p.xy,time)*light;
                if p.y< -0.231 {col*=0.32;}
            } else if h.y<2.5 {
                let paper=vec3f(0.95,0.67,0.32)*light;
                col=paper*(0.72+0.28*noise3(p*126.0));
                col=mix(col,vec3f(0.20,0.017,0.029),smoothstep(0.117,0.12,abs(p.x)));
            } else {
                col=fxBrass(n,d,vec3f(0.95,0.55,0.18));
                if abs(p.x)>0.245 {col*=vec3f(0.18,0.81,0.78);}
                if h.y>3.5 {col+=vec3f(0.41,0.16,0.012)*(0.73+0.27*sin(p.y*76.0-time*5.0));}
            }
            break;
        }
        t+=h.x*0.81;
    }
    let span=boxRange(o,d,vec3f(-0.21,-0.29,-0.108),vec3f(0.21,0.182,0.108));
    let ds=(min(span.y,depth)-span.x)/36.0;
    if ds>0.0 {
        var glow=vec3f(0);
        var trans=1.0;
        for(var j=0;j<36;j++){
            let p=o+d*(span.x+(f32(j)+0.5)*ds);
            let limit=edge(p.xy,time);
            let plane=abs(p.z-bow(p.xy,time));
            let noise=fbm3(22.0*p-vec3f(0,9.0*time,0));
            let envelope=1.0-smoothstep(0.151,0.20,abs(p.x));
            let distance=length(vec2f(limit*0.59-0.016,plane*0.71));
            let heat=smoothstep(0.0,0.032,0.020-distance+0.062*(noise-0.5))*envelope;
            let opacity=1.0-exp(-68.0*heat*ds);
            glow+=trans*opacity*vec3f(1.37,0.19+0.51*heat,0.047);
            trans*=1.0-opacity;
        }
        col=glow+col*trans;
    }
    for(var j=0;j<92;j++){
        let k=f32(j);
        let seed=hash21(vec2f(k,1.31));
        let age=fract(time*(0.53+0.48*seed)+k*0.621);
        let x=0.34*(hash21(vec2f(k,2.19))-0.5);
        let gap=edge(vec2f(x,0.126*sin(time*1.31+0.74)-0.125),time);
        let y=0.126*sin(time*1.31+0.74)-0.125-gap;
        let xy=vec2f(x,y)+age*vec2f(0.17*sin(age*5.0+k),0.19+0.22*seed);
        let point=vec3f(xy,bow(vec2f(x,y),time)+age*sin(3.1*k)*0.22);
        let delta=point-o;
        if dot(delta,d)>depth+0.015 {continue;}
        let dist=fxRay(delta,d);
        let intensity=(0.41+sin(3.14159*age))*(1.0-age)*smoothstep(0.0,0.056,age);
        col+=vec3f(1.0,0.42+0.37*seed,0.061)*intensity*fxGlow(dist,0.0017+0.0036*seed);
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (trace(ro, normalize(rd + offset), time)
                + trace(ro, normalize(rd - offset), time));
}
