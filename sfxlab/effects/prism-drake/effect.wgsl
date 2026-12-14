fn oval(p: vec3f, r: vec3f) -> f32 {
    let q=p/r;
    let l=length(q);
    return l*(l-1.0)/max(0.00001,length(q/r));
}

fn nearer(hit: vec2f, d: f32, material: f32) -> vec2f {
    return select(hit,vec2f(d,material),d<hit.x);
}

fn chin(t: f32) -> vec3f {
    return vec3f(0,0.10+0.018*cos(t*2.47),0.138);
}

// Shift the two folds around the wing wrist as the dragon hovers.
fn wing(p: vec3f,t: f32) -> vec3f {
    let x=abs(p.x);
    let q=fxRotate(-0.59*sin(5.3*t-2.55)-0.21)*vec2f(x-0.054,p.y-0.045);
    return vec3f(q.x,q.y-0.039*sin(4.4*t-8.0*q.x),p.z+0.235*q.x);
}

fn shape(p: vec3f,t: f32) -> vec2f {
    let q=vec3f(abs(p.x),p.yz);
    let h=q-chin(t);
    var hit=vec2f(oval(p,vec3f(0.089,0.129,0.119)),1);
    hit=nearer(hit,fxRod(q,vec3f(0,0.022,0.041),chin(t))-0.066,1);
    hit=nearer(hit,oval(h,vec3f(0.108,0.089,0.097)),1);
    let mouth=h-vec3f(0,-0.024,0.091);
    hit=nearer(hit,oval(mouth-vec3f(0,0.006,0),vec3f(0.078,0.039,0.073)),2);
    let jaw=0.051+0.009*cos(2.47*t);
    hit=nearer(hit,oval(mouth+vec3f(0,jaw,0),vec3f(0.057,0.017,0.062)),1);
    hit=nearer(hit,oval(h-vec3f(0.076,0.013,0.060),vec3f(0.027,0.028,0.023)),3);
    let horn=fxRod(h,vec3f(0.060,0.050,-0.01),vec3f(0.102,0.173,-0.102))-0.030+0.019*(h.y-0.05)/0.086;
    hit=nearer(hit,horn,4);
    let frill=fxRod(h,vec3f(0.081,-0.006,0.012),vec3f(0.153,0.028,-0.057))-0.026+0.30*(h.x-0.08);
    hit=nearer(hit,frill,5);
    let foot=vec3f(0.083,-0.152,0.067+0.017*sin(t*5.3));
    hit=nearer(hit,fxRod(q,vec3f(0.057,-0.034,0),foot)-0.022,1);
    hit=nearer(hit,oval(q-foot,vec3f(0.025,0.024,0.041)),4);
    let claw=vec3f(0.119,-0.021,0.145+0.01*sin(t*5.3));
    hit=nearer(hit,fxRod(q,vec3f(0.056,0.001,0.051),claw)-0.017,1);
    hit=nearer(hit,oval(q-claw,vec3f(0.018,0.016,0.023)),4);
    let w=wing(q,t);
    let elbow=vec3f(0.178,0.114,0.021);
    let end=vec3f(0.304,0.067,-0.066);
    let bone=min(fxRod(w,vec3f(0),elbow),fxRod(w,elbow,end))-0.009;
    let silhouette=min(w.x,0.302-w.x);
    let surface=0.114-0.634*max(0.0,0.178-w.x)-0.373*max(0.0,w.x-0.178);
    let rib=rimlet(w);
    let leading=min(0.118*w.x,0.021-0.69*(w.x-0.178));
    let gap=leading-w.z;
    let shape2=max(-gap,-w.z-0.166+0.032*cos(2.0*3.141593*rib));
    let membrane=max(max(shape2,-silhouette),abs(w.y-surface+0.47*gap+0.013*cos(6.283185*rib)*smoothstep(0.0,0.060,gap))-0.005);
    hit=nearer(hit,bone*0.72,4);
    hit=nearer(hit,membrane*0.36,6);
    let u=clamp((-p.z-0.056)/0.295,0.0,1.0);
    let tail=vec3f(-0.096*u*sin(2.71*t-3.0*u),-0.17*u+0.124*u*u*cos(3.4*t),-0.056-0.295*u);
    hit=nearer(hit,(length(p-tail)-0.049+0.044*u)*0.54,1);
    return hit;
}

fn rimlet(p: vec3f) -> f32 {
    return abs(fract(p.x*14.0+p.z*1.29)-0.5);
}
fn surfaceNormal(p: vec3f, t: f32) -> vec3f {
    let e=vec2f(0.00047,-0.00047);
    return normalize(e.xyy*shape(p+e.xyy,t).x+e.yyx*shape(p+e.yyx,t).x+
        e.yxy*shape(p+e.yxy,t).x+e.xxx*shape(p+e.xxx,t).x);
}

fn scene(ro: vec3f,rd:vec3f,time:f32) -> vec3f {
    let turn=fxRotate(-0.69+0.24*sin(time*1.32));
    let eye=(ro-vec3f(0.048,0.33+0.023*cos(time*5.3),-0.028))*1.105;
    let a=turn*eye.xz;
    let b=turn*rd.xz;
    let o=vec3f(a.x,eye.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let bounds=boxRange(o,d,vec3f(-0.40,-0.35,-0.38),vec3f(0.40,0.45,0.32));
    var t=bounds.x;
    var last=10.0;
    var col=fxFloor(ro,rd,vec3f(0.14,0.021,0.27),0.37);
    let gold=vec3f(1.0,0.67,0.22);
    let amethyst=vec3f(0.49,0.18,0.91);
    let cyan=vec3f(0.16,0.86,1.0);
    for(var i=0;i<150 && t<bounds.y;i++){
        let p=o+d*t;
        let hit=shape(p,time);
        if hit.x<0.00038 {
            let n=surfaceNormal(p,time);
            let h=vec3f(abs(p.x),p.yz)-chin(time);
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let light=0.50+0.44*max(0.0,dot(n,normalize(vec3f(0.58,0.79,0.52))));
            last=t;
            if hit.y<2.5 {
                let vy=p.y*54.0;
                let tile=fract(vec2f(atan2(n.x,n.z)*4.77465+0.5*floor(vy),vy))-0.5;
                let scales=fxGlow(tile.y-0.93*tile.x*tile.x,0.074);
                let belly=smoothstep(0.063,0.094,p.z)*smoothstep(0.016,0.072,-p.y);
                col=light*mix(amethyst,gold,belly)*(0.84+0.24*scales);
                col+=fxBrass(n,d,amethyst)*0.28;
                if hit.y>1.5 {
                    let nostril=length(h.xz-vec2f(0.04,0.117));
                    col*=0.36+0.64*smoothstep(0.007,0.010,nostril);
                }
            } else if hit.y==3.0 {
                let iris=h.xy-vec2f(0.081,0.013);
                col=vec3f(0.04,0.004,0.10)+gold*fxGlow(length(iris)-0.016,0.0064);
                col+=vec3f(1.0)*fxGlow(length(iris-vec2f(0.004,0.008)),0.0032);
            } else if hit.y==4.0 {col=fxBrass(n,d,gold);}
            else if hit.y==5.0 {col=cyan*light;}
            else {
                let w=wing(p,time);
                let strip=rimlet(w);
                col=mix(amethyst,cyan,0.48+0.45*cos(strip*6.28+3.8*w.x+time))*light;
                col+=gold*fxGlow(strip,0.037);
            }
            col+=cyan*0.45*rim;
            break;
        }
        t+=hit.x*0.77;
    }
    let source=chin(time)+vec3f(0,-0.057,0.147);
    if dot(source-o,d)<last+0.025 {col+=cyan*fxGlow(fxRay(source-o,d),0.019);}
    for(var j=0;j<51;j++){
        let k=f32(j);
        let u=fract(1.36*time+k*0.61803398);
        let v=fxPolar(k*3.58+u*3.1)*u*(0.026+0.126*hash21(vec2f(2,k)));
        let particle=source+vec3f(v.x,v.y-u*0.115-0.09*u*u,0.25*u);
        let delta=particle-o;
        let depth=dot(delta,d);
        if depth>last {continue;}
        let dist=fxRay(delta,d);
        if dist>0.07 {continue;}
        let q=delta-d*depth;
        let key=fxRotate(k+u*7.7)*q.xy;
        let gem=dot(abs(vec3f(key,q.z)),vec3f(1.0,0.61,0.84));
        let tint=mix(cyan,select(gold,amethyst,j%2==0),smoothstep(0.17,0.54,u));
        col+=tint*fxGlow(gem,0.004+0.004*hash21(vec2f(k,0.94)))*sin(3.14159*u);
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
