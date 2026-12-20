fn pip(q:vec2f,side:i32)->f32 {
    let p=abs(q);
    var d=1.0;
    if (side%2)==1 {d=length(q);}
    if side>1 {
        d=min(d,min(length(q-vec2f(0.022)),length(q+vec2f(0.022))));
    }
    if side>3 {d=min(d,length(p-0.022));}
    if side==6 {d=min(d,length(vec2f(p.x-0.022,p.y)));}
    return d;
}
fn dominoRay(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let ivory=vec3f(1.0,0.866,0.638);
    let jade=vec3f(0.12,1.0,0.613);
    let gold=vec3f(1.0,0.477,0.094);
    let dusk=vec3f(0.056,0.039,0.082);
    let yaw=fxRotate(t*0.17);
    let incline=fxRotate(-0.297-0.071*sin(t*1.7));
    let rel=ro-fxCenter+vec3f(0,0.069+0.022*sin(t*2.0),0);
    let p=vec3f(yaw*rel.xz,rel.y).xzy;
    let v=vec3f(yaw*rd.xz,rd.y).xzy;
    let o=vec3f(p.x,incline*p.yz);
    let d=vec3f(v.x,incline*v.yz);
    var c=fxFloor(ro,rd,jade*0.11+gold*0.053,0.43);
    var depth=4.0;
    let lead=t*6.47;
    let phase=lead*fxTau/18.0;
    let base=fxPlane(o,d,vec3f(0,1,0),0.0);
    if base>0.0{
        let q=o+d*base;
        let r=length(q.xz);
        if r<0.399{
            depth=base;
            let a=atan2(q.z,q.x);
            let lines=min(abs(r-0.382),abs(r-0.214));
            let motif=abs(r-0.158-0.037*cos(a*9.0-2.0*t));
            c=vec3f(0.016,0.16,0.125)*(0.61+0.5*noise3(q*231.0));
            c+=gold*fxGlow(lines,0.0029);
            c+=jade*0.7*fxGlow(motif,0.0018);
            c+=gold*0.84*fxGlow(abs(r-0.083)-0.008,0.0017);
            c+=jade*fxGlow(length(q.xz-0.301*fxPolar(phase)),0.074)*0.62;
            let gem=fxFold(q.xz,9.0);
            let inlay=abs(abs(gem.x-0.127)+abs(gem.y)*0.86-0.031);
            c+=gold*fxGlow(inlay,0.0015)*0.6;
            let sheen=pow(max(0.0,cos(2.0*a-t)),12.0);
            c+=ivory*sheen*0.092;
            let f=fxFold(q.xz,18.0);
            let shadow=length(vec2f(max(0.0,abs(f.x-0.297)-0.039),f.y));
            c*=1.0-0.58*exp(-68.0*shadow);
        }
    }
    let reverse=fxPlane(o,d,vec3f(0,1,0),-0.046);
    if reverse>0.0 && reverse<depth{
        let q=o+d*reverse;
        let r=length(q.xz);
        if r<0.399{
            depth=reverse;
            c=fxBrass(vec3f(0,-1,0),d,gold)*0.42+jade*fxGlow(abs(r-0.192)-0.143,0.0025);
        }
    }
    let h=dot(o.xz,d.xz);
    let k=dot(d.xz,d.xz);
    let disc=h*h-k*(dot(o.xz,o.xz)-0.399*0.399);
    if disc>=0.0 && k>0.0001{
        let s=(-h-sqrt(disc))/k;
        let q=o+s*d;
        if s<depth && q.y<=0.0 && q.y> -0.046 {
            c=fxBrass(normalize(vec3f(q.x,0,q.z)),d,gold);
            c*=0.47+0.47*smoothstep(0.01,0.012,abs(q.y+0.023));
            depth=s;
        }
    }
    for(var i=0;i<18;i++){
        let a=f32(i)*fxTau/18.0;
        let f=fract((lead-f32(i)+0.51)/18.0)*18.0;
        let bounce=0.032*exp(-3.0*abs(f-1.5))*sin(9.0*f);
        let angle=1.237*smoothstep(0.0,2.31,f)*(1.0-smoothstep(8.0,11.6,f))+bounce;
        let spin=fxRotate(-a);
        let tilt=fxRotate(-angle);
        let u=vec3f(spin*o.xz-vec2f(0.297,0.0),o.y-0.014).xzy;
        let w=vec3f(spin*d.xz,d.y).xzy;
        let q=vec3f(u.x,tilt*u.yz)-vec3f(0,0.087,0);
        let ray=vec3f(w.x,tilt*w.yz);
        let size=vec3f(0.049,0.097,0.014);
        let hit=boxRange(q,ray,-size,size);
        if hit.x>=hit.y||hit.x>=depth{continue;}
        let pos=q+hit.x*ray;
        let edge=size-abs(pos);
        let light=exp(-abs(f-1.08)*1.7);
        let dark=(i%2)==0;
        let paint=select(ivory,dusk,dark);
        let ink=select(dusk,jade,dark);
        if edge.z<0.0001{
            let uv=pos.xy;
            let side=select((5*i+1)%6+1,(i+2)%6+1,uv.y>0.0);
            let groove=min(abs(uv.y),abs(min(edge.x,edge.y)-0.006));
            let dotD=pip(uv-vec2f(0,sign(uv.y)*0.047),side);
            c=paint*(0.62+0.24*abs(ray.z));
            c=mix(c,ink,1.0-smoothstep(0.0062,0.0085,dotD));
            c=mix(c,gold,1.0-smoothstep(0.0004,0.002,groove));
            c+=gold*light*0.54;
        }else{
            c=paint*0.58+gold*fxGlow(edge.z,0.0023);
            c+=jade*light*0.21;
        }
        depth=hit.x;
    }
    for(var i=0;i<63;i++){
        let j=f32(i);
        let f=fract(j*0.613+2.1*t);
        let a=phase-f*1.54+hash21(vec2f(j,3))*0.4;
        let q=vec3f(fxPolar(a)*(0.29+0.103*(hash21(vec2f(j,11))-0.5)),0.105+f*0.232+0.041*sin(j*8.2)).xzy-o;
        if dot(q,d)<depth{
            c+=mix(gold,jade,hash21(vec2f(j,7)))*fxStar(q,d,0.0027+0.0019*(1.0-f))*sin(3.141593*f);
        }
    }
    return c;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(dominoRay(ro, normalize(rd+offset), time) + dominoRay(ro, normalize(rd-offset), time));
}
