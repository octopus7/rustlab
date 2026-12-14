// The black links pivot about their individual axes. At the release beat
// the strands recoil, shedding their crimson glow and a cloud of hot metal.
const iron=vec3f(0.32,0.37,0.48);
const vermilion=vec3f(1.0,0.065,0.014);
const amber=vec3f(1.0,0.70,0.21);

fn chain(p:vec3f,t:f32,kick:f32)->vec2f {
    let k=fxFold(p.xy,4.0);
    let offset=p.z-0.039*sin(k.z*1.57+t*1.92+3.8*k.x);
    let v=0.116+0.094*kick;
    let angle=0.81*sin(k.z*3.27+1.73*t)+0.34;
    let x=k.x-v;
    let chainID=clamp(round(x/0.061),0.0,3.0);
    var shape=1.0;
    for(var i=-1;i<=1;i++){
        let index=chainID+f32(i);
        if index<0.0 || index>3.0 {continue;}
        let pos=index*0.061;
        let tilt=angle+index*1.570796+0.94*kick*sin(index+1.4*k.z);
        let width=0.023;
        let q=fxRotate(tilt)*vec2f(k.y-0.059*kick*sin(1.3*index+k.z+t*2.2),offset);
        let side=max(abs(x-pos)-0.017,0.0);
        let ring=length(vec2f(length(vec2f(side,q.x))-width,q.y))-0.0086;
        shape=min(shape,ring);
    }
    return vec2f(shape*0.81,1.0);
}

fn seal(p:vec3f,kick:f32)->vec2f {
    let q=fxFold(p.xy,8);
    let dist=q.x-0.089;
    let rim=length(vec2f(dist,abs(p.z)-0.025))-0.007;
    let body=max(dist,abs(p.z)-0.023);
    let groove=p.x-0.74*p.y+0.009*sin(p.y*122.0);
    let split=0.049*kick-abs(groove);
    let plate=max(min(rim,body),0.40*split);
    return vec2f(plate,select(2.0,3.0,rim<body));
}

fn shackles(p:vec3f,t:f32,kick:f32)->vec2f {
    let a=chain(p,t,kick);
    let b=seal(p,kick);
    return select(a,b,b.x<a.x);
}

fn episode(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let angle=0.68+0.19*sin(t*1.7);
    let yaw=fxRotate(0.31+0.23*sin(t*0.91));
    let spin=fxRotate(angle);
    let u=yaw*(ro-fxCenter).xz;
    let v=yaw*rd.xz;
    let o=vec3f(spin*vec2f(u.x,ro.y-0.33),u.y);
    let d=vec3f(spin*vec2f(v.x,rd.y),v.y);
    let cycle=fract(t/3.0)*3.0;
    let age=cycle-1.66;
    let recoil=smoothstep(0.0,0.29,age)*(1.0-smoothstep(0.54,1.22,age));
    let pressure=smoothstep(-1.21,0.0,age)*(1.0-smoothstep(0.0,0.24,age));
    let flash=exp(-27.0*abs(age));
    let spent=smoothstep(0.0,0.23,age)*(1.0-smoothstep(0.79,1.31,age));
    let area=boxRange(o,d,vec3f(-0.49,-0.49,-0.152),vec3f(0.49,0.49,0.152));
    var k=area.x;
    var depth=10.0;
    var color=fxFloor(ro,rd,vermilion*(0.051+0.08*pressure),0.36);
    var heat=0.0;
    for(var i=0;i<120 && k<area.y;i++){
        let p=o+d*k;
        let hit=shackles(p,t,recoil);
        if hit.x<0.00038 {
            depth=k;
            let e=vec2f(0.00049,-0.00049);
            let n=normalize(e.xyy*shackles(p+e.xyy,t,recoil).x+e.yyx*shackles(p+e.yyx,t,recoil).x
                           +e.yxy*shackles(p+e.yxy,t,recoil).x+e.xxx*shackles(p+e.xxx,t,recoil).x);
            let r=length(p.xy);
            let rust=fbm3(p*119.0);
            let power=0.5+0.5*sin(42.0*r-t*6.0);
            let glow=mix(vermilion,vec3f(0.32,0.79,0.93),spent);
            color=fxBrass(n,d,iron)*(0.74+0.44*rust)+glow*(0.087+0.41*pressure)*power;
            if hit.y>1.5 {
                let x=fxFold(p.xy,4);
                let stripe=abs(abs(x.x-0.040)*0.48+abs(x.y)-0.019);
                let groove=abs(p.x-0.74*p.y+0.009*sin(p.y*122.0));
                let split=abs(groove-0.049*recoil);
                let sun=fxGlow(min(stripe,abs(r-0.071)),0.0019);
                color=vec3f(0.13,0.04,0.053)+(0.63*glow+0.44*amber)*sun+amber*fxGlow(split,0.0034)*(0.34+recoil);
                if hit.y>2.5 {color=fxBrass(n,d,amber);}
            }
            break;
        }
        let step=hit.x*0.75;
        heat+=step*exp(-113.0*hit.x);
        k+=step;
    }
    let tint=mix(vermilion,vec3f(0.16,0.68,0.92),spent);
    color+=tint*(0.58+pressure)*heat*4.3;
    let origin=fxRay(-o,d);
    color+=(amber*flash*fxGlow(origin,0.085)+tint*(0.14+0.44*pressure)*exp(-origin*12.8));
    if age>0.0 && age<1.19 {
        for(var i=0;i<88;i++){
            let f=f32(i);
            let seed=hash21(vec2f(f,7.0));
            let u=fxPolar(f*2.4)*(0.32+0.63*seed);
            let motion=vec3f(u.x,u.y-0.43*age,hash21(vec2f(2.7,f))-0.5);
            let life=age*(1.63+0.67*seed);
            if life>=1.0 {continue;}
            let p=motion*age;
            let s=fxTrail(o,d,p,p-0.064*motion);
            if s.z<depth {
                let heat=sin(3.14159*life);
                color+=mix(amber,vec3f(0.45,0.89,1.0),seed)*fxGlow(s.x,0.0027)*heat*(1.0-0.81*s.y);
            }
        }
        color+=amber*fxStar(-o,d,0.029)*exp(-3.1*age);
    }
    return color;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let x=dpdx(rd);
    let y=dpdy(rd);
    return (episode(ro,normalize(rd+0.29*x+0.13*y),time)
          + episode(ro,normalize(rd-0.21*x+0.22*y),time)
          + episode(ro,normalize(rd-0.16*x-0.32*y),time))/3.0;
}
