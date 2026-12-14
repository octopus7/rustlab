// Convex gem clipping keeps the pavilion, crown and table normals exact.
// The second traversal starts inside the crystal after refraction.
struct Facets {
    near:f32,
    far:f32,
    enter:vec3f,
    exitN:vec3f,
}

fn polish(result:ptr<function,Facets>,o:vec3f,d:vec3f,n:vec3f,h:f32){
    let slope=dot(n,d);
    let dist=h-dot(n,o);
    if abs(slope)<1e-6 {
        if dist<0.0 {(*result).near=1000.0;}
        return;
    }
    let t=dist/slope;
    if slope<0 && t>(*result).near {(*result).near=t;(*result).enter=n;}
    if slope>0 && t<(*result).far {(*result).far=t;(*result).exitN=n;}
}

fn brilliant(o:vec3f,d:vec3f)->Facets {
    var hit=Facets(-100.0,100.0,vec3f(0),vec3f(0));
    polish(&hit,o,d,vec3f(0,1,0),0.532);
    for(var i=0;i<8;i++){
        let a=f32(i)*0.78539816;
        let q=fxPolar(a);
        let v=fxPolar(a+0.3926991);
        polish(&hit,o,d,normalize(vec3f(q.x,-0.91,q.y)),0.647);
        polish(&hit,o,d,normalize(vec3f(v.x,0.681,v.y)),0.761);
        polish(&hit,o,d,normalize(vec3f(q.x,0.94,q.y)),0.709);
        polish(&hit,o,d,vec3f(q.x,0,q.y),0.888);
    }
    return hit;
}

fn studioLights(v:vec3f)->vec3f {
    let x=exp(-67.0*(v.x-0.39)*(v.x-0.39));
    let y=exp(-96.0*(v.y+0.21)*(v.y+0.21));
    let z=pow(max(0.0,dot(v,normalize(vec3f(-0.43,0.69,0.56)))),13.0);
    let b=0.09+0.32*smoothstep(0.07,0.68,v.y);
    return vec3f(0.68,0.84,1.0)*(b+1.47*x)+vec3f(1.0,0.74,0.62)*(1.28*y+2.4*z);
}

fn jewel(ro:vec3f,rd:vec3f,center:vec3f,r:f32,rot:mat2x2f,tip:mat2x2f,hue:vec3f)->vec4f {
    if r<0.002 || fxRay(center-ro,rd)>1.08*r {return vec4f(0,0,0,1e9);}
    let eye=(ro-center)/r;
    let u=rot*eye.xz;
    let v=rot*rd.xz;
    let o=vec3f(u.x,tip*vec2f(eye.y,u.y));
    let d=vec3f(v.x,tip*vec2f(rd.y,v.y));
    let cut=brilliant(o,d);
    if cut.near>=cut.far {return vec4f(0,0,0,1e9);}
    let n=cut.enter;
    let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),4.0);
    let fresnel=0.26+0.57*rim;
    var col=studioLights(reflect(d,n))*fresnel;
    var origin=o+d*cut.near;
    var ray=refract(d,n,0.594);
    var transmittance=(1.0-fresnel)*vec3f(1);
    for(var i=0;i<4;i++){
        let next=brilliant(origin,ray);
        if next.far<0.00001 {break;}
        let boundary=next.exitN;
        let p=origin+ray*next.far;
        let outgoing=refract(ray,-boundary,1.684);
        transmittance*=exp(-(vec3f(1.15)-hue)*next.far*1.28);
        let bend=normalize(reflect(ray,boundary));
        col+=transmittance*hue*(0.079+0.334*abs(bend.y));
        let edge=fxFold(p.xz,8.0);
        let fire=fxGlow(edge.y,0.012)+fxGlow(p.y-0.532,0.003)*min(1.0,length(p.xz)*1.33);
        col+=transmittance*vec3f(0.46,0.66,1.0)*fire*0.387;
        if dot(outgoing,outgoing)>0.0001 {
            col+=transmittance*(0.73*studioLights(outgoing)+hue*0.31);
            break;
        }
        origin=p+0.0001*bend;
        ray=bend;
    }
    col+=hue*(0.094+0.12*rim);
    return vec4f(col,cut.near*r);
}

fn synthesis(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let phase=fract(time*0.211);
    let blend=smoothstep(0.12,0.341,phase)*(1.0-smoothstep(0.788,0.989,phase));
    let reveal=smoothstep(0.219,0.398,phase)*(1.0-smoothstep(0.706,0.882,phase));
    let flash=exp(-25.0*abs(phase-0.326));
    let violet=vec3f(0.62,0.23,1.0);
    let cyan=vec3f(0.051,0.84,1.0);
    let mist=mix(cyan,violet,reveal);
    let center=vec3f(0,0.327+0.027*sin(2.41*time),0);
    var col=fxFloor(ro,rd,mist*(0.26+flash*0.39),0.319);
    var last=8.0;
    let floorT=fxPlane(ro,rd,vec3f(0,1,0),0.016);
    if floorT>0.0 {
        let p=(ro+rd*floorT).xz;
        let q=fxFold(fxRotate(-0.58*time)*p,8.0);
        let r=length(p);
        let mark=0.57*abs(q.x-0.231)+abs(q.y)-0.037;
        let arc=abs(r-0.231)-0.076;
        col+=mist*(fxGlow(mark,0.0021)+fxGlow(arc,0.0032))*0.51;
        col+=cyan*fxGlow(r-0.307*(1.0-blend),0.004)*0.84;
        last=floorT;
    }
    let main=jewel(ro,rd,center,0.251*reveal,fxRotate(1.19*time),fxRotate(0.29+0.24*sin(time*2.3)),violet);
    if main.w<last {col=main.rgb;last=main.w;}
    for(var i=0;i<3;i++){
        let k=f32(i);
        let hue=select(select(vec3f(0.99,0.096,0.217),vec3f(0.061,0.91,0.43),i==1),vec3f(0.089,0.41,1.0),i==2);
        let angle=2.094395*k+1.97*time+1.5*blend;
        let v=fxPolar(angle)*(1.0-blend);
        let c=center+vec3f(0.265*v.x,0.169*v.y,0.173*v.y);
        let r=0.101*pow(1.0-blend,0.68);
        let gem=jewel(ro,rd,c,r,fxRotate(k+time*1.38),fxRotate(0.31*sin(k*2.8+time*2.26)),hue);
        if gem.w<last {col=gem.rgb;last=gem.w;}
        let attenuation=1.0-smoothstep(last+r,last+r+0.183,dot(c-ro,rd));
        col+=hue*fxGlow(fxRay(c-ro,rd),max(0.003,r*0.72))*(1.0-blend)*0.29*attenuation;
        var previous=c;
        var trail=0.0;
        for(var j=1;j<14;j++){
            let age=f32(j)/13.0;
            let u=fxPolar(angle-age*1.6)*(1.0-blend);
            let pos=center+vec3f(0.265*u.x,0.169*u.y,0.173*u.y);
            let link=fxTrail(ro,rd,previous,pos);
            if link.z<last {trail=max(trail,fxGlow(link.x,0.0038)*(1.0-age));}
            previous=pos;
        }
        col+=hue*(1.0-blend)*trail;
    }
    col+=mist*flash*fxStar(center-ro,rd,0.084);
    for(var j=0;j<81;j++){
        let k=f32(j);
        let seed=hash21(vec2f(3.33,k));
        let age=fract(seed+time*0.584);
        let dir=fxPolar(k*2.39996+age*2.71);
        let xz=dir*(0.238+0.111*seed);
        let delta=vec3f(xz.x,0.099+0.532*age,xz.y)-ro;
        if dot(delta,rd)<last {
            col+=mix(cyan,violet,seed)*reveal*fxStar(delta,rd,0.0017+seed*0.0041)*sin(3.14159*age);
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(synthesis(ro,normalize(rd+footprint),time) + synthesis(ro,normalize(rd-footprint),time));
}
