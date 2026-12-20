var<private> readLetter:f32;
var<private> hinge:mat2x2f;
var<private> spin:mat2x2f;

fn flapPoint(p:vec3f)->vec3f {
    let w=hinge*vec2f(p.y-0.123,p.z-0.012);
    return vec3f(p.x,w);
}

fn lovePoint(p:vec3f)->vec3f {
    let v=spin*p.xz;
    return vec3f(v.x,p.y-0.039-0.224*readLetter,v.y-0.068*readLetter);
}

fn postSurface(p:vec3f)->vec2f {
    let q=flapPoint(p);
    let panel=fxBox(p,vec3f(0.217,0.125,0.011))-0.005;
    let cover=max(max(abs(q.x)-0.218,max(q.y-0.007,-q.y-0.166+0.69*abs(q.x))),abs(q.z-0.011)-0.005)*0.81;
    let seal=max(length(q.xy-vec2f(0,-0.139))-0.047-0.003*sin(13.0*atan2(q.y+0.139,q.x)),abs(q.z-0.026)-0.011);
    let v=lovePoint(p);
    let size=0.16+0.84*readLetter;
    let u=vec2f(abs(v.x),v.y)/size;
    let lobes=length(u-vec2f(0.053,0.038))-0.063;
    let tip=max(u.x-0.79*(u.y+0.113),u.y-0.028);
    let heart=(min(lobes,tip)-0.021*pow(max(0.0,1.0-abs(lobes-tip)/0.084),2.0))*size;
    let ruby=max(heart,abs(v.z)+0.34*heart-0.013*size)*0.61;
    var hit=vec2f(panel,1);
    if cover<hit.x {hit=vec2f(cover,2);}
    if seal<hit.x {hit=vec2f(seal,3);}
    if readLetter>0.011 && ruby<hit.x {hit=vec2f(ruby,4);}
    return hit;
}

fn post(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let gold=vec3f(1.0,0.63,0.18);
    let phase=fract(time*0.245);
    let lift=smoothstep(0.031,0.264,phase)*(1.0-smoothstep(0.76,0.99,phase));
    readLetter=smoothstep(0.183,0.412,phase)*(1.0-smoothstep(0.681,0.817,phase));
    hinge=fxRotate(-2.697*lift);
    spin=fxRotate(0.46*sin(2.41*time));
    let cream=vec3f(1.0,0.82,0.61);
    let rose=vec3f(1.0,0.067,0.248);
    let ink=vec3f(0.57,0.14,0.091);
    let tilt=fxRotate(0.13*sin(2.97*time));
    let turn=fxRotate(0.39*sin(time*1.48));
    let eye=ro-vec3f(0,0.243+0.028*sin(2.17*time),0);
    let xo=turn*eye.xz;
    let xd=turn*rd.xz;
    let o=vec3f(tilt*vec2f(xo.x,eye.y),xo.y);
    let d=vec3f(tilt*vec2f(xd.x,rd.y),xd.y);
    var col=fxFloor(ro,rd,rose*0.27,0.341);

    let span=boxRange(o,d,vec3f(-0.249,-0.156,-0.25),vec3f(0.249,0.397,0.213));
    var depth=span.x;
    var last=7.0;
    for(var i=0;i<107 && depth<span.y;i++){
        let p=o+d*depth;
        let hit=postSurface(p);
        if hit.x<0.00036 {
            last=depth;
            let e=vec2f(0.00055,-0.00055);
            let n=normalize(e.xyy*postSurface(p+e.xyy).x+e.yyx*postSurface(p+e.yyx).x+
                            e.yxy*postSurface(p+e.yxy).x+e.xxx*postSurface(p+e.xxx).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.67,0.78,0.48))));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let mat=i32(hit.y);
            col=fxBrass(n,d,gold)+gold*(0.14+0.23*light);
            let q=flapPoint(p);
            if mat==1 || mat==2 {
                let edge=min(0.205-abs(p.x),0.113-abs(p.y));
                let seam=abs(p.y-0.57*abs(p.x)+0.031);
                let fold=min(seam,abs(p.y+0.125+0.58*(abs(p.x)-0.219)));
                col=cream*(0.72+0.28*light+0.14*noise3(p*161.0));
                if mat==1 {
                    col*=1.0-0.37*fxGlow(fold,0.0027);
                    col=mix(col,ink,1.0-smoothstep(0.0,0.0026,abs(edge)));
                    let border=abs(edge-0.007);
                    col+=gold*fxGlow(border,0.0017)*0.47;
                }
                if mat==2 {
                    let stitch=q.y+0.149-0.69*abs(q.x);
                    col*=1.0-0.39*fxGlow(stitch,0.0019);
                    col=mix(col,rose*0.81,0.27*lift);
                }
            }
            if mat==3 {
                let v=q.xy-vec2f(0,-0.139);
                let glyph=abs(v.x)+0.76*abs(v.y)-0.016;
                col=ink*(0.89+0.39*light)+fxBrass(n,d,rose)*0.43;
                col+=gold*(fxGlow(length(v)-0.033,0.0017)+fxGlow(glyph,0.0013))*0.89;
            }
            if mat==4 {
                col=fxBrass(n,d,rose)*0.73+rose*(0.46+0.24*light+0.33*rim);
                col+=vec3f(0.61,0.24,0.11)*rim;
            }
            break;
        }
        depth+=hit.x*0.81;
    }
    for(var i=0;i<59;i++){
        let k=f32(i);
        let spark=hash21(vec2f(k,2.31));
        let age=fract(time*0.57+spark);
        let xz=fxPolar(k*2.4+age*0.82)*(0.056+0.273*age);
        let delta=vec3f(xz.x,0.049+age*0.376,xz.y)-o;
        let glow=sin(3.14159*age)*readLetter;
        if dot(delta,d)<last {col+=mix(rose,gold,spark)*fxStar(delta,d,0.0027+spark*0.0038)*glow;}
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(post(ro,normalize(rd+footprint),time) + post(ro,normalize(rd-footprint),time));
}
