// A miniature galleon. Its hull is built from a curved keel and a tapered
// elliptical cross-section. Cloth and rigging share fixed top spars.
fn widthAt(x:f32) -> f32 {
    return 0.106*max(0.0,1.0-pow(abs(x+0.021)*3.23,2.1));
}
fn deckY(x:f32) -> f32 {
    return 0.039+0.053*pow(abs(x)*3.42,2.0);
}
fn deckPart(p:vec3f,t:f32) -> vec2f {
    let y=deckY(p.x);
    let half=widthAt(p.x);
    let ribs=abs(p.z)-half+0.49*max(y-0.023-p.y,0.0);
    let ship=max(max(p.y-y, y-0.117-p.y),max(ribs,abs(p.x)-0.292))*0.67;
    let lip=max(abs(p.y-y)-0.007,max(abs(p.z)-half-0.006,abs(p.x)-0.296))*0.73;
    var hit=vec2f(ship,1.0);
    if lip<ship {hit=vec2f(lip,2);}
    let cabin=fxBox(p-vec3f(-0.213,0.090,0),vec3f(0.048,0.022,0.054))-0.002;
    if cabin<hit.x {hit=vec2f(cabin,6.0);}
    let tile=fxBox(p-vec3f(-0.213,0.118,0),vec3f(0.053,0.004,0.059));
    let trim=max(abs(abs(p.z)-half+0.002)-0.0035,max(abs(p.y-y-0.024)-0.0025,abs(p.x)-0.26))*0.64;
    if min(tile,trim)<hit.x {hit=vec2f(min(tile,trim),2.0);}
    let bow=fxRod(p,vec3f(0.224,0.063,0),vec3f(0.364,0.162,0))-0.005;
    if bow<hit.x {hit=vec2f(bow,2);}
    for(var j=0;j<2;j++){
        let k=f32(j);
        let x=-0.108+0.242*k;
        let top=0.362-0.079*k;
        let mast=fxRod(p,vec3f(x,0.029,0),vec3f(x,top,0))-0.006;
        if mast<hit.x {hit=vec2f(mast,2);}
        let local=p-vec3f(x,top-0.049,0);
        let v=fxRotate(0.47)*local.xz;
        let q=vec3f(v.x,local.y,v.y);
        let span=0.113-0.027*k;
        let lengthY=0.218-0.086*k;
        let spar=fxRod(q,vec3f(-span,0,0),vec3f(span,0,0))-0.0041;
        if spar<hit.x {hit=vec2f(spar,2);}
        let h=clamp(-q.y/lengthY,0.0,1.0);
        let billow=0.053*sin(h*3.14159)*(1.0+0.21*sin(t*4.8-5.0*h+18.0*q.x));
        let cloth=abs(q.z-0.011-billow)-0.0025;
        let hem=lengthY-0.021*(1.0-(q.x/span)*(q.x/span));
        let sail=max(cloth,max(abs(q.x)-span*(1.0-0.19*h),max(q.y+0.004,-q.y-hem)))*0.51;
        if sail<hit.x {hit=vec2f(sail,3.0+k);}
        let pennant=fxBox(local-vec3f(-0.051,0.035,0.016*sin(39.0*local.x+t*5.3)),vec3f(0.052,0.014,0.002))*0.68;
        if pennant<hit.x {hit=vec2f(pennant,5);}
    }
    return hit;
}

fn shipRay(ro:vec3f,rd:vec3f,time:f32) -> vec3f {
    let yaw=fxRotate(0.21+0.27*cos(time*0.71));
    let pitch=fxRotate(0.071*sin(time*2.3));
    let eye=ro-vec3f(0,0.226+0.027*sin(time*1.9),0);
    let a=yaw*eye.xz;
    let b=yaw*rd.xz;
    let o=vec3f(pitch*vec2f(a.x,eye.y),a.y);
    let d=vec3f(pitch*vec2f(b.x,rd.y),b.y);
    let gold=vec3f(1.0,0.55,0.14);
    let opal=vec3f(0.13,0.73,0.94);
    var c=fxFloor(ro,rd,vec3f(0.075,0.055,0.20),0.39);
    let interval=boxRange(o,d,vec3f(-0.322,-0.087,-0.136),vec3f(0.381,0.373,0.136));
    var t=interval.x;
    var limit=6.0;
    for(var i=0;i<124 && t<interval.y;i++){
        let p=o+d*t;
        let hit=deckPart(p,time);
        if hit.x<0.00058 {
            limit=t;
            let e=vec2f(0.0007,-0.0007);
            let n=normalize(e.xyy*deckPart(p+e.xyy,time).x+e.yyx*deckPart(p+e.yyx,time).x
                +e.yxy*deckPart(p+e.yxy,time).x+e.xxx*deckPart(p+e.xxx,time).x);
            let shade=0.27+0.73*abs(dot(n,normalize(vec3f(-0.38,0.67,0.74))));
            if hit.y<1.5 {
                let v=deckY(p.x)-p.y;
                let cell=vec2f((fract(p.x*24.0)-0.5)/24.0,v-0.043);
                let seam=abs(v-0.066);
                c=vec3f(0.063,0.10,0.24)*shade+opal*0.32*fxGlow(v-0.095,0.002);
                c+=gold*(fxGlow(length(cell),0.007)*0.94+fxGlow(seam,0.0018)*0.66);
            } else if hit.y<2.5 {
                c=fxBrass(n,d,gold)+gold*0.15;
                let deck=deckY(p.x);
                if abs(p.y-deck)<0.008 && abs(p.z)<widthAt(p.x)-0.005 {
                    let plank=abs(fract(p.z*41.0)-0.5);
                    let wood=0.54+0.46*noise3(vec3f(p.x*8.0,p.z*142.0,0.0));
                    c=vec3f(0.74,0.335,0.144)*wood*(1.0-0.68*smoothstep(0.39,0.48,plank));
                }
            } else if hit.y<4.5 {
                let k=hit.y-3.0;
                let q=p-vec3f(-0.108+0.242*k,0.313-0.079*k,0);
                let u=(fxRotate(0.47)*q.xz).x/(0.113-0.027*k);
                let h=-q.y/(0.218-0.086*k);
                let silk=0.68+0.25*abs(n.z)+0.071*sin(u*61.0);
                c=mix(vec3f(0.22,0.105,0.56),opal,h)*silk*(0.53+shade*0.65);
                let mark=vec2f(u*0.56,h-0.47);
                let moon=max(length(mark)-0.237,0.21-length(mark-vec2f(0.092,-0.066)));
                let trim=min(abs(abs(u)+0.19*h-0.92),abs(h-0.069));
                c+=gold*(1.0-smoothstep(-0.008,0.014,moon)+0.88*fxGlow(trim,0.013));
            } else if hit.y<5.5 {c=vec3f(0.92,0.09,0.15)*shade;}
            else {
                let window=abs(fract((p.x+p.z)*39.0)-0.5);
                c=vec3f(0.14,0.072,0.21)*shade;
                if window<0.23 && abs(p.y-0.097)<0.009 { c+=gold; }
            }
            break;
        }
        t+=hit.x*0.95;
    }
    for(var i=0;i<22;i++) {
        let x=0.049*f32(i%11)-0.245;
        let foot=vec3f(x,deckY(x),select(-1.0,1.0,i>=11)*(widthAt(x)-0.002));
        let rail=fxTrail(o,d,foot,foot+vec3f(0,0.024,0));
        if rail.z<limit+0.001 {c+=gold*0.70*fxGlow(rail.x,0.0017);}
    }
    for(var j=0;j<4;j++){
        let x=-0.108+0.242*f32(j/2);
        let top=vec3f(x,0.358-0.079*f32(j/2),0);
        let side=select(-1.0,1.0,j%2==0);
        let anchor=vec3f(x+side*0.112,0.048,widthAt(x+side*0.112)*side);
        let s=fxTrail(o,d,top,anchor);
        if s.z<limit {c+=gold*fxGlow(s.x,0.0012)*0.48;}
    }
    for(var j=0;j<7;j++) {
        let seed=f32(j);
        var prev=vec3f(-0.417,-0.097,0);
        for(var i=0;i<=31;i++){
            let age=f32(i)/31.0;
            let f=seed*2.40+age*5.9+time*2.9;
            let p=vec3f(age*0.8-0.415,-0.098+0.032*sin(f)+0.114*pow(age,5.0),cos(f*0.79)*(0.11+0.058*(1.0-age)));
            let line=fxTrail(o,d,prev,p);
            if i>0 && line.z<limit {
                c+=mix(opal,vec3f(0.38,0.13,0.86),0.5+0.5*cos(seed))*fxGlow(line.x,0.003+0.003*sin(f)*sin(f))*pow(sin(age*3.14159),0.76)*(0.52-0.20*pow(abs(line.y-0.5)*2.0,5.0));
            }
            prev=p;
        }
    }
    for(var i=0;i<39;i++){
        let f=f32(i);
        let age=fract(0.26*time+0.618*f);
        let offset=vec3f(0.27-0.65*age,0.50*age-0.087+0.12*sin(7.1*f),0.21*cos(2.40*f+age))-o;
        if dot(offset,d)<limit {c+=gold*fxStar(offset,d,0.0018+0.0016*hash21(vec2f(f,3)))*sin(3.14*age);}
    }
    return c;
}

fn effect(ro:vec3f,rd:vec3f,time:f32) -> vec3f {
    let q=(dpdx(rd)+dpdy(rd))*0.237;
    return 0.5*(shipRay(ro,normalize(rd-q),time)+shipRay(ro,normalize(rd+q),time));
}
