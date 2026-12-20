// Coordinates in the moving book. X spans both leaves, Y follows the
// binding, and Z points out of the paper. Every leaf rotates about the spine.
fn pagePoint(p: vec3f, angle: f32) -> vec3f {
    let q=fxRotate(-angle)*p.xz;
    return vec3f(q.x,p.y,q.y);
}

fn binding(p: vec3f, angle: f32) -> vec2f {
    let q=pagePoint(vec3f(abs(p.x),p.y,p.z),0.20);
    let hinge=length(q.xz-vec2f(0,-0.032))-0.046;
    let cover=fxBox(q-vec3f(0.155,0,-0.071),vec3f(0.157,0.228,0.009))-0.005;
    let corners=fxBox(vec3f(q.x-0.282,abs(q.y)-0.202,q.z+0.071),vec3f(0.036,0.033,0.017))-0.003;
    let strap=max(hinge-0.005,abs(abs(p.y)-0.17)-0.015);
    var hit=vec2f(min(max(hinge,abs(p.y)-0.23),cover),1.0);
    if min(corners,strap)<hit.x {hit=vec2f(min(corners,strap),2);}
    let curve=0.016*sin(q.x*10.6);
    let block=fxBox(q-vec3f(0.155,0,curve-0.024),vec3f(0.143,0.214,0.033))-0.002;
    if block<hit.x {hit=vec2f(block,3);}
    let leaf=pagePoint(p,angle);
    let ripple=0.039*sin(leaf.x*11.0)*sin(angle);
    let page=fxBox(leaf-vec3f(0.15,0,ripple+0.011*cos(angle)),vec3f(0.146,0.212,0.0015));
    if page<hit.x {hit=vec2f(page,4);}
    return hit;
}

fn glyph(q: vec2f, seed: f32) -> f32 {
    let p=vec2f(q.x, q.y*select(1.0,-1.0,seed>0.5));
    let a=abs(p.x+0.28);
    let b=abs(abs(p.y+0.11)-p.x*0.64-0.18);
    let c=abs(length(p-vec2f(0.12,0.18))-0.21);
    let diamond = abs(abs(p.x)+abs(p.y)-0.34);
    let fork = abs(p.y + 0.16 - abs(p.x)*1.4);
    let hook = abs(length(vec2f(p.x,p.y+0.12))-0.226);
    var shape = select(min(a,b),min(c,abs(p.x-p.y*0.56)),fract(seed*2.0)>0.5);
    if seed < 0.22 { shape = min(diamond,abs(p.x)); }
    if seed > 0.74 { shape = min(fork,max(abs(p.x),p.y+0.08)); }
    if seed > 0.43 && seed < 0.59 { shape = min(hook,abs(abs(p.x)-0.205)); }
    return (1.0-smoothstep(0.035,0.088,shape))*(1.0-smoothstep(0.33,0.45,max(abs(p.x),abs(p.y))));
}

fn parchment(leaf: vec3f, page: bool, t: f32) -> vec3f {
    let q=leaf.xy;
    let grain=noise3(leaf*367.0);
    let uv=vec2f(q.x-0.154,q.y);
    let edge=max(abs(uv.x)-0.117,abs(uv.y)-0.189);
    let border=abs(abs(edge)-0.004);
    let tile=uv*vec2f(63.0,43.0);
    let seed=hash21(floor(tile));
    let ink=glyph(fract(tile)-0.5,seed)*select(1.0,0.0,seed<0.125);
    let patina=0.87+grain*0.08+0.11*noise3(leaf*36.0);
    let aged=mix(vec3f(1.0,0.82,0.51),vec3f(0.65,0.30,0.11),smoothstep(-0.012,0.035,edge));
    var c=aged*patina*(0.53+0.47*smoothstep(0.013,0.071,q.x));
    if abs(uv.x)>0.140 || abs(uv.y)>0.211 {
        return c*(0.66+0.25*sin(leaf.z*1337.0));
    }
    if edge<0.0 {
        let seal=length(uv);
        if seal<0.081 && !page {
            let a=fxFold(uv,8.0);
            let star=abs(abs(a.x-0.041)*0.52+abs(a.y)-0.014);
            let line=min(star,min(abs(seal-0.068),abs(seal-0.073)));
            c=mix(c,vec3f(0.40,0.09,0.07),1.0-smoothstep(0.0009,0.0024,line));
            c+=vec3f(0.23,0.76,0.85)*fxGlow(line,0.002)*(0.61+0.25*sin(t*2.0));
        } else {
            c=mix(c,vec3f(0.20,0.057,0.042),ink*0.91);
        }
    }
    if border<0.0013 {c*=vec3f(0.58,0.26,0.12);}
    return c;
}

fn readBook(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let spin=fxRotate(0.16+0.23*sin(time*0.81));
    let tilt=fxRotate(0.83+0.08*cos(time*0.79));
    let eye=ro-vec3f(0,0.246+0.025*sin(time*1.9),0);
    let u=spin*eye.xz;
    let v=spin*rd.xz;
    let o=vec3f(u.x,tilt*vec2f(eye.y,u.y));
    let d=vec3f(v.x,tilt*vec2f(rd.y,v.y));
    let angle=0.22+2.70*smoothstep(0.1,0.94,fract(time*0.326));
    var color=fxFloor(ro,rd,vec3f(0.12,0.058,0.026),0.36);
    let hit=boxRange(o,d,vec3f(-0.35,-0.25,-0.12),vec3f(0.35,0.25,0.35));
    var t=hit.x;
    var last=8.0;
    for(var i=0;i<93 && t<hit.y;i++){
        let p=o+d*t;
        let dist=binding(p,angle);
        if dist.x<0.00049 {
            let e=vec2f(0.00042,-0.00042);
            let n=normalize(e.xyy*binding(p+e.xyy,angle).x+e.yyx*binding(p+e.yyx,angle).x
                    +e.yxy*binding(p+e.yxy,angle).x+e.xxx*binding(p+e.xxx,angle).x);
            last=t;
            let light=0.48+0.51*abs(n.z)+0.08*n.x;
            if dist.y>2.5 {
                let leaf=select(pagePoint(vec3f(abs(p.x),p.y,p.z),0.20),pagePoint(p,angle),dist.y>3.5);
                color=parchment(leaf,dist.y>3.5,time)*light;
            } else {
                let leather=vec3f(0.30,0.057,0.055)*(0.53+0.48*noise3(p*159.0));
                color=fxBrass(n,d,select(leather,vec3f(1.0,0.60,0.18),dist.y>1.5));
                let cover=pagePoint(vec3f(abs(p.x),p.y,p.z),0.20);
                if dist.y<1.5 && cover.z < -0.078 {
                    let gold=vec3f(1.0,0.68,0.29);
                    let uv=cover.xy - vec2f(0.163,0.0);
                    let edge=max(abs(uv.x)-0.124,abs(uv.y)-0.195);
                    let petals=fxFold(uv,8.0);
                    let filigree=min(abs(length(uv)-0.087),abs(abs(petals.x-0.051)*0.57+abs(petals.y)-0.023));
                    color+=gold*0.51*fxGlow(min(filigree,abs(abs(edge)-0.004)),0.00135);
                }
                if dist.y>1.5 {
                    let bevel=abs(length(vec2f(cover.x-0.284,abs(cover.y)-0.203))-0.014);
                    color*=0.76+0.29*noise3(p*130.0);
                    color+=vec3f(0.7,0.52,0.18)*fxGlow(bevel,0.0015);
                }
            }
            break;
        }
        t+=dist.x*0.71;
    }
    for(var i=0;i<27;i++){
        let k=f32(i);
        let phase=fract(0.31*time+k*0.618);
        let a=k*2.13+phase*2.7;
        let s=fxPolar(a)*(0.11+0.13*phase);
        let offset=vec3f(s.x,0.054+0.392*phase,s.y)-eye;
        let l=dot(offset,rd);
        if l>last {continue;}
        let q=offset-l*rd;
        let w=length(q);
        if w>0.075 {continue;}
        let seed=hash21(vec2f(k,1));
        let tangent=normalize(vec3f(rd.z,0,-rd.x)+vec3f(0.0001,0,0));
        let mark=vec2f(dot(q,tangent),dot(q,cross(rd,tangent)));
        let ink=glyph(fxRotate(0.6*sin(a))*mark/0.037,seed);
        color+=vec3f(0.19,0.78,1.0)*sin(3.14159*phase)*(1.54*ink+0.34*exp(-w*49.0));
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let dx = dpdx(rd);
    let dy = dpdy(rd);
    return (readBook(ro, normalize(rd + 0.27*dx - 0.13*dy), time)
          + readBook(ro, normalize(rd - 0.26*dx - 0.23*dy), time)
          + readBook(ro, normalize(rd + 0.02*dx + 0.34*dy), time))/3.0;
}
