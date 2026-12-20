fn wreath(s:f32,u:f32)->vec3f {
    let a=-0.16+2.941*u;
    return vec3f(s*0.271*sin(a),0.326-0.283*cos(a),0.035*s*cos(1.83*a)*smoothstep(0.0,0.411,u));
}
fn blessing(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let gold=vec3f(1.0,0.669,0.181);
    let bright=vec3f(1.0,0.943,0.49);
    let emerald=vec3f(0.232,0.814,0.288);
    let tilt=fxRotate(0.58*sin(t*1.47));
    let o=vec3f(tilt*ro.xz,ro.y).xzy;
    let ray=vec3f(tilt*rd.xz,rd.y).xzy;
    var col=fxFloor(ro,rd,gold*0.131,0.341);
    var stop=4.0;
    var aura=vec3f(0);
    for(var i=0;i<2;i++){
        let s=f32(i)*2.0-1.0;
        let wave=0.5+0.5*sin(t*2.31+0.48*s);
        let extent=0.748+0.252*wave;
        var prev=wreath(s,0.0);
        for(var j=1;j<=28;j++){
            let f=f32(j);
            let u=f/28.0;
            let p=wreath(s,u*extent);
            let tangent=normalize(p-prev);
            let side=normalize(cross(tangent,vec3f(0,0,1)));
            let front=cross(side,tangent);
            let d=fxTrail(o,ray,prev,p);
            if d.z<stop && d.x<0.0091-0.005*u {
                col=gold*(0.58+0.49*exp(-d.x*277.0));
                stop=d.z;
            }
            prev=p;
            if u<0.156 || fxRay(p-o,ray)>0.145 {continue;}
            let signX=select(-1.0,1.0,j%2==0);
            let bend=0.49+0.22*sin(t*3.13+u*11.41);
            let axis=normalize(tangent*cos(bend)+side*signX*sin(bend)+0.193*front*cos(f*2.37));
            let center=p+axis*0.027;
            let grainSize=0.59+0.371*wave+0.19*sin(u*3.14159);
            let lengthScale=0.043*grainSize;
            let width=0.0168*grainSize;
            let delta=o-center;
            let q=delta+(width/lengthScale-1.0)*axis*dot(delta,axis);
            let v=ray+(width/lengthScale-1.0)*axis*dot(ray,axis);
            let span=fxBall(q,normalize(v),width);
            let depth=span.x/length(v);
            if span.x<span.y && depth<stop {
                let local=delta+ray*depth;
                let nz=dot(local,axis);
                let n=normalize(local-axis*nz*(1.0-width*width/(lengthScale*lengthScale)));
                let tone=mix(vec3f(0.821,0.337,0.066),bright,0.48+0.47*nz/lengthScale);
                let sun=0.33+0.73*max(0.0,dot(n,normalize(vec3f(-0.51,0.88,0.63))));
                col=tone*sun+0.48*fxBrass(n,ray,gold);
                col+=bright*0.36*fxGlow(u-fract(0.53*t),0.052);
                stop=depth;
            }
            let whisker=fxTrail(o,ray,center+axis*lengthScale,center+axis*lengthScale*1.71);
            if whisker.z<stop && whisker.x<0.0016*(1.0-0.56*whisker.y) {
                col=bright*0.92;
                stop=whisker.z;
            }
        }
        aura+=gold*0.64*fxStar(prev-o,ray,0.0052);
    }
    let sprout=vec3f(0.038*sin(2.74*t),0.287+0.049*cos(2.31*t),0);
    let tie=o-vec3f(0,0.044,0);
    let knot=fxBall(tie,ray,0.029);
    if knot.x<knot.y && knot.x<stop {
        let n=normalize(tie+ray*knot.x);
        col=fxBrass(n,ray,gold)+gold*0.31;
        stop=knot.x;
    }
    let stalk=fxTrail(o,ray,vec3f(0,0.043,0),sprout);
    if stalk.z<stop && stalk.x<0.009 {
        col=emerald*(0.63+0.42*exp(-256.0*stalk.x));
        stop=stalk.z;
    }
    for(var i=0;i<4;i++){
        let f=f32(i);
        let anchor=mix(vec3f(0,0.043,0),sprout,1.0-f*0.164);
        let angle=f*2.84+t*0.93;
        let across=vec3f(-sin(angle),0,cos(angle));
        let axis=normalize(vec3f(cos(angle),0.636+0.221*sin(4.2*t+f),sin(angle)));
        let n=cross(across,axis);
        let depth=fxPlane(o-anchor,ray,n,0);
        if depth<0.0 || depth>stop {continue;}
        let q=o+depth*ray-anchor;
        let u=dot(q,axis)/(0.176-0.012*f);
        let v=dot(q,across);
        if u>0.0 && u<1.0 && abs(v)<0.052*sin(3.14159*u){
            col=emerald*(0.58+0.47*abs(dot(n,normalize(vec3f(-0.41,0.84,0.63)))));
            col+=bright*(0.44*fxGlow(v,0.0017)+0.17*pow(abs(cos(18.6*u-61.7*abs(v))),8.0));
            stop=depth;
        }
    }
    for(var j=0;j<77;j++){
        let f=f32(j);
        let age=fract(0.42*t+0.618034*f);
        let start=wreath(select(-1.0,1.0,j%2==0),0.511+0.373*hash21(vec2f(f,6.12)));
        let p=mix(start,sprout,age)+0.121*sin(3.14159*age)*vec3f(sin(f),0.71,cos(f));
        if dot(p-o,ray)<stop {col+=gold*fxGlow(fxRay(p-o,ray),0.0027)*sin(age*3.14);}
    }
    return col+aura+emerald*fxGlow(fxRay(sprout-o,ray),0.098)*0.219;
}
fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let dx=0.249*(dpdx(rd)+dpdy(rd));
    return 0.5*(blessing(ro,normalize(rd+dx),t)+blessing(ro,normalize(rd-dx),t));
}
