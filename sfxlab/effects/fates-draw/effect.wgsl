// The roll, flip and separation are staggered for each of three leaves.
// Artwork is mapped into the card's actual local plane, on both sides.
fn arcana(q: vec2f,k: i32, frontFace: bool,t: f32,chosen: f32) -> vec3f {
    let gold=vec3f(1.0,0.69,0.25);
    let cream=vec3f(1.0,0.91,0.61);
    let bases=array<vec3f,3>(vec3f(0.064,0.081,0.318),vec3f(0.52,0.086,0.124),vec3f(0.018,0.254,0.27));
    let signs=array<vec3f,3>(vec3f(0.516,0.811,1.0),vec3f(1.0,0.66,0.14),vec3f(0.27,0.96,0.66));
    let ink=select(vec3f(0.09,0.029,0.19),bases[k],frontFace);
    let hue=signs[k];
    let p=abs(q);
    let border=max(p.x-0.876,p.y-1.541);
    let corner=abs(length(p-vec2f(0.842,1.497))-0.228);
    let edge=max(p.x-0.976,p.y-1.635);
    let window=max(p.x-0.771,p.y-1.42);
    let frameMark=abs(abs(border)-0.035);
    var c=ink*(0.83+0.46*noise3(vec3f(q*89.0,1.0)));
    c=mix(c,gold,0.79*smoothstep(-0.027,-0.008,edge));
    c+=cream*0.64*fxGlow(frameMark,0.009);
    if window>0.245 {return c;}
    c+=gold*fxGlow(corner,0.013)*0.76;
    let lozenge=abs(abs(p.y-1.31)*0.68+p.x-0.069);
    c+=gold*fxGlow(lozenge,0.014);
    let r=length(q);
    let s=fxFold(q,16.0);
    if !frontFace {
        let lattice=abs(fract((p.x+p.y)*2.32)-0.5);
        c+=gold*0.22*fxGlow(lattice,0.041);
        let spokes=abs(0.32*abs(s.x-0.42)+abs(s.y)-0.073);
        c+=gold*fxGlow(spokes,0.012);
        let eye=abs(length(vec2f(q.x,abs(q.y)+0.271))-0.511);
        c+=cream*fxGlow(min(eye,abs(r-0.167)),0.019)*0.63;
        return c;
    }
    // Curved arches and corner stars frame three distinct portents.
    let arch=abs(length(vec2f(p.x,max(0.0,p.y-0.45)))-0.696);
    c+=hue*0.51*fxGlow(arch,0.013);
    let bead=abs(length(vec2f(p.x,p.y-0.842))-0.062);
    c+=gold*fxGlow(bead,0.012);
    if k==0 {
        let crescent=max(r-0.504,0.401-length(q-vec2f(0.211,0.153)));
        c=mix(c,hue,1.0-smoothstep(0.0,0.016,crescent));
        c+=cream*0.36*fxGlow(crescent,0.02);
        let star=fxFold(q-vec2f(0.223,0.119),4.0);
        let diamond=abs(star.y)+star.x*0.26-0.042;
        c+=cream*fxGlow(diamond,0.032);
        let tide=abs(fract(6.2*q.y+0.344*sin(q.x*11.2))-0.5);
        if q.y< -0.59 && q.y> -0.941 && p.x<0.453 {c+=hue*0.58*fxGlow(tide,0.052);}
    }
    if k==1 {
        let flare=fxFold(fxRotate(0.20*t)*q,12.0);
        let ray=abs(flare.y)+0.20*abs(flare.x-0.41)-0.040;
        let halo=abs(r-0.319);
        c+=gold*0.71*fxGlow(ray,0.022);
        c+=cream*fxGlow(halo,0.012);
        c=mix(c,cream*(0.84+0.14*sin(17.0*q.y)),1.0-smoothstep(0.23,0.26,r));
        c+=gold*chosen*fxGlow(r,0.36)*0.42;
    }
    if k==2 {
        let trunk=abs(p.x)-0.026;
        let tier=fract(3.72*(q.y+0.435)-2.78*p.x);
        let bough=max(abs(tier-0.50)-0.052,p.x+0.36*q.y-0.453);
        if q.y> -0.708 && q.y<0.66 {
            let wind=0.57+0.26*sin(t*4.2-13.0*q.y);
            c+=hue*fxGlow(bough,0.038)*wind;
            c+=gold*fxGlow(trunk,0.023);
        }
        let leaf=abs(length(q-vec2f(0,0.153))-0.55);
        c+=gold*0.46*fxGlow(leaf,0.013);
    }
    for(var i=0;i<8;i++){
        let f=f32(i);
        let v=vec2f(hash21(vec2f(f,2.5)),hash21(vec2f(f,4.5)))*2.0-1.0;
        let spark=abs(q-v*vec2f(0.602,0.789));
        c+=cream*(0.47+0.25*cos(f+t*2.0))*fxGlow(min(spark.x,spark.y)+0.21*max(spark.x,spark.y),0.012);
    }
    return c;
}

fn divine(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let phase=fract(0.218*time);
    let spread=smoothstep(0.015,0.281,phase)*(1.0-smoothstep(0.745,0.98,phase));
    let chosen=smoothstep(0.31,0.46,phase)*(1.0-smoothstep(0.65,0.775,phase));
    let focus=vec3f(0,0.311+0.027*sin(2.9*time),0);
    let yaw=fxRotate(-0.33*cos(time*1.3));
    let u=yaw*(ro-focus).xz;
    let v=yaw*rd.xz;
    let o=vec3f(u.x,ro.y-focus.y,u.y);
    let d=vec3f(v.x,rd.y,v.y);
    var last=6.0;
    let gold=vec3f(1.0,0.71,0.29);
    var col=fxFloor(ro,rd,vec3f(0.18,0.066,0.21),0.357);
    for(var j=0;j<3;j++){
        let side=f32(j)-1.0;
        let f=smoothstep(0.12+f32(j)*0.041,0.37+f32(j)*0.027,phase)*(1.0-smoothstep(0.731,0.853,phase));
        let center=vec3f(0.232*side*spread,0.046*spread-0.106*abs(side)*spread+0.065*chosen*(1.0-abs(side)),
                         0.006*side-0.021*abs(side)+(1.0-abs(side))*0.15*spread);
        let offset=o-center;
        let tilt=fxRotate(0.365*side*spread);
        let flip=fxRotate((1.0-f)*3.14159+0.18*side*spread);
        let xy=tilt*offset.xy;
        let du=tilt*d.xy;
        let xz=flip*vec2f(xy.x,offset.z);
        let dv=flip*vec2f(du.x,d.z);
        let eye=vec3f(xz.x,xy.y,xz.y);
        let look=vec3f(dv.x,du.y,dv.y);
        let bounds=vec3f(0.111,0.186,0.0033);
        let span=boxRange(eye,look,-bounds,bounds);
        var depth=span.x;
        for(var i=0;i<21 && depth<min(last,span.y);i++){
            let p=eye+depth*look;
            let corner=abs(p.xy)-vec2f(0.10,0.175);
            let contour=length(max(corner,vec2f(0)))+min(max(corner.x,corner.y),0.0)-0.011;
            let dist=max(abs(p.z)-0.0032,contour);
            if dist<0.00022 {
                last=depth;
                let mat=arcana(p.xy/0.111,j,p.z>0.0,time,chosen);
                col=mix(gold,mat,smoothstep(0.0022,0.0031,abs(p.z)));
                col+=gold*(1.0-smoothstep(0.0,0.002,abs(contour)))*0.42;
                break;
            }
            depth+=dist;
        }
    }
    if chosen>0.0 {
        let point=vec3f(0.0,0.046*spread+0.065*chosen,0.14*spread+0.007);
        if dot(point-o,d)<last+0.001 {
            col+=gold*fxStar(point-o,d,0.008)*chosen*0.71;
            for(var j=0;j<36;j++){
                let k=f32(j);
                let age=fract(k*0.618+time*0.91);
                let dir=fxPolar(k*2.13304+age*0.60);
                let q=point+vec3f(dir,0.16+hash21(dir)*0.74)*age*0.265;
                let trail=fxTrail(o,d,q,q-vec3f(dir,0.13)*0.029);
                if trail.z<last {
                    col+=gold*chosen*sin(age*3.14159)*(0.42*fxGlow(trail.x,0.0017)+fxStar(q-o,d,0.0028));
                }
            }
        }
    }
    // Loose star dust circles behind and in front of the three cards.
    for(var j=0;j<31;j++) {
        let f=f32(j);
        let life=fract(time*0.39+f*0.618);
        let rim=fxPolar(f*2.29+life*1.89);
        let loc=vec3f(rim.x*0.38,0.54*(life-0.45),rim.y*0.28);
        if dot(loc-o,d)<last {
            col+=vec3f(0.84,0.42,1.0)*sin(life*3.14159)*fxStar(loc-o,d,0.0026)*0.58;
        }
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let dx = dpdx(rd);
    let dy = dpdy(rd);
    return (divine(ro,normalize(rd+dx*0.30+dy*0.21),time)
          + divine(ro,normalize(rd-dx*0.25+dy*0.26),time)
          + divine(ro,normalize(rd-dx*0.02-dy*0.37),time))/3.0;
}
