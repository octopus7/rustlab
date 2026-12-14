struct Gem{
    t:f32,
    path:f32,
    n:vec3f,
    inner:vec3f,
    p:vec3f,
    id:f32,
}

// Clip two interrupted pyramids. Keep the exit normal too, so that
// reflected light and colour absorption describe the same prism.
fn facet(ro:vec3f,rd:vec3f,axis:vec3f,center:vec3f,radius:f32,height:f32,id:f32,h:Gem)->Gem{
    let side=normalize(cross(axis,vec3f(0,0,1)));
    let basis=mat3x3f(side,axis,cross(side,axis));
    let a=(ro-center)*basis;
    let d=rd*basis;
    let offset=center-ro;
    if(length(offset-dot(offset,rd)*rd)>height+radius){return h;}
    var front=0.0;
    var back=9.0;
    var nFront=vec3f(0);
    var nBack=vec3f(0);
    for(var j=0;j<12;j++){
        let signY=select(-1.0,1.0,j>=6);
        let angle=1.04719755*f32(j)+0.74*id+0.157*signY;
        let n=vec3f(cos(angle),signY*radius/height,sin(angle));
        let speed=dot(d,n);
        let t=(radius-dot(a,n))/select(speed,0.00001,abs(speed)<0.00001);
        if(speed<0.0&&t>front){front=t;nFront=n;}
        if(speed>=0.0&&t<back){back=t;nBack=n;}
        if(front>=back||front>h.t){return h;}
    }
    return Gem(front,back-front,basis*normalize(nFront),basis*normalize(nBack),
        (a+front*d)/vec3f(radius,height,radius),id);
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let tide=0.5+0.5*cos(time*1.67-3.7);
    let floorT=select(10.0,-ro.y/min(-0.0001,rd.y),rd.y<0.0);
    let ground=ro+floorT*rd;
    let r=length(ground.xz);
    let glow=vec3f(1.01,0.246,0.704);
    let aquamarine=vec3f(0.17,0.556,1.01);
    let geode=fbm3(ground*24.0);
    var col=studio(rd)+mix(glow,aquamarine,geode)*(0.32+geode*0.62)*exp(-18.0*r*r);
    let stone=exp(-34.0*abs(r-0.31+geode*0.073));
    col+=glow*0.12*stone*smoothstep(0.0,0.87,geode);
    var h=Gem(floorT,0.0,vec3f(0),vec3f(0),vec3f(0),-1);
    for(var i=0;i<25;i++){
        let id=f32(i);
        let outer=i>=9;
        let phase=select(0.785398*id,0.392699*id+0.16,outer)+0.15*sin(1.32*time);
        let size=0.5+0.5*sin(5.0*id+0.731*time);
        let opening=select(0.3+0.34*tide,0.74+0.39*tide,outer)+0.1*size;
        let direction=vec2f(cos(phase),sin(phase));
        let axis=vec3f(direction.x*sin(opening),cos(opening),direction.y*sin(opening));
        let root=vec3f(direction.x,0,direction.y)*select(0.025,0.109,outer);
        let lengthY=select(0.202+0.037*size,0.118+0.044*size,outer);
        let base=root+vec3f(0,0.019,0);
        if(i>0){h=facet(ro,rd,axis,base+axis*lengthY,0.063-0.009*size,lengthY,id,h);}
    }
    let core=vec3f(0,0.50+0.039*sin(time*2.8),0);
    let tilt=normalize(vec3f(0.12*sin(time),1,0.11*cos(time)));
    h=facet(ro,rd,tilt,core,0.095,0.188,time*0.42+31.0,h);
    if(h.id>=0.0){
        let center=h.id>29.0;
        let tint=mix(glow,aquamarine,select(0.44+0.47*cos(3.3*h.id),0.064,center));
        let refl=reflect(rd,h.n);
        let internal=reflect(rd,h.inner);
        let edge=pow(clamp(1.0+dot(rd,h.n),0,1),2.4);
        let lamp=normalize(vec3f(-0.72,0.57,0.52));
        let highlight=pow(max(0.0,dot(refl,lamp)),9.0)+0.53*exp(-52.0*(refl.x+0.49)*(refl.x+0.49));
        let reflected=0.81*max(0.0,dot(internal,lamp));
        let bloom=exp(-3.1*abs(h.p.y-sin(time*2.2)*0.7));
        let transmission=exp(-h.path*12.0);
        let inclusion=fbm3((ro+rd*h.t)*49.0);
        let depth=0.13+0.39*transmission+0.47*inclusion+0.4*bloom;
        let base=tint*(depth+0.34*reflected+0.29*h.p.y);
        let white=vec3f(1.17,0.96,1.11);
        col=base+white*(0.74*highlight+0.24*reflected+0.48*edge);
        col+=tint*exp(-68.0*abs(h.p.y))*0.54;
        if(center){col+=vec3f(1,0.36,0.12)*(0.18+0.29*tide)*exp(-dot(h.p,h.p));}
    }
    let delta=core-ro;
    let offset=delta-rd*dot(delta,rd);
    col+=glow*0.19*tide*exp(-43.0*dot(offset,offset));
    // Pinpoints form crosses at glancing angles to the cut faces.
    for(var i=0;i<51;i++){
        let id=f32(i);
        let a=id*2.39996+0.61*time;
        let u=fract(time*0.22+hash21(vec2f(id,4.44)));
        let radial=vec2f(cos(a),sin(a))*(0.17+0.22*hash21(vec2f(id,4.92)))*(1.0-0.48*u);
        let p=vec3f(radial.x,0.04+u*0.65,radial.y)-ro;
        let z=dot(p,rd);
        let d=p-rd*z;
        if(z>h.t||dot(d,d)>0.004){continue;}
        let v=normalize(cross(rd,vec3f(0,1,0)));
        let q=abs(vec2f(dot(d,v),dot(d,cross(v,rd))));
        let flare=exp(-length(q)*204.0)+0.82*exp(-min(q.x,q.y)*890.0-max(q.x,q.y)*61.0);
        let intensity=sin(3.14159*u)*pow(0.5+0.5*cos(time*5.4+id),2.1);
        col+=vec3f(1.58,1.32,1.51)*intensity*flare;
    }
    return col;
}
