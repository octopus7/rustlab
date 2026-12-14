// A shell of three staggered layers. Each leaf rotates about its base,
// then curves away from the flame. The vein and the edges are separate metals.
fn shell(q: vec3f,index:f32,time:f32) -> vec2f {
    let angle=0.27*index+0.17*time;
    let fold=fxFold(fxRotate(angle)*q.xz,8.0);
    let open=0.5+0.5*cos(1.91*time+2.55-index*0.46);
    let tilt=0.32-0.09*index+open*(1.04-0.20*index);
    let s=fxRotate(tilt)*vec2f(fold.x-0.091+index*0.018,q.y-0.127-index*0.037);
    let size=0.268-index*0.043;
    let u=clamp(s.y/size,0.0,1.0);
    let side=abs(fold.y);
    let cross=(0.028+0.042*sin(3.14159*u))*(1.0-smoothstep(0.64,1.0,u));
    let curve=s.x+0.039*u*u-2.5*side*side;
    let body=max(abs(curve)-0.006,max(side-cross,abs(s.y-0.5*size)-0.5*size));
    let ridge=max(abs(s.y-0.5*size)-0.5*size,length(vec2f(curve,side-cross))-0.0065);
    let stem=max(abs(s.y-0.5*size)-0.5*size,length(vec2f(curve+0.005,side))-0.0057);
    let vein=min(stem,ridge);
    return select(vec2f(body-0.0018,1.0),vec2f(vein,2.0),vein<body-0.0018);
}

fn flower(p: vec3f,time:f32)->vec2f {
    let s=fxFold(p.xz,8.0);
    let x=s.x;
    let r=length(p.xz);
    let foot=max(x-0.153,abs(p.y-0.021)-0.018);
    let plinth=max(x+0.51*p.y-0.158,abs(p.y-0.066)-0.036);
    let cup=max(length(vec2f(r,p.y-0.17))-0.120,p.y-0.153);
    let band=length(vec2f(x-0.144,p.y-0.041))-0.008;
    let band2=length(vec2f(r-0.106,p.y-0.114))-0.011;
    let lamp=max(r-0.079,abs(p.y-0.152)-0.008);
    var shape=vec2f(min(foot,min(plinth,cup))-0.004,3);
    if min(band,band2)<shape.x {shape=vec2f(min(band,band2),2);}
    if lamp<shape.x {shape=vec2f(lamp,4);}
    for(var k=0;k<3;k++){
        let leaf=shell(p,f32(k),time);
        if leaf.x<shape.x {shape=leaf;}
    }
    return shape;
}

fn trace(ro:vec3f,rd:vec3f,time:f32) -> vec3f {
    let range=boxRange(ro,rd,vec3f(-0.405,0,-0.405),vec3f(0.405,0.49,0.405));
    let blue=vec3f(0.074,0.51,1.0);
    let white=vec3f(0.29,1.0,1.0);
    var col=fxFloor(ro,rd,blue*0.13,0.31);
    var limit=12.0;
    var t=range.x;
    for(var i=0;i<112 && t<range.y;i++){
        let p=ro+t*rd;
        let h=flower(p,time);
        if h.x<0.00046 {
            limit=t;
            let e=vec2f(0.00067,-0.00067);
            let n=normalize(e.xyy*flower(p+e.xyy,time).x+e.yyx*flower(p+e.yyx,time).x
                    +e.yxy*flower(p+e.yxy,time).x+e.xxx*flower(p+e.xxx,time).x);
            let light=normalize(vec3f(0,0.37,0)-p);
            let rim=pow(1.0-clamp(-dot(n,rd),0.0,1.0),2.0);
            let metal=select(vec3f(0.90,0.27,0.067),vec3f(1.0,0.69,0.19),h.y>1.5);
            let tint=select(metal,vec3f(0.15,0.22,0.31),h.y>2.5);
            let spark=pow(max(0.0,dot(reflect(rd,n),light)),6.0);
            let warmth=0.25*max(0.0,dot(light,n))+0.16*rim;
            col=fxBrass(n,rd,tint)*(0.79+0.31*noise3(p*204.0));
            col+=blue*(spark*0.79+warmth);
            if h.y>3.5 {col=white;}
            break;
        }
        t+=h.x*0.58;
    }
    let span=boxRange(ro,rd,vec3f(-0.27,0.15,-0.27),vec3f(0.27,0.76,0.27));
    let ds=(min(limit,span.y)-span.x)/76.0;
    if ds>0.0 {
        var trans=1.0;
        var light=vec3f(0);
        for(var j=0;j<76;j++){
            let p=ro+rd*(span.x+ds*(f32(j)+0.5));
            let h=(p.y-0.147)/0.568;
            let q=p.xz-0.076*h*fxPolar(h*7.3-time*4.3);
            let flow=vec3f(q.x,p.y-time*0.59,q.y)*vec3f(18,9,18);
            let curls=fbm3(flow)-0.5;
            let heat=0.11*(1.0-h)-length(q)+0.20*curls;
            let ribbons=smoothstep(-0.008,0.011,heat);
            let core=smoothstep(0.005,0.080,heat);
            let opacity=1.0-exp(-ds*ribbons*22.0*smoothstep(0.0,0.065,h)*(1.0-smoothstep(0.73,1.0,h)));
            let hue=mix(vec3f(0.12,0.21,1.4),vec3f(0.11,1.2,1.5),core);
            light+=trans*opacity*(hue+vec3f(0.74,0.84,0.53)*core*core);
            trans*=1.0-opacity;
        }
        col=light+trans*col;
    }
    let glow=fxRay(vec3f(0,0.314,0)-ro,rd);
    col+=blue*exp(-glow*glow*21.0)*0.24;
    for(var k=0;k<27;k++){
        let f=f32(k);
        let age=fract((0.53+0.27*hash21(vec2f(f,4.37)))*time+f*0.618);
        let v=fxPolar(f*2.1416+age*4.3)*(0.081+age*0.114);
        let offset=vec3f(v.x,0.162+0.481*age,v.y)-ro;
        if dot(offset,rd)<limit {
            col+=white*fxStar(offset,rd,0.0015+0.0015*hash21(vec2f(f,5.19)))*sin(3.14159*age);
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (trace(ro, normalize(rd + offset), time)
                + trace(ro, normalize(rd - offset), time));
}
