fn sugar(p:vec3f)->vec2f{
    let radius=length(p.xy);
    let mint=length(vec2f(radius-0.179,p.z))-0.041;
    let disc=max(radius-0.181,abs(p.z)-0.031)-0.009;
    let stick=fxRod(p,vec3f(0,-0.387,0),vec3f(0,0,0))-0.016;
    let candy=min(mint,disc);
    return vec2f(min(stick,candy),select(0.0,1.0,stick<candy));
}
fn sugarRay(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let rose=vec3f(0.962,0.084,0.211);
    let mint=vec3f(0.032,0.731,0.501);
    let vanilla=vec3f(0.971,0.846,0.699);
    let gold=vec3f(0.986,0.539,0.151);
    let yaw=fxRotate(0.72*sin(t*1.173));
    let roll=fxRotate(0.34*sin(t*2.03));
    let rel=(ro-fxCenter-vec3f(0,0.064+0.019*sin(3.07*t),0))*1.045;
    let a=vec3f(yaw*rel.xz,rel.y).xzy;
    let b=vec3f(yaw*rd.xz,rd.y).xzy;
    let o=vec3f(roll*a.xy,a.z);
    let d=vec3f(roll*b.xy,b.z);
    var c=fxFloor(ro,rd,rose*0.176,0.334);
    var depth=4.0;
    let range=boxRange(o,d,vec3f(-0.23,-0.411,-0.047),vec3f(0.23,0.23,0.047));
    var s=range.x;
    for(var i=0;i<67;i++){
        if s>range.y{break;}
        let p=o+d*s;
        let h=sugar(p);
        if h.x<0.00029{
            depth=s;
            let e=vec2f(0.00023,0);
            let n=normalize(vec3f(sugar(p+e.xyy).x,sugar(p+e.yxy).x,sugar(p+e.yyx).x)-h.x);
            let radius=length(p.xy);
            let phase=5.0*atan2(p.y,p.x)+radius*51.0-t*3.72;
            let swirl=smoothstep(-0.079,0.082,sin(phase));
            let palette=select(rose,mint,radius>0.178);
            let glaze=0.63+0.147*abs(dot(n,d))+0.043*cos(phase*2.0);
            c=mix(palette,vanilla,swirl)*glaze+0.31*fxBrass(n,d,vanilla);
            c+=gold*fxGlow(radius-0.176,0.0021)*0.517;
            if h.y>0.5{c=vanilla*0.57+fxBrass(n,d,gold)*0.45+rose*fxGlow(abs(p.y+0.351)-0.009,0.0029);}
            break;
        }
        s+=h.x;
    }
    for(var i=0;i<9;i++){
        let k=f32(i);
        let angle=k*fxTau/9.0+t*0.783;
        let pos=vec3f(fxPolar(angle)*0.326,0.116*sin(2.0*angle+t))-vec3f(0,0.059,0);
        let spin=fxRotate(-angle+t*0.51+0.32*k);
        let p=vec3f(spin*(o-pos).xy,o.z-pos.z);
        let w=vec3f(spin*d.xy,d.z);
        let tint=select(mint,rose,(i%2)==0);
        let size=vec3f(0.073,0.036,0.036);
        let box=boxRange(p,w,-size,size);
        var z=box.x;
        for(var j=0;j<29;j++){
            if z>min(box.y,depth){break;}
            let q=p+w*z;
            let shape=length(q)-0.032;
            let twist=fxRotate(42.0*q.x+t*3.76)*q.yz;
            let foil=max(abs(abs(q.x)-0.047)-0.024,abs(twist.x)-abs(q.x)*0.39);
            let edge=max(foil,abs(twist.y)-0.005);
            let dist=min(edge,shape);
            if dist<0.00032{
                c=mix(tint,gold,0.37+0.39*sin(q.x*251.0));
                if shape<edge{
                    c=tint*0.76+fxBrass(normalize(q),w,vanilla)*0.427;
                }
                depth=z;
                break;
            }
            z+=0.63*dist;
        }
    }
    for(var i=0;i<68;i++){
        let k=f32(i);
        let f=fract(t*0.316+k*0.711);
        let q=vec3f(fxPolar(0.62*t+3.713*k)*0.284,0.702*f-0.421).xzy-o;
        if dot(q,d)<depth{c+=gold*fxStar(q,d,0.0029)*sin(3.14159*f);}
    }
    return c;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(sugarRay(ro, normalize(rd+offset), time) + sugarRay(ro, normalize(rd-offset), time));
}
