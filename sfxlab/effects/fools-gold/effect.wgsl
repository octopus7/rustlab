// A mineral habit of nested, striated cubes. Analytic box intersections
// provide exact facet normals. A second ray reflects adjacent facets.
struct Facet {
    distance:f32,
    normal:vec3f,
    point:vec3f,
    scale:f32,
    id:f32,
}

fn habit(o:vec3f,d:vec3f,t:f32)->Facet {
    var nearest=Facet(8.0,vec3f(0,1,0),vec3f(0),1.0,-1.0);
    for(var i=0;i<39;i++){
        let k=f32(i);
        let j=k/39.0;
        let seed=hash21(vec2f(k,5.17));
        let growth=0.5+0.5*cos(2.42*t-2.3*j+3.1*seed);
        let radius=0.032+0.244*sqrt(j);
        let base=fxPolar(2.39996*k)*radius;
        let rise=(1.0-j)*(0.049+0.19*seed+0.199*growth);
        let pos=vec3f(base.x,0.079+rise,base.y);
        let size=(0.082-0.038*j)*(0.42+0.81*growth);
        let yaw=fxRotate(0.16+seed*2.62);
        let pitch=fxRotate(0.46+0.64*sin(k*7.11));
        let delta=o-pos;
        let xz=yaw*delta.xz;
        let dir=yaw*d.xz;
        let eye=vec3f(pitch*vec2f(xz.x,delta.y),xz.y);
        let rd=vec3f(pitch*vec2f(dir.x,d.y),dir.y);
        let interval=boxRange(eye,rd,vec3f(-size),vec3f(size));
        if interval.x>=interval.y || interval.x>=nearest.distance || interval.x<0.0001 {continue;}
        let q=eye+rd*interval.x;
        let a=abs(q);
        let n=select(select(vec3f(0,0,sign(q.z)),vec3f(0,sign(q.y),0),a.y>a.z),vec3f(sign(q.x),0,0),a.x>max(a.y,a.z));
        let xy=transpose(pitch)*n.xy;
        let xform=transpose(yaw)*vec2f(xy.x,n.z);
        nearest=Facet(interval.x,vec3f(xform.x,xy.y,xform.y),q/size,size,k);
    }
    return nearest;
}

fn mirrorHall(d:vec3f)->vec3f {
    let light=max(0.0,dot(d,normalize(vec3f(-0.83,0.72,0.29))));
    let strip=exp(-26.0*(d.z-0.57)*(d.z-0.57));
    let sky=0.11+0.47*smoothstep(-0.33,0.74,d.y);
    let rim=0.28*exp(-19.0*abs(d.y+0.27));
    return vec3f(sky+rim+0.64*strip+0.8*pow(light,17.0));
}

fn oreSample(o:vec3f,d:vec3f,t:f32)->vec3f {
    let yaw=fxRotate(t*0.44);
    let turn=yaw*o.xz;
    let v=yaw*d.xz;
    let ro=vec3f(turn.x,o.y,turn.y);
    let rd=vec3f(v.x,d.y,v.y);
    let gold=vec3f(1.0,0.82,0.34);
    let bronze=vec3f(0.83,0.49,0.11);
    let sky=fxFloor(o,d,bronze*0.15,0.38);
    var color=sky;
    let face=habit(ro,rd,t);
    var ground=fxPlane(ro,rd,vec3f(0,1,0),0.006);
    if ground>0.0 {
        let p=ro+rd*ground;
        let stone=fbm3(p*32.0);
        let mask=1.0-smoothstep(0.29,0.38,length(p.xz)+stone*0.056);
        color=mix(color,vec3f(0.074,0.088,0.112)*stone+bronze*fxGlow(stone-0.63,0.007)*0.29,mask);
    }
    let core=boxRange(ro,rd,vec3f(-0.332,0.0,-0.332),vec3f(0.332,0.34,0.332));
    var x=core.x;
    let seamGold=vec3f(1.0,0.64,0.048);
    let turquoise=vec3f(0.041,0.67,0.70);
    for(var i=0;i<70 && x<min(core.y,face.distance);i++){
        let p=ro+rd*x;
        let r=length(p.xz);
        let height=0.312-0.71*r-0.084*noise3(p*24.0);
        let bound=max(r-0.317+0.066*noise3(p*33.0),p.y-height);
        if bound<0.001 {
            ground=x;
            let grit=fbm3(p*24.0);
            let wave=1.0-smoothstep(0.003,0.054,abs(grit-0.50-0.11*cos(t*2.42-11.5*r)));
            let fracture=fxGlow(grit-0.49,0.023);
            color=vec3f(0.078,0.117,0.15)*(1.1+grit)+turquoise*(wave*0.39+fracture*0.16);
            color*=smoothstep(-0.02,0.08,p.y)*(0.8+0.43*noise3(p*136.0));
            color+=seamGold*0.54*fxGlow(grit-0.63,0.011);
            break;
        }
        x+=0.28*bound;
    }
    var z=select(6.0,ground,ground>0.0);
    if face.id>=0 && (ground<=0 || face.distance<ground) {
        z=face.distance;
        let pos=ro+rd*face.distance;
        let n=face.normal;
        let mirror=reflect(rd,n);
        let bounce=habit(pos+0.00025*n,mirror,t);
        let closest=abs(face.point);
        let uv=select(select(face.point.xy,face.point.zx,closest.y>closest.z),face.point.yz,closest.x>max(closest.y,closest.z));
        let edge=1.0-max(abs(uv.x),abs(uv.y));
        let crossbar=1.0-min(abs(uv.x),abs(uv.y));
        let grain=noise3(vec3f(uv.x*47.0,3.2*uv.y,face.id));
        let alloy=mix(gold,bronze,0.46*hash21(vec2f(face.id,11.38)));
        let variation=0.83+0.27*grain;
        var reflection=mirrorHall(mirror);
        if bounce.id>=0 {
            reflection=mix(vec3f(0.071,0.048,0.022),alloy*mirrorHall(reflect(mirror,bounce.normal)),0.46);
        }
        let bevel=1.0-smoothstep(0.003,0.034,edge);
        let scratch=0.76+0.24*pow(0.5+0.5*sin(97.0*uv.x+2.4*grain),2.0);
        color=alloy*variation*reflection*scratch;
        color+=alloy*(0.38*bevel+0.054);
        color+=vec3f(1.0,0.94,0.65)*fxGlow(crossbar,0.055)*0.74;
        color+=turquoise*exp(-9.6*pos.y);
    }
    // Gold dust leaves the ore as it recrystallises. Bright motes emit
    // narrow diffraction spikes as the smaller specks leave fine trails.
    for(var i=0;i<84;i++){
        let k=f32(i);
        let age=fract(t*0.47+0.618*k);
        let u=hash21(vec2f(k,1.7));
        let phi=6.283 * hash21(vec2f(k,8.9))+age*1.94;
        let horizontal=fxPolar(phi)*(0.17+u*0.17+age*0.067);
        let head=vec3f(horizontal.x,0.06+age*(0.39+0.28*u),horizontal.y);
        let v=head-ro;
        if dot(v,rd)>z {continue;}
        let trail=fxTrail(ro,rd,head,head-0.018*vec3f(-horizontal.y*1.94,0.39+0.28*u,horizontal.x*1.94));
        let star=fxStar(v,rd,0.00149+0.0031*pow(u,4.0))
            +0.34*(1.0-u)*(1.0-trail.y)*fxGlow(trail.x,0.0018);
        let energy=0.36+0.64*pow(0.5+0.5*cos(t*8.2+k*2.21),2.0);
        color+=mix(seamGold,vec3f(1.0,0.95,0.69),u)*sin(3.14159*age)*star*energy;
    }
    return color;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let delta=0.23*(dpdx(rd)+dpdy(rd));
    return 0.5*(oreSample(ro,normalize(rd+delta),time)+oreSample(ro,normalize(rd-delta),time));
}
