// A two-turn staircase made from a grand piano's keyboard.
const ivoryCount=28.0;

fn struck(index: f32, clock: f32) -> f32 {
    let step=14.0*fract((clock-index)/14.0);
    return exp(-2.6*step);
}

fn clavier(p: vec3f, clock: f32) -> vec3f {
    let angle=atan2(p.z,p.x)/fxTau;
    let fraction=fract(angle+0.5);
    let slot=ivoryCount*fraction;
    let r=length(p.xz);
    var h=vec3f(2.0,0.0,0.0);
    for(var lap=-1;lap<=2;lap++){
        let t=slot+ivoryCount*f32(lap);
        if t< -6.0 || t>61.0 {continue;}
        let idx=clamp(round(t),0.0,55.0);
        let hit=struck(idx,clock);
        let y=0.078+0.0097*idx;
        let reach=0.358-0.00143*idx;
        let side=(abs(t-idx)-0.472)*r*fxTau/ivoryCount;
        let white=max(max(side,abs(r-reach+0.076)-0.076),abs(p.y-y+0.019*hit)-0.015);
        if white<h.x {h=vec3f(white,1,hit);}
        let j=clamp(floor(t),0.0,54.0);
        let note=j-7.0*floor(j/7.0);
        if note!=2.0 && note!=6.0 {
            let b=abs(t-j-0.5);
            let key=max(max((b-0.227)*r*fxTau/ivoryCount,abs(r-reach+0.106)-0.046),abs(p.y-0.103-j*0.0097)-0.019);
            if key<h.x {h=vec3f(key,2,hit);}
        }
        let v=clamp(t,0.0,55.0);
        let edge=max(-0.5-t,t-55.5)*r*fxTau/ivoryCount;
        let x=r-0.358+0.00143*v;
        let z=p.y-0.078-0.0097*v;
        let base=max(edge,max(abs(z+0.038)-0.016,abs(x+0.079)-0.074));
        if base<h.x {h=vec3f(base,2,0);}
        let rim=max(edge,min(length(vec2f(x+0.006,z+0.041))-0.008,length(vec2f(x+0.155,z))-0.011));
        if rim<h.x {h=vec3f(rim,3,0);}
    }
    return h;
}

fn concert(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let spin=fxRotate(0.41*time+0.72);
    let o=vec3f(spin*ro.xz,ro.y).xzy;
    let d=vec3f(spin*rd.xz,rd.y).xzy;
    let tempo=5.4*time;
    let amber=vec3f(1,0.55,0.096);
    let teal=vec3f(0.013,0.86,0.91);
    var rgb=fxFloor(ro,rd,vec3f(0.133,0.119,0.064),0.373);
    let box=boxRange(o,d,vec3f(-0.375,0.010,-0.375),vec3f(0.375,0.674,0.375));
    var t=box.x;
    var depth=10.0;
    for(var i=0;i<121 && t<box.y;i++){
        let p=o+d*t;
        let h=clavier(p,tempo);
        if h.x<0.00036 {
            let e=vec2f(0.00042,-0.00042);
            let n=normalize(e.xxx*clavier(p+e.xxx,tempo).x+e.xyy*clavier(p+e.xyy,tempo).x+
                e.yxy*clavier(p+e.yxy,tempo).x+e.yyx*clavier(p+e.yyx,tempo).x);
            let lit=0.64+0.36*dot(n,normalize(vec3f(-0.62,0.66,0.71)));
            rgb=vec3f(0.93,0.864,0.715)*lit;
            if h.y==2.0 {rgb=fxBrass(n,d,vec3f(0.055,0.063,0.091))*0.81;}
            if h.y==3.0 {rgb=fxBrass(n,d,amber);}
            rgb=mix(rgb,teal*1.15,h.z);
            depth=t;
            break;
        }
        t+=min(0.015,h.x*0.67);
    }
    for(var j=0;j<56;j++){
        let k=f32(j);
        let phase=fract((tempo-k)/14.0);
        if phase>0.56 {continue;}
        let dir=fxPolar(fxTau*(k/ivoryCount-0.5));
        let start=vec3f(dir.x,0,dir.y)*(0.323-0.00143*k)+vec3f(0,0.095+0.0097*k,0);
        let end=start+vec3f(dir.x*0.10*phase,0.109*sin(phase*5.27),dir.y*0.10*phase);
        let strength=1.0-1.78*phase;
        let tint=mix(teal,amber,phase*1.78);
        let h=fxTrail(o,d,start,end);
        if h.z<depth {rgb+=tint*0.67*strength*fxGlow(h.x,0.0037);}
        let v=end-o;
        if dot(v,d)<depth {rgb+=tint*strength*fxStar(v,d,0.007);}
    }
    for(var lane=0;lane<3;lane++){
        let u=f32(lane);
        var last=vec3f(0,0.066,0);
        var best=4.0;
        for(var j=1;j<=56;j++){
            let q=f32(j)/56.0;
            let dir=fxPolar(13.0*q+2.0944*u-3.73*time);
            let r=0.102*sin(3.14159*q);
            let point=vec3f(dir.x*r,0.066+0.576*q,dir.y*r);
            let h=fxTrail(o,d,last,point);
            if h.z<depth {best=min(best,h.x);}
            last=point;
        }
        rgb+=mix(teal,amber,u*0.5)*0.73*fxGlow(best,0.0045);
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(concert(ro,normalize(rd+0.23*(du+dv)),time)
             + concert(ro,normalize(rd-0.23*(du+dv)),time));
}
