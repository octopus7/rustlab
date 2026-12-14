var<private> hornTurn:mat2x2f;
var<private> flagTime:f32;
var<private> herald:f32;

fn horn(p:vec3f)->vec3f {
    let v=vec2f(abs(p.x)-0.015,p.y-0.293);
    return vec3f(hornTurn*v,p.z);
}

fn flag(p:vec3f)->vec3f {
    let x=abs(p.x)-0.139;
    let h=horn(p);
    let bow=0.027*sin(21.0*x-flagTime)*smoothstep(-0.026,0.164,-h.y);
    return vec3f(x,h.y,p.z+bow);
}

fn saluteSurface(p:vec3f)->vec2f {
    let q=horn(p);
    let r=length(q.yz);
    let shaft=max(r-0.021,abs(q.x-0.106)-0.095)-0.004;
    let mouth=max(r-0.034,abs(q.x-0.012)-0.009)-0.004;
    let collars=length(vec2f(r-0.026,abs(q.x-0.125)-0.073))-0.009;
    let x=clamp(q.x-0.173,0.0,0.14);
    let flare=max(abs(r-0.021-4.37*x*x)*0.57-0.0055,abs(q.x-0.243)-0.07);
    let rim=length(vec2f(r-0.107,q.x-0.313))-0.011;
    let band=max(max(flare-0.004,abs(q.x-0.272)-0.008),0.021+4.37*x*x-r);
    var hit=vec2f(min(min(shaft,flare),min(rim,mouth)),1);
    let silver=min(collars,band);
    if silver<hit.x {hit=vec2f(silver,2);}
    let f=flag(p);
    let tip=-0.138-0.102*herald+0.82*abs(f.x);
    let drape=max(max(abs(f.x)-0.069,max(f.y,tip-f.y)),abs(f.z)-0.004)*0.64;
    if drape<hit.x {hit=vec2f(drape,3);}
    let trim=length(vec2f(abs(f.x)-0.065,f.z))-0.005;
    let tassel=max(trim,max(f.y,tip-f.y));
    if tassel<hit.x {hit=vec2f(tassel,4);}
    let clasp=length(p-vec3f(0,0.304,0))-0.05;
    if clasp<hit.x {hit=vec2f(clasp,5);}
    return hit;
}

fn salute(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let gold=vec3f(1.0,0.63,0.18);
    let phase=fract(time*0.236);
    herald=smoothstep(0.073,0.282,phase)*(1.0-smoothstep(0.753,0.962,phase));
    let angle=0.18+0.48*herald+0.051*sin(time*7.13);
    hornTurn=fxRotate(-angle);
    flagTime=time*5.19;
    let ruby=vec3f(0.91,0.032,0.092);
    let navy=vec3f(0.069,0.193,0.63);
    let silver=vec3f(0.74,0.85,1.0);
    let turn=fxRotate(0.31*cos(time*1.43));
    let eye=ro-vec3f(0);
    let xo=turn*eye.xz;
    let xd=turn*rd.xz;
    let o=vec3f(xo.x,eye.y,xo.y);
    let d=vec3f(xd.x,rd.y,xd.y);
    var col=fxFloor(ro,rd,mix(navy,ruby,0.61)*0.24,0.341);

    let span=boxRange(o,d,vec3f(-0.393,0,-0.164),vec3f(0.393,0.661,0.164));
    var depth=span.x;
    var last=7.0;
    for(var i=0;i<132 && depth<span.y;i++){
        let p=o+d*depth;
        let hit=saluteSurface(p);
        if hit.x<0.00036 {
            last=depth;
            let e=vec2f(0.00055,-0.00055);
            let n=normalize(e.xyy*saluteSurface(p+e.xyy).x+e.yyx*saluteSurface(p+e.yyx).x+
                            e.yxy*saluteSurface(p+e.yxy).x+e.xxx*saluteSurface(p+e.xxx).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.67,0.78,0.48))));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let mat=i32(hit.y);
            col=fxBrass(n,d,gold)+gold*(0.14+0.23*light);
            let q=horn(p);
            let radius=length(q.yz);
            if mat==1 {
                let wall=radius-0.021-4.37*pow(max(q.x-0.173,0.0),2.0);
                if q.x>0.196 && wall<0.0 {
                    col*=0.09+0.47*smoothstep(0.219,0.31,q.x);
                    col+=gold*(0.24+0.22*sin(time*9.61))*herald;
                }
                col+=gold*fxGlow(abs(q.x-0.247)-0.013,0.002)*0.49;
            }
            if mat==2 {col=fxBrass(n,d,silver)+silver*(0.09+0.21*light);}
            if mat==3 {
                let f=flag(p);
                let dye=select(navy,ruby,p.x<0.0);
                let weave=0.051*sin(f.x*441.0)+0.063*cos(f.y*257.0);
                col=dye*(0.67+0.27*light+weave+0.14*rim);
                let tip=f.y+0.138+0.102*herald-0.82*abs(f.x);
                let cloth=vec2f(f.x,f.y+0.069+0.033*herald+f.x*sin(angle)*0.61);
                let badge=fxFold(fxRotate(-0.314159)*cloth,5.0);
                let star=0.45*badge.x+abs(badge.y)-0.015-0.005*herald;
                col+=gold*(fxGlow(tip-0.016,0.0021)+fxGlow(abs(f.x)-0.054,0.0013))*0.88;
                if star<0 {col=gold*(0.86+0.17*light+0.1*select(0.0,1.0,badge.y>0));}
            }
            if mat==5 {col=fxBrass(n,d,ruby)+ruby*0.41;}
            break;
        }
        depth+=hit.x*0.84;
    }
    for(var i=0;i<2;i++){
        let side=f32(i)*2.0-1.0;
        let axis=vec3f(side*cos(angle),sin(angle),0);
        let pivot=vec3f(side*0.015,0.293,0);
        let color=select(ruby,navy,i==1);
        for(var j=0;j<3;j++){
            let age=fract(1.16*time+f32(j)/3.0);
            let center=pivot+(0.319+(0.037+0.043*herald)*age)*axis;
            let t=fxPlane(o-center,d,axis,0.0);
            if t<0 || t>=last {continue;}
            let p=o+t*d-center;
            let r=length(p);
            let ring=r-0.092-age*0.034;
            let alpha=herald*sin(3.14159*age);
            col+=mix(color,gold,age)*fxGlow(ring,0.0034)*alpha*0.91;
        }
        let bell=pivot+0.306*axis;
        if dot(bell-o,d)<last+0.023 {col+=gold*fxStar(bell-o,d,0.021)*herald*0.54;}
    }
    for(var i=0;i<54;i++){
        let k=f32(i);
        let seed=hash21(vec2f(k,9.23));
        let age=fract(0.67*time+seed);
        let dir=fxPolar(k*2.4+age);
        let xz=dir*(0.039+0.217*age);
        let delta=vec3f(xz.x,0.312+0.359*age,xz.y)-o;
        if dot(delta,d)<last {
            col+=mix(gold,silver,seed)*fxStar(delta,d,0.0022+seed*0.0044)*sin(3.14159*age)*herald;
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(salute(ro,normalize(rd+footprint),time) + salute(ro,normalize(rd-footprint),time));
}
