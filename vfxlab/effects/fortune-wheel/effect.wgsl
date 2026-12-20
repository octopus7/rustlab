// A stationary pivot and pointer surround twelve independently shaped
// enamel tiles. On a win the tile under the pointer advances on its axle.
fn prizeWheel(p: vec3f, a: f32, win: f32) -> vec2f {
    let r=length(p.xy);
    let uv=fxRotate(-a)*p.xy;
    let s=fxFold(uv.yx,12.0);
    let side=abs(s.y)*0.965926-0.258819*s.x;
    let advance=select(0.0,win*0.047,s.z==0.0);
    let disk=max(r-0.286,abs(p.z+0.044)-0.026)-0.006;
    let tile=max(max(side+0.005,abs(r-0.175)-0.089),abs(p.z-advance)-0.014)-0.002;
    let rim=length(vec2f(r-0.282,p.z+0.004))-0.019;
    let rail=length(vec2f(r-0.253,p.z-0.019-advance))-0.004;
    let hoop=length(vec2f(r-0.085,p.z-0.014))-0.008;
    let spokes=max(max(abs(side)-0.004,abs(r-0.176)-0.096),abs(p.z-0.008)-0.014);
    let stud=length(vec3f(s.x-0.284,s.y,p.z-0.015))-0.017;
    let center=max(r-0.071,abs(p.z-0.027)-0.052)-0.004;
    let jewel=length(p-vec3f(0,0,0.072))-0.049;
    let post=fxBox(vec3f(p.x,p.y-0.018,p.z+0.096),vec3f(0.029,0.319,0.021))-0.005;
    let wp=fxRotate(-0.286)*p.yz;
    let section=vec2f(length(vec2f(p.x,wp.y)),wp.x+0.337);
    let base=max(section.x-0.167,abs(section.y-0.021)-0.013)-0.005;
    let trim=length(section-vec2f(0.171,0.026))-0.006;
    let shoe=max(section.x-0.070,abs(section.y-0.044)-0.011)-0.005;
    let tooth=max(max(abs(p.x)-0.51*(p.y-0.242),p.y-0.335),abs(p.z-0.07)-0.011);
    let bridge=fxBox(vec3f(p.x,p.y-0.335,p.z+0.018),vec3f(0.029,0.009,0.096))-0.008;
    let pin=length(p-vec3f(0.0,0.325,0.08))-0.020;
    let gold=min(min(trim,shoe),min(min(hoop,rim),min(min(rail,spokes),min(center,min(bridge,tooth)))));
    var hit=vec2f(min(min(post,disk),base),1.0);
    if tile<hit.x {hit=vec2f(tile,2);}
    if gold<hit.x {hit=vec2f(gold,3);}
    if min(pin,stud)<hit.x {hit=vec2f(min(pin,stud),4);}
    if jewel<hit.x {hit=vec2f(jewel,5);}
    return hit;
}

fn symbol(uv: vec2f,k: i32) -> f32 {
    if k==1 {
        let q=abs(uv);
        return abs(q.x+0.62*q.y-0.72);
    }
    if k==2 {
        let r=length(uv);
        return abs(max(r-0.8,0.73-length(uv-vec2f(0.39,0.23))));
    }
    if k==3 {
        let q=fxFold(uv,4.0);
        return abs(length(q.xy-vec2f(0.48,0))-0.31);
    }
    if k==4 {
        let q=vec2f(abs(uv.x),uv.y);
        let arc=length(q-vec2f(0.35,0.26))-0.411;
        let v=0.81*q.x-0.65*q.y-0.52;
        return abs(select(v,arc,q.y>0.017));
    }
    if k==5 {
        let q=fxFold(uv,9.0);
        return min(abs(length(uv)-0.47),max(abs(q.y),abs(q.x-0.74)-0.16));
    }
    let star=fxFold(fxRotate(-0.314159)*uv,5.0);
    return abs(0.455*star.x+abs(star.y)-0.423);
}

fn sweepstakes(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let age=fract(time*0.276);
    let spin=smoothstep(0.02,0.519,age);
    let turn=3.0*fxTau*spin;
    let win=smoothstep(0.49,0.594,age)*(1.0-smoothstep(0.86,0.994,age));
    let tilt=fxRotate(0.286);
    let yaw=fxRotate(0.29+0.077*cos(time*1.6));
    let eye=ro-vec3f(0,0.337,0);
    let u=yaw*eye.xz;
    let v=yaw*rd.xz;
    let o=vec3f(u.x,tilt*vec2f(eye.y,u.y));
    let d=vec3f(v.x,tilt*vec2f(rd.y,v.y));
    let gold=vec3f(1,0.64,0.17);
    let colors=array<vec3f,6>(vec3f(0.52,0.089,0.12),vec3f(0.023,0.34,0.48),
           vec3f(0.19,0.084,0.49),vec3f(0.033,0.53,0.29),vec3f(0.76,0.073,0.22),vec3f(0.77,0.38,0.027));
    var col=fxFloor(ro,rd,gold*0.13,0.38);
    var last=5.0;
    let bounds=boxRange(o,d,vec3f(-0.31,-0.426,-0.315),vec3f(0.31,0.40,0.149));
    var t=bounds.x;
    for(var i=0;i<88 && t<bounds.y;i++) {
        let p=o+d*t;
        let h=prizeWheel(p,turn,win);
        if h.x<0.00046 {
            last=t;
            let e=vec2f(0.00055,-0.00055);
            let n=normalize(e.xyy*prizeWheel(p+e.xyy,turn,win).x+e.yyx*prizeWheel(p+e.yyx,turn,win).x+
                            e.yxy*prizeWheel(p+e.yxy,turn,win).x+e.xxx*prizeWheel(p+e.xxx,turn,win).x);
            let spun=fxRotate(-turn)*p.xy;
            let sector=fxFold(spun.yx,12.0);
            let index=i32(sector.z)%6;
            let r=length(p.xy);
            let light=max(0.0,dot(n,normalize(vec3f(-0.35,0.78,0.71))));
            col=fxBrass(n,d,gold)+gold*0.17;
            if h.y==1.0 {
                let wood=vec3f(0.35,0.071,0.044)*(0.6+0.54*noise3(p*74.0));
                col=fxBrass(n,d,wood)+wood*0.41;
                if p.z< -0.070 && p.z> -0.079 && r<0.29 {
                    let inlay=abs(abs(sector.y)+abs(sector.x-0.154)*0.37-0.039);
                    col+=gold*(fxGlow(r-0.223,0.00178)+fxGlow(inlay,0.00186))*0.44;
                }
            }
            if h.y==2.0 {
                let tint=colors[index];
                col=fxBrass(n,d,tint)*0.51+tint*(0.38+0.32*light);
                let q=vec2f(sector.y,sector.x-0.184)/0.042;
                let line=symbol(q,index);
                col+=vec3f(1.0,0.88,0.53)*fxGlow(line,0.052)*0.92;
                if sector.z==0.0 {col+=gold*win*0.37;}
            }
            if h.y==4.0 {col+=gold*0.53+vec3f(0.15);}
            if h.y==5.0 {col=fxBrass(n,d,colors[1])+colors[1]*(0.38+0.62*win);}
            break;
        }
        t+=h.x*0.87;
    }
    for(var i=0;i<12;i++){
        let k=f32(i);
        let a=fxPolar(turn+1.570796+fxTau*k/12.0);
        let tip=vec3f(a*0.284,0.034)-o;
        let strength=0.30+0.26*sin(time*7.34+k*1.571)+0.16*win;
        if dot(tip,d)<last+0.012 {
            col+=vec3f(1,0.74,0.31)*strength*fxStar(tip,d,0.0077);
        }
    }
    for(var i=0;i<42;i++){
        let k=f32(i);
        let burst=clamp((age-0.475)*2.30,0.0,1.0);
        let seed=hash21(vec2f(k,3.2));
        let direction=fxPolar(k*2.39996);
        let point=vec3f(0,0.18,0.087)+vec3f(direction.x*0.62,0.29+direction.y*0.41,0.28*seed)*burst-vec3f(0,0.83*burst*burst,0);
        let offset=point-o;
        let safety=1.0-smoothstep(0.322,0.48,length(point.xy));
        if dot(offset,d)<last {
            let flare=pow(max(0.0,sin(burst*3.14159)),0.68)*safety;
            col+=mix(gold,colors[i%6],0.58)*fxStar(offset,d,0.0023+seed*0.0034)*flare;
        }
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(sweepstakes(ro,normalize(rd+footprint),time) + sweepstakes(ro,normalize(rd-footprint),time));
}
