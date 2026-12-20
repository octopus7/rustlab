// Three staggered rhythmic cuts. An afterimage hangs in space as the next note arrives.
fn arcPoint(u: f32, lane: f32, age: f32, time: f32) -> vec3f {
    let angle=-2.54+4.91*u;
    let dir=fxPolar(angle);
    let r=0.325+0.022*cos(6.28*u)-0.096*age;
    let v=vec3f(dir.x*r,dir.y*r,(u-0.5)*0.36+0.041*sin(2.0*angle));
    let tilt=fxRotate(0.64*cos(lane*2.26)-0.48*sin(time*1.12));
    let tilted=vec3f(v.x,tilt*v.yz);
    let turn=fxRotate(-lane*2.0944+0.84*time);
    return vec3f(turn*tilted.xy,tilted.z);
}

fn flourish(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let o=ro-vec3f(0,0.345,0);
    let red=vec3f(1,0.071,0.097);
    let yellow=vec3f(1,0.55,0.021);
    let white=vec3f(0.87,0.85,1.0);
    let tempo=time*0.74+0.119;
    var rgb=fxFloor(ro,rd,vec3f(0.183,0.043,0.059),0.35);
    for(var i=0;i<3;i++){
        let lane=f32(i);
        let age=fract(tempo-lane/3.0);
        let tint=select(select(red,yellow,i==1),vec3f(1,0.071,0.38),i==2);
        let head=smoothstep(0.0,0.384,age);
        let tail=smoothstep(0.328,1.0,age);
        let strength=1.0-smoothstep(0.41,0.992,age);
        var prior=arcPoint(tail,lane,age,time);
        var priorInside=prior;
        var envelope=100.0;
        var edge=100.0;
        var thread=100.0;
        var glint=100.0;
        for(var j=1;j<=68;j++){
            let k=f32(j)/68.0;
            let u=mix(tail,head,k);
            let point=arcPoint(u,lane,age,time);
            let taper=max(0.0,sin(k*3.14159));
            let width=sqrt(taper)*smoothstep(0.01,0.32,head-tail);
            let inside=point*(1.0-0.226*width);
            let h=fxTrail(o,rd,prior,point);
            let rail=fxTrail(o,rd,priorInside,inside);
            let blend=fxTrail(o,rd,mix(prior,priorInside,0.39),mix(point,inside,0.39));
            edge=min(edge,h.x/(0.086+width));
            envelope=min(envelope,blend.x/(0.026+width));
            thread=min(thread,rail.x/(0.065+width));
            if j%6==0 {
                let rest=inside*0.84;
                let stem=fxTrail(o,rd,inside,rest);
                let bead=fxRay(rest-o,rd);
                glint=min(glint,min(stem.x,0.30*bead)/(0.062+width));
            }
            prior=point;
            priorInside=inside;
        }
        rgb+=strength*(tint*(fxGlow(edge,0.0081)+0.47*fxGlow(envelope,0.021)+0.62*fxGlow(thread,0.003))
            +white*0.83*fxGlow(edge,0.003)+yellow*fxGlow(glint,0.0027));
        let tip=arcPoint(head,lane,age,time)-o;
        rgb+=white*1.36*fxStar(tip,rd,0.010)*(1.0-smoothstep(0.26,0.62,age));
        for(var j=0;j<44;j++){
            let h=f32(j);
            let p=hash21(vec2f(lane,h));
            let f=fract(1.73*time+0.61803*h);
            let v=arcPoint(mix(tail,head,p),lane,age,time);
            let vel=vec3f(cos(h*2.92),sin(h*1.79),cos(h*4.13))*0.089;
            let spark=v+vel*f;
            let streak=fxTrail(o,rd,spark,spark-0.24*vel);
            rgb+=mix(tint,yellow,p)*strength*(1.0-f)*fxGlow(streak.x,0.0023);
        }
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(flourish(ro,normalize(rd+0.23*(du+dv)),time)
             + flourish(ro,normalize(rd-0.23*(du+dv)),time));
}
