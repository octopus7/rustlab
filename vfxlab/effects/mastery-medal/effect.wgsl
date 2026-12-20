var<private> flare:f32;
var<private> clothTime:f32;

// Two lengths of silk pivot about the clasp as the award unfurls.
fn streamer(p:vec3f)->vec3f {
    let q=fxRotate(-0.26-0.23*flare)*vec2f(abs(p.x)-0.036,p.y+0.029);
    let bend=0.032*sin(18.0*q.y+clothTime)*smoothstep(0.133,0.31,-q.y);
    return vec3f(q,p.z+0.077+bend+0.23*q.x);
}

fn honorSurface(p:vec3f)->vec2f {
    let r=length(p.xy);
    let z=abs(p.z);
    let disc=max(r-0.172,z-0.024)-0.006;
    let ring=length(vec2f(r-0.165,z-0.027))-0.013;
    let scallop=fxFold(p.xy,16.0);
    let ray=vec3f(scallop.x-0.168,scallop.y,p.z);
    let facet=0.52*abs(ray.x)+abs(ray.y)+0.59*abs(ray.z)-0.033;
    var hit=vec2f(min(min(disc,ring),0.75*facet),1);
    let seal=max(r-0.131,z-0.033)-0.006;
    if seal<hit.x {hit=vec2f(seal,2);}
    let stars=fxFold(fxRotate(-0.314159)*p.xy,5.0);
    let badge=stars.x*0.498+abs(stars.y)-0.062;
    let prism=max(badge,z+0.74*badge-0.045)*0.72;
    if prism<hit.x {hit=vec2f(prism,3);}
    let ruby=length(vec3f(p.xy,(z-0.072)*1.61))*0.62-0.020;
    if ruby<hit.x {hit=vec2f(ruby,4);}
    let q=streamer(p);
    let d=max(max(abs(q.x)-0.074,q.y+0.107),max(abs(q.z)-0.004,-q.y-0.278-0.107*flare+0.055-0.74*abs(q.x)));
    if 0.57*d<hit.x {hit=vec2f(0.57*d,5);}
    let clasp=fxBox(p-vec3f(0,-0.121,-0.072),vec3f(0.136,0.016,0.021))-0.007;
    if clasp<hit.x {hit=vec2f(clasp,6);}
    return hit;
}

fn honor(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let gold=vec3f(1.0,0.63,0.18);
    let phase=fract(time*0.212);
    let lift=smoothstep(0.063,0.318,phase)*(1.0-smoothstep(0.754,0.964,phase));
    flare=smoothstep(0.11,0.429,phase)*(1.0-smoothstep(0.717,0.96,phase));
    clothTime=time*4.74;
    let red=vec3f(0.87,0.037,0.085);
    let navy=vec3f(0.043,0.139,0.347);
    let slant=fxRotate(0.12*sin(time*3.08));
    let turn=fxRotate(fxTau*smoothstep(0.033,0.331,phase)+0.267*cos(2.22*time));
    let eye=ro-vec3f(0,0.351+0.086*lift+0.018*sin(time*2.77),0);
    let xo=turn*eye.xz;
    let xd=turn*rd.xz;
    let o=vec3f(slant*vec2f(xo.x,eye.y),xo.y);
    let d=vec3f(slant*vec2f(xd.x,rd.y),xd.y);
    var col=fxFloor(ro,rd,navy*(0.3+0.29*lift),0.341);

    let span=boxRange(o,d,vec3f(-0.355,-0.431,-0.153),vec3f(0.355,0.243,0.121));
    var depth=span.x;
    var last=7.0;
    for(var i=0;i<109 && depth<span.y;i++){
        let p=o+d*depth;
        let hit=honorSurface(p);
        if hit.x<0.00036 {
            last=depth;
            let e=vec2f(0.00055,-0.00055);
            let n=normalize(e.xyy*honorSurface(p+e.xyy).x+e.yyx*honorSurface(p+e.yyx).x+
                            e.yxy*honorSurface(p+e.yxy).x+e.xxx*honorSurface(p+e.xxx).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.67,0.78,0.48))));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let mat=i32(hit.y);
            col=fxBrass(n,d,gold)+gold*(0.14+0.23*light);
            let r=length(p.xy);
            if mat==1 {
                let q=fxFold(p.xy,32.0);
                let jewel=length(q.xy-vec2f(0.146,0));
                col*=1.0-0.69*(1.0-smoothstep(0.006,0.008,jewel));
                col+=gold*(0.31*fxGlow(jewel-0.007,0.001)+0.4*fxGlow(r-0.173,0.0014));
            }
            if mat==2 {
                col=fxBrass(n,d,navy)+navy*0.62;
                let q=fxFold(p.xy,42.0);
                col+=gold*(0.23*fxGlow(q.y,0.0013)+fxGlow(r-0.128,0.002));
            }
            if mat==3 {
                let q=fxFold(fxRotate(-0.314159)*p.xy,5.0);
                col+=gold*(0.18+0.52*fxGlow(q.y,0.0016));
            }
            if mat==4 {col=fxBrass(n,d,red)+red*0.39;}
            if mat==6 {col+=gold*fxGlow(abs(p.y+0.121)-0.012,0.0015);}
            if mat==5 {
                let q=streamer(p);
                let band=abs(q.x);
                let tint=select(red,navy,band<0.029);
                let shade=0.44+0.59*smoothstep(0.144,0.24,r);
                col=tint*shade*(0.68+0.39*light+0.19*rim+0.18*sin(q.x*118.0+q.y*15.0));
                col+=gold*(fxGlow(band-0.033,0.0016)+fxGlow(band-0.064,0.0018))*shade;
            }
            let sweep=0.57*sin(2.46*time+1.87);
            if mat!=5 {col+=vec3f(0.98,0.85,0.52)*fxGlow(p.x-0.37*p.y-sweep,0.011)*0.54;}
            break;
        }
        depth+=hit.x*0.85;
    }
    for(var i=0;i<31;i++){
        let fi=f32(i);
        let seed=hash21(vec2f(fi,17.0));
        let age=fract(seed+time*0.41);
        let direction=fxPolar(fi*2.399+time*0.13);
        let u=vec3f(direction,0.56*(2.0*seed-1.0));
        let head=u*(0.22+age*0.136);
        let tail=head-u*(0.046+0.061*seed);
        let line=fxTrail(o,d,tail,head);
        let fade=sin(3.14159*age)*flare*(1.0-smoothstep(0.16,0.216,head.y));
        if line.z<last {col+=gold*fxGlow(line.x,0.0024)*line.y*fade*0.73;}
        if dot(head-o,d)<last {col+=gold*fxStar(head-o,d,0.0027+seed*0.0027)*fade;}
    }
    let jewel=vec3f(0,0,0.088*sign(o.z))-o;
    if dot(jewel,d)<last+0.012 {col+=red*fxStar(jewel,d,0.021)*(0.39+0.22*sin(4.81*time));}
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(honor(ro,normalize(rd+footprint),time) + honor(ro,normalize(rd-footprint),time));
}
