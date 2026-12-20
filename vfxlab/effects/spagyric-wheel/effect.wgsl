fn wheel(p: vec3f,t: f32) -> vec3f {
    let v=fxFold(fxRotate(t*0.81)*p.xz,6.0);
    let q=vec3f(v.x-0.254,p.y-0.068*sin(v.z*2.094+3.41*t),v.y);
    let r=length(q.xz);
    let tube=length(vec2f(r,max(0.0,abs(q.y)-0.07)))-0.036;
    let cap=max(abs(q.y-0.106)-0.019,r-0.035)-0.004;
    let cuff=length(vec2f(r-0.041,q.y-0.077))-0.009;
    let seat=length(vec2f(r-0.037,q.y+0.062))-0.006;
    let lock=min(min(cap,cuff),seat);
    let w=length(p.xz);
    let wave=0.012*cos(t*2.63);
    let ring=length(vec2f(w-0.187,p.y+0.159-wave))-0.011;
    let sill=length(vec2f(w-0.166,p.y+0.156-wave))-0.006;
    var best=select(vec3f(tube,0,v.z),vec3f(lock,1,v.z),lock<tube);
    let brass=min(ring,sill);
    if brass<best.x {best=vec3f(brass,1,0);}
    let core=abs(p.x)+abs(p.y)*0.789+abs(p.z)-0.104;
    if core<best.x {best=vec3f(core*0.621,2,0);}
    return best;
}

fn pigment(f: f32) -> vec3f {
    return vec3f(0.551)+0.448*cos(vec3f(0,-2.094,2.094)+fxTau*f/6.0);
}

fn bottleOrbit(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let tilt=fxRotate(0.39+0.138*sin(1.2*t));
    let pitch=fxRotate(-0.47);
    let or0=vec3f(tilt*(ro.xy-fxCenter.xy),ro.z);
    let di0=vec3f(tilt*rd.xy,rd.z);
    let o=vec3f(or0.x,pitch*or0.yz);
    let d=vec3f(di0.x,pitch*di0.yz);
    let gold=vec3f(0.95,0.57,0.19);
    let white=vec3f(0.96,0.93,1.0);
    let tint=pigment(1.81*t);
    var c=fxFloor(ro,rd,tint*0.17,0.354);
    let clip=boxRange(o,d,vec3f(-0.323,-0.251,-0.323),vec3f(0.323,0.251,0.323));
    var cut=8.0;
    var depth=clip.x;
    for(var i=0;i<108 && depth<clip.y;i++){
        let p=o+d*depth;
        let h=wheel(p,t);
        if h.x<0.00035 {
            cut=depth;
            let e=vec2f(0.00068,-0.00068);
            let n=normalize(e.xyy*wheel(p+e.xyy,t).x+e.yyx*wheel(p+e.yyx,t).x
                            +e.yxy*wheel(p+e.yxy,t).x+e.xxx*wheel(p+e.xxx,t).x);
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.14);
            if h.y<0.5 {
                let dye=pigment(h.z);
                let y=p.y-0.068*sin(h.z*2.094+3.41*t);
                let level=0.034*cos(t*2.26+h.z*1.047)+0.019;
                let fluid=1.0-smoothstep(level-0.002,level+0.002,y);
                c=fxBrass(n,d,dye)*0.48+dye*(0.13+0.412*fluid);
                c+=white*(0.37*rim+0.44*fxGlow(y-level,0.0022));
            } else if h.y<1.5 {
                c=fxBrass(n,d,gold);
                let v=fxFold(fxRotate(t*0.81)*p.xz,6.0);
                let gem=length(v.xy-vec2f(0.254,0));
                c+=pigment(v.z)*(fxGlow(gem,0.011)+0.5*fxGlow(gem-0.027,0.0013));
            }
            else {
                c=fxBrass(n,d,tint)*0.49+tint*0.54;
                c+=white*fxGlow(min(abs(p.y),min(abs(p.x),abs(p.z))),0.0027)*0.8;
            }
            break;
        }
        depth+=h.x*0.77;
    }
    for(var j=0;j<6;j++){
        let f=f32(j);
        let dye=pigment(f);
        let angle=f*fxTau/6.0-t*0.81;
        let h=0.068*sin(f*2.094+3.41*t)+0.083;
        var prev=vec3f(cos(angle)*0.254,h,sin(angle)*0.254);
        var line=vec3f(1,0,0);
        var spark=prev;
        for(var k=1;k<=17;k++){
            let u=f32(k)/17.0;
            let side=fxPolar(angle-0.87*u)*(0.251-0.218*u);
            let p=vec3f(side.x,mix(h,0.069,u)+0.137*sin(u*3.14159),side.y);
            let hit=fxTrail(o,d,prev,p);
            if hit.x<line.x {line=vec3f(hit.x,u,hit.z);}
            let q=fract(1.7*t+f*0.171)*17.0-f32(k)+1.0;
            if q>=0.0 && q<=1.0 {spark=mix(prev,p,q);}
            prev=p;
        }
        if line.z<cut {
            let pulse=0.41+0.49*pow(0.5+0.5*cos(7.91*t-line.y*5.9+f),3.0);
            c+=dye*fxGlow(line.x,0.0031)*pulse;
        }
        if dot(spark-o,d)<cut {c+=dye*fxStar(spark-o,d,0.0033);}
    }
    c+=tint*fxGlow(fxRay(-o,d),0.078)*0.228;
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.23;
    return 0.5*(bottleOrbit(ro,normalize(rd+delta),time)+bottleOrbit(ro,normalize(rd-delta),time));
}
