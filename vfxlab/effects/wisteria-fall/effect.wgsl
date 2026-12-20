fn branch(a:f32,t:f32)->vec3f {
    let r=0.214+0.024*sin(3.0*a+t*0.62);
    return vec3f(r*cos(a),0.581+0.046*cos(2.0*a+t*1.71),r*sin(a));
}
fn pendant(a:f32,u:f32,t:f32)->vec3f {
    let lengthScale=0.342+0.085*sin(a*5.0+1.41);
    let wind=0.109*sin(t*2.2+a-u);
    let pos=branch(a,t);
    return pos+u*vec3f(wind,-lengthScale,0.071*cos(2.86*t+a+u));
}
fn flower(ro:vec3f,rd:vec3f,center:vec3f,dir:vec3f,size:f32,phase:f32)->vec4f {
    let local=ro-center;
    let x=normalize(cross(dir,vec3f(0.131,0.89,0.22)));
    let y=cross(dir,x);
    let depth=fxPlane(local,rd,dir,0);
    if depth<0.0 {return vec4f(0,0,0,5);}
    let p=local+rd*depth;
    let q=vec2f(dot(p,x),dot(p,y))/size;
    let r=length(q);
    let a=atan2(q.y,q.x);
    let petals=0.89+0.139*cos(5.0*a+phase);
    if r>petals {return vec4f(0,0,0,5);}
    let centerColor=vec3f(1,0.954,0.724);
    let violet=vec3f(0.474,0.179,0.913);
    let tint=mix(violet,vec3f(0.984,0.654,1),0.35*r+0.32*sin(phase)+0.29);
    let light=0.61+0.41*abs(dot(dir,normalize(vec3f(-0.47,0.81,0.53))));
    let depthShade=0.62+0.38*r;
    let flare=0.22*pow(max(0.0,cos(5.0*a+phase)),8.0);
    var color=tint*(depthShade+flare)*light;
    color+=vec3f(0.386,0.239,0.639)*fxGlow(r-petals,0.06);
    if r<0.174 {color=centerColor;}
    return vec4f(color,depth);
}
fn cascade(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let blue=vec3f(0.311,0.427,1.0);
    let pink=vec3f(0.938,0.43,0.961);
    let pale=vec3f(0.653,0.879,1.0);
    let emerald=vec3f(0.132,0.546,0.284);
    var stop=4.0;
    var color=fxFloor(ro,rd,blue*0.19,0.333);
    for(var i=0;i<48;i++){
        let f=f32(i);
        let a=f*fxTau/48.0;
        let start=branch(a,t);
        let next=branch((f+1.0)*fxTau/48.0,t);
        let edge=fxTrail(ro,rd,start,next);
        if edge.z<stop && edge.x<0.0133 {
            color=vec3f(0.418,0.187,0.061)*(1.0-0.53*edge.x/0.0133);
            stop=edge.z;
        }
        let radial=vec3f(cos(a),0,sin(a));
        let across=vec3f(-radial.z,0,radial.x);
        let dir=normalize(radial+vec3f(0,0.31+0.51*cos(f*2.74),0));
        let n=cross(dir,across);
        let depth=fxPlane(ro-start,rd,n,0.0);
        if depth<0.0 || depth>stop {continue;}
        let q=ro-start+rd*depth;
        let u=dot(q,dir)/0.071;
        let w=dot(q,across);
        if u>0.0 && u<1.0 && abs(w)<0.026*sin(u*3.14159) {
            color=emerald*(0.68+0.24*cos(f*2.37))+vec3f(0.434,0.76,0.18)*fxGlow(w,0.0019);
            stop=depth;
        }
    }
    for(var j=0;j<12;j++){
        let a=f32(j)*fxTau/12.0+0.041;
        let first=branch(a,t);
        let bottom=pendant(a,1.0,t);
        if fxTrail(ro,rd,first,bottom).x>0.153 {continue;}
        var last=first;
        for(var k=1;k<=21;k++){
            let f=f32(k);
            let u=f/21.0;
            let p=pendant(a,u,t);
            let dist=fxTrail(ro,rd,last,p);
            if dist.z<stop && dist.x<0.0035 {
                color=emerald*0.69;
                stop=dist.z;
            }
            last=p;
            let phase=f*2.39996+a*6.7+t*0.27;
            let dir=normalize(vec3f(cos(phase),-0.47-0.31*sin(3.36*t+f),sin(phase)));
            let size=0.051-0.027*u;
            let point=p+dir*size*0.54;
            let sprig=fxTrail(ro,rd,p,point);
            if sprig.x<0.0029 && sprig.z<stop {color=emerald*0.69;stop=sprig.z;}
            if fxRay(point-ro,rd)>size*1.08 {continue;}
            let shot=flower(ro,rd,point,dir,size,phase);
            if shot.w<stop {
                color=shot.rgb*(0.76+0.29*u);
                color+=pink*0.39*fxGlow(u-fract(t*0.56+0.43*sin(a)),0.067);
                stop=shot.w;
            }
        }
    }
    let floorZ=fxPlane(ro,rd,vec3f(0,1,0),0.002);
    if floorZ>0.0 && floorZ<stop {
        let r=length((ro+rd*floorZ).xz);
        color+=blue*0.61*(fxGlow(r-0.171-0.021*sin(2.74*t),0.0036)+fxGlow(r-0.289,0.0052));
    }
    for(var j=0;j<83;j++){
        let f=f32(j);
        let age=fract(t*0.59+f*0.618034);
        let a=f32(j%12)*fxTau/12.0+0.041;
        let start=pendant(a,0.82,t-age/0.59);
        let drift=fxPolar(3.78*age+f*2.39996)*age*0.067;
        let tip=vec3f(start.x+drift.x,start.y*(1.0-age*age),start.z+drift.y);
        let delta=tip-ro;
        if dot(delta,rd)>stop {continue;}
        let power=sin(age*3.14);
        let d=fxTrail(ro,rd,tip,tip+vec3f(0,0.021+0.043*age,0));
        color+=blue*0.41*power*fxGlow(d.x,0.0021)*(1.0-d.y);
        color+=pale*power*fxGlow(fxRay(delta,rd),0.0022);
        if j%9==0 {color+=pink*power*fxStar(delta,rd,0.0045);}
    }
    return color;
}
fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let offset=0.24*(dpdx(rd)+dpdy(rd));
    return 0.5*(cascade(ro,normalize(rd+offset),t)+cascade(ro,normalize(rd-offset),t));
}
