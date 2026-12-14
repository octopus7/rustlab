// Map constant age to a slow traversal in the shell and fast flight outside.
// The projectile trail uses samples of this same mapping back in time.
fn driftAlong(s:f32)->f32 {
    let q=2.0*s-1.0;
    return 0.19*q+0.21*pow(abs(q),9.0)*sign(q);
}

fn lane(f:f32,age:f32,t:f32)->vec3f {
    let a=f*2.399+0.51*t;
    let radius=0.044+0.106*hash21(vec2f(f,1));
    let orbit=fxPolar(a)*radius;
    let x=driftAlong(age);
    return vec3f(x,orbit.x+0.04*sin(x*9.4+f),orbit.y);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let offset=ro-fxCenter;
    let tilt=fxRotate(-0.42);
    let a=tilt*offset.xy;
    let b=tilt*rd.xy;
    let spin=fxRotate(0.27*sin(time*0.56));
    let aa=spin*vec2f(a.x,offset.z);
    let bb=spin*vec2f(b.x,rd.z);
    let o=vec3f(aa.x,a.y,aa.y);
    let d=vec3f(bb.x,b.y,bb.y);
    let teal=vec3f(0.062,0.88,1);
    let ice=vec3f(0.63,0.97,1);
    let gold=vec3f(1.0,0.54,0.113);
    let r=0.218+0.008*sin(2.4*time);
    let sphere=fxBall(o,d,r);
    let dist=fxRay(o,d);
    var c=studio(rd)+teal*fxGlow(dist-r,0.0046)*0.64;
    if sphere.x<sphere.y {
        let n=normalize(o+d*sphere.x);
        let q=fxFold(fxRotate(time*0.13)*n.yz,60.0);
        let grazing=1.0-saturate(-dot(n,d));
        let mist=fbm3(n*7.1+vec3f(0.0,0,time*0.19));
        let wave=abs(fract(n.x*2-time*0.36)-0.5);
        let code=select(0.034,0.098,q.z%5.0==0);
        let tick=length(vec2f(q.y,max(0.0,abs(n.x)-code)));
        c+=teal*(0.10*mist+0.47*pow(grazing,2.9)+0.23*fxGlow(wave,0.008));
        c+=ice*fxGlow(tick,0.0066)*0.64;
    }
    for(var i=0;i<32;i++){
        let k=f32(i);
        let age=fract(time*0.436+k*0.6180339);
        let center=lane(k,age,time);
        let sep=length(center);
        let held=1.0-smoothstep(r-0.02,r+0.009,sep);
        let toner=mix(gold,teal,held);
        let intensity=smoothstep(0.0,0.041,age)*(1.0-smoothstep(0.958,1.0,age));
        let radius=(0.006+0.0078*held)*(0.69+0.25*cos(k));
        let ball=fxBall(o-center,d,radius);
        let spacing=fxRay(o-center,d);
        c+=toner*fxGlow(spacing-radius,0.0025)*intensity;
        if ball.x<ball.y {
            let n=normalize(o+d*ball.x-center);
            c+=intensity*(fxBrass(n,d,toner)+toner*0.46);
        }
        let skim=exp(-abs(sep-r)*113.0);
        c+=ice*fxStar(o-center,d,0.0063)*skim;
        var prev=center;
        var tail=0.0;
        for(var j=1;j<=11;j++){
            let u=f32(j)/11;
            let pos=lane(k,max(0.0,age-0.11*u),time-0.252*u);
            let path=fxTrail(o,d,prev,pos);
            let v=u-(1.0-path.y)/11;
            tail=max(tail,fxGlow(path.x,0.0014+0.0026*(1-v))*(1-v));
            prev=pos;
        }
        c+=toner*tail*mix(1.7,0.37,held)*intensity;
    }
    return c;
}
