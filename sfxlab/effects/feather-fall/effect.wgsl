// The pennaceous surface folds and twists about a curved rachis. Positive
// and negative sides have different barb lengths and shear angles.
fn vane(p:vec3f,t:f32)->vec4f {
    let u=clamp((p.y+0.33)/0.66,0.0,1.0);
    let h=clamp((u-0.16)/0.84,0.0,1.0);
    let bend=0.057*sin(4.1*u-0.31)+0.024*sin(t*1.7+u*4.9);
    let x=p.x-bend;
    let z=p.z-0.054*cos(u*4.5+t*1.5);
    let wing=fxRotate((u-0.4)*1.22+0.24*sin(t*1.27))*vec2f(x,z);
    let width=0.117*pow(clamp(4.0*h*(1.0-h),0.0,1.0),0.73)
        *select(0.74,1.0,wing.x>0);
    let fold=wing.y+0.28*abs(wing.x)-1.13*wing.x*wing.x;
    let barb=(p.y-0.54*abs(wing.x)-1.36*wing.x*wing.x)*99.0;
    let groove=0.5+0.5*cos(fxTau*barb);
    let notch=pow(0.5+0.5*sin(barb*0.74+3.1*sign(wing.x)+sin(barb*0.51)),23.0);
    let fringe=width*(1.0-0.28*notch-0.027*groove);
    let surface=max(abs(fold)-0.0017,max((abs(wing.x)-fringe)*0.32,abs(wing.x)-width));
    let rod=length(wing)-(0.0064-0.0051*u);
    let shape=max(abs(p.y)-0.329,min(rod,surface));
    return vec4f(shape,rod,abs(wing.x)/max(width,0.001),barb);
}

fn plumeRay(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let origin=ro-fxCenter-vec3f(0.075*sin(1.6*t+2.1),0.06*cos(2.43*t),0.018*cos(t));
    let tilt=fxRotate(0.62+0.49*sin(1.57*t));
    let turn=fxRotate(0.17+0.76*cos(1.19*t));
    let a=tilt*origin.xy;
    let b=tilt*rd.xy;
    let c=turn*vec2f(a.x,origin.z);
    let e=turn*vec2f(b.x,rd.z);
    let eye=vec3f(c.x,a.y,c.y);
    let ray=vec3f(e.x,b.y,e.y);
    var col=fxFloor(ro,rd,vec3f(0.093,0.054,0.023),0.33);
    let range=boxRange(eye,ray,vec3f(-0.24,-0.334,-0.225),vec3f(0.24,0.334,0.225));
    var trace=range.x;
    var limit=8.0;
    for(var i=0;i<100 && trace<range.y;i++){
        let p=eye+ray*trace;
        let shape=vane(p,t);
        if shape.x<0.00029 {
            limit=trace;
            let eps=vec2f(0.00034,-0.00034);
            let n=normalize(eps.xyy*vane(p+eps.xyy,t).x+eps.yyx*vane(p+eps.yyx,t).x
                 +eps.yxy*vane(p+eps.yxy,t).x+eps.xxx*vane(p+eps.xxx,t).x);
            let gold=vec3f(1.0,0.63,0.19);
            let weave=0.5+0.5*cos(shape.w*fxTau);
            let stripe=0.5+0.5*sin(p.y*10.0+t*2.3+2.0*shape.z);
            let tint=mix(vec3f(0.25,0.22,0.63),vec3f(0.11,0.85,0.79),stripe);
            let light=0.47+0.47*abs(dot(n,normalize(vec3f(-0.41,0.87,0.79))));
            let rim=pow(1.0-clamp(-dot(n,ray),0.0,1.0),2.2);
            let edge=smoothstep(0.79,0.95,shape.z);
            col=mix(tint,gold,edge)*light*(0.78+0.31*weave+0.34*shape.z);
            col+=vec3f(0.61,0.92,1)*rim*0.53;
            if shape.y<0.00033 {col=fxBrass(n,ray,gold)+vec3f(0.36,0.16,0.028);}
            col+=gold*0.31*fxGlow(shape.y,0.007);
            let sheen=exp(-380.0*pow(abs(p.y-0.16*p.x-0.44*sin(1.89*t)),2.0));
            col+=vec3f(0.63,1.0,0.93)*sheen*(0.18+0.43*weave);
            if shape.y>0.0005 {
                let accent=fxGlow(abs(shape.z-0.60-0.07*sin(p.y*19.0)),0.012);
                col+=gold*0.60*accent*(0.31+0.69*weave);
            }
            break;
        }
        trace+=0.55*shape.x;
    }
    for(var j=0;j<75;j++) {
        let k=f32(j);
        let age=fract(hash21(vec2f(k,5.9))+0.47*t);
        let angle=age*4.97+k*2.38;
        let radius=0.103+0.16*hash21(vec2f(k,87))+0.041*sin(7.0*age);
        let point=vec3f(radius*cos(angle),0.738*(age-0.5),radius*sin(angle));
        let delta=point-origin;
        if dot(delta,rd)>limit {continue;}
        let gain=sin(3.14159*age);
        let seed=hash21(vec2f(4.91,k));
        let tint=mix(vec3f(1,0.62,0.17),vec3f(0.31,0.92,1),seed);
        let w=0.0014+0.0024*pow(seed,3.0);
        col+=tint*gain*fxStar(delta,rd,w)*0.74;
        let trail=point-vec3f(-radius*sin(angle),0.16,radius*cos(angle))*seed*0.37;
        let streak=fxTrail(origin,rd,point,trail);
        col+=tint*gain*(1.0-streak.y)*fxGlow(streak.x,w*0.39)*0.47;
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let x=0.28*dpdx(rd);
    let y=0.28*dpdy(rd);
    return (plumeRay(ro,normalize(rd+x-y),time)+plumeRay(ro,normalize(rd-x),time)
             +plumeRay(ro,normalize(rd+y),time))/3.0;
}
