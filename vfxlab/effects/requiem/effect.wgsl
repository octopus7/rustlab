// A rose window made of three counter-rotating courses of stained glass.
// Gold ribs and the projected light belong to the same moving geometry.
fn pane(p: vec2f, level: f32, time: f32) -> vec4f {
    let ticks=8.0+level*4.0;
    let crest=fxFold(p,ticks);
    let h=crest.x-(0.104+level*0.098);
    let span=0.026+level*0.006;
    let shape=length(vec2f(h*0.55,crest.y))-span;
    let radius=length(p);
    let frameR=abs(radius-(0.069+0.095*level))-0.004;
    let line=min(abs(shape),abs(frameR));
    let glow=0.3+0.7*pow(0.5+0.5*cos(crest.z*fxTau/ticks*3.0-2.84*time+level*1.3),3.0);
    let amber=vec3f(0.94,0.43,0.081);
    let blue=vec3f(0.093,0.31,0.96);
    let rose=vec3f(0.94,0.054,0.27);
    let base=select(select(rose,blue,level>0.5),amber,level>1.5);
    let glass=mix(base,rose,0.45*pow(abs(sin(crest.z*9.87+0.4)),2.0));
    let enamel=abs(abs(h)*0.39+abs(crest.y)-span*0.62);
    let tone=glass*(0.43+glow*0.63)*(0.88+0.25*noise3(vec3f(p*99.0,level)));
    let seam=min(enamel,abs(crest.y));
    let tracing=mix(tone,vec3f(0.11,0.049,0.024),0.68*(1.0-smoothstep(0.0008,0.0027,seam)));
    let lit=tracing+glass*0.62*fxGlow(length(vec2f(h,crest.y))-0.011,0.0021);
    let channel=min(line,abs(radius-0.361));
    let lead=1.0-smoothstep(0.0016,0.004,channel);
    var alpha=0.76*(1.0-smoothstep(-0.002,0.003,shape));
    alpha=max(alpha,lead);
    return vec4f(mix(lit,vec3f(0.94,0.63,0.23)*(0.71+0.36*glow),lead),alpha);
}

fn dirge(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let turn=fxRotate(0.17+0.23*cos(time*0.76));
    let eye=ro-fxCenter-vec3f(0,0.052,0);
    let u=turn*eye.xz;
    let v=turn*rd.xz;
    let o=vec3f(u.x,eye.y,u.y);
    let d=vec3f(v.x,rd.y,v.y);
    let gold=vec3f(1.0,0.66,0.17);
    let ruby=vec3f(0.94,0.061,0.18);
    var color=fxFloor(ro,rd,vec3f(0.13,0.047,0.12),0.39);
    let floorT=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    if floorT>0.0 {
        let q=(ro+floorT*rd).xz;
        let radius=length(q);
        if radius<0.415 {
            for(var j=0;j<3;j++) {
                let f=f32(j);
                let local=fxRotate(time*select(0.23,-0.19,j==1))*q;
                let stamp=pane(local,f,time);
                let ripple=noise3(vec3f(q*112.0,1.36*time));
                color+=stamp.rgb*stamp.a*(0.056+0.21*ripple);
            }
        }
    }
    // Composite the three courses from the furthest to the nearest.
    for(var j=0;j<3;j++) {
        let k=select(f32(j),2.0-f32(j),o.z>0.0);
        let z=(1.0-k)*(0.069+0.047*sin(2.49*time));
        let t=fxPlane(o,d,vec3f(0,0,1),z);
        if t<=0.0 {continue;}
        let q=(o+t*d).xy;
        let r=length(q);
        let spin=fxRotate(time*select(0.23,-0.19,k==1.0));
        let zoom=1.0+0.043*sin(2.49*time-0.83*k);
        let stamp=pane(spin*q*zoom,k,time);
        color=mix(color,stamp.rgb,stamp.a);
        let aperture=0.104+0.098*k;
        color+=stamp.rgb*stamp.a*0.23+vec3f(0.17,0.054,0.116)*exp(-abs(r-aperture)*39.0);
    }
    let shell=fxBall(o,d,0.069);
    if shell.x<shell.y {
        let n=normalize(o+d*shell.x);
        color=fxBrass(n,d,ruby)+0.46*ruby;
    }
    let halo=fxRay(o,d);
    color+=gold*(fxGlow(halo,0.028)+fxStar(-o,d,0.013))*0.68;
    for(var i=0;i<32;i++) {
        let f=f32(i);
        let phi=f*fxTau/32.0-0.23*time;
        let radial=fxPolar(phi);
        let bead=vec3f(radial*0.361/(1.0+0.043*sin(2.49*time-1.66)),0.0);
        let offset=bead-o;
        let high=i%4==0;
        color+=gold*fxStar(offset,d,select(0.0024,0.0051,high));
        if high {
            let pillar=fxTrail(o,d,bead-vec3f(0,0,0.105),bead+vec3f(0,0,0.105));
            color+=gold*fxGlow(pillar.x,0.0019)*0.59;
        }
    }
    for(var i=0;i<33;i++) {
        let f=f32(i);
        let q=fxPolar(2.42*f-time*0.17)*(0.116+0.149*hash21(vec2f(f,6.0)));
        let phase=fract(f*0.618+time*0.37);
        let lengthZ=0.43*phase;
        let start=vec3f(q,-0.13);
        let tip=vec3f(q*1.14,lengthZ);
        let beam=fxTrail(o,d,start,tip);
        let ink=mix(vec3f(0.12,0.34,1.0),ruby,hash21(vec2f(0.4,f)));
        let vanish=sin(3.14159*phase);
        color+=ink*vanish*fxGlow(beam.x,0.0021)*0.41;
        color+=ink*vanish*fxStar(tip-o,d,0.0036);
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(dirge(ro,normalize(rd+0.23*(du+dv)),time)
             + dirge(ro,normalize(rd-0.23*(du+dv)),time));
}
