fn cup(p: vec3f) -> vec2f {
    let r=length(p.xz);
    let shape=abs(r-0.101+0.158*p.y)-0.0062;
    let body=max(shape,abs(p.y-0.092)-0.09);
    let roof=max(r-0.076,abs(p.y-0.181)-0.0065);
    let edge=length(vec2f(r-0.101,p.y-0.011))-0.0095;
    let band=length(vec2f(r-0.077,p.y-0.172))-0.007;
    let pommel=length(p-vec3f(0,0.203,0))-0.024;
    let fold=fxFold(p.xz,9.0);
    let stone=dot(abs(vec3f(fold.x-0.09,p.y-0.093,fold.y)),vec3f(0.72,0.39,0.76))-0.015;
    var h=vec2f(min(body,roof),1);
    let gold=min(edge,min(band,pommel));
    if gold<h.x {h=vec2f(gold,2);}
    if stone<h.x {h=vec2f(stone,3);}
    return h;
}

fn shell(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let t=fract(time/4.76);
    let stage=floor(time/4.76);
    let golden=vec3f(1.0,0.66,0.21);
    let green=vec3f(0.12,0.92,0.66);
    let ink=vec3f(0.18,0.07,0.29);
    let point=vec3f(0,0.149,0);
    let o=ro-point;
    var color=fxFloor(ro,rd,ink,0.352);
    var depth=8.0;
    let table=fxPlane(o,rd,vec3f(0,1,0),0);
    let radius2=dot(rd.xz,rd.xz);
    let halfB=dot(o.xz,rd.xz);
    let disc=halfB*halfB-radius2*(dot(o.xz,o.xz)-0.42*0.42);
    if disc>0.0 && radius2>0.0001 {
        let wall=(-halfB-sqrt(disc))/radius2;
        let p=o+rd*wall;
        if wall>0.0 && abs(p.y+0.018)<0.018 {
            color=fxBrass(normalize(vec3f(p.x,0,p.z)),rd,golden);
            color*=0.24+0.72*smoothstep(0.007,0.011,abs(p.y+0.018));
            depth=wall;
        }
    }
    if table>0.0 {
        let p=o+rd*table;
        let r=length(p.xz);
        let sector=fxFold(p.xz,21.0);
        if r<0.42 {
            let tick=abs(abs(sector.x-0.376)+1.3*abs(sector.y)-0.023);
            color=vec3f(0.066,0.033,0.115)+ink*0.42*noise3(p*127.0);
            color+=golden*(fxGlow(tick,0.0025)+fxGlow(r-0.414,0.0027));
            color+=vec3f(0.18,0.052,0.29)*fxGlow(r-0.334,0.007);
            depth=table;
        }
    }
    let lift=smoothstep(0.24,0.41,t)*(1.0-smoothstep(0.6,0.77,t));
    let spin=fxTau*(smoothstep(0.0,0.22,t)+smoothstep(0.78,1.0,t));
    let seat=stage-3.0*floor(stage/3.0);
    for(var i=0;i<3;i++){
        let f=f32(i);
        let path=fxPolar(f*fxTau/3.0+1.57+spin);
        let pos=vec3f(path.x,0,path.y)*0.259;
        let tilt=fxRotate(lift*0.15*sin(f*1.9+time*2.6));
        let altitude=(0.222+0.046*cos(f*4.0+2.7*time))*lift;
        let c=o-pos-vec3f(0,altitude,0);
        let u=vec3f(tilt*c.xy,c.z);
        let d=vec3f(tilt*rd.xy,rd.z);
        let bounds=boxRange(u,d,vec3f(-0.121,-0.01,-0.121),vec3f(0.121,0.235,0.121));
        var s=bounds.x;
        for(var j=0;j<75 && s<min(bounds.y,depth);j++){
            let p=u+d*s;
            let h=cup(p);
            if h.x<0.0004 {
                depth=s;
                let e=vec2f(0.00042,-0.00042);
                let n=normalize(e.xyy*cup(p+e.xyy).x+e.yyx*cup(p+e.yyx).x+
                                e.yxy*cup(p+e.yxy).x+e.xxx*cup(p+e.xxx).x);
                let lacquer=select(ink,vec3f(0.34,0.027,0.085),i==0);
                let stripe=abs(abs(p.y-0.094)-0.056);
                color=fxBrass(n,d,lacquer)+golden*0.83*fxGlow(stripe,0.0016);
                if h.y>1.5 {color=fxBrass(n,d,golden);}
                if h.y>2.5 {color=green*0.42+fxBrass(n,d,green);}
                break;
            }
            s+=h.x*0.76;
        }
        let at=pos+vec3f(0,0.059+0.017*lift*sin(time*4.6),0);
        let ray=at-o;
        if dot(ray,rd)>depth {continue;}
        if abs(f-seat)<0.5 && lift>0.01 {
            let r=fxRay(ray,rd);
            color+=(green*fxGlow(r,0.036)+golden*fxStar(ray,rd,0.011))*smoothstep(0.07,0.42,lift);
        }
        for(var j=0;j<13;j++) {
            let k=f32(j);
            let life=fract(time*0.85+k*0.618034);
            let q=fxPolar(k*2.71+life*2.94)*0.09;
            let dust=pos+vec3f(q.x,life*altitude,q.y)-o;
            color+=golden*fxGlow(fxRay(dust,rd),0.0028)*lift*sin(3.14159*life);
        }
    }
    return color;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(shell(ro, normalize(rd+offset), time) + shell(ro, normalize(rd-offset), time));
}
