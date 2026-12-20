const brass = vec3f(0.99,0.58,0.14);
const jade = vec3f(0.05,0.66,0.55);

fn bellSpace(p: vec3f, time: f32) -> vec4f {
    let v=fxFold(p.xz,3.0);
    let z=v.y;
    let angle=sin(time*3.68+v.z*1.8)*0.24;
    let yz=fxRotate(angle)*vec2f(p.y-0.516,z);
    return vec4f(v.x-0.194,yz,v.z);
}

fn chimes(p: vec3f, time: f32) -> vec2f {
    let l=length(p.xz);
    let b=bellSpace(p,time);
    let r=length(b.xz);
    let groove=b.y+0.19;
    let wall=0.047 - 0.075*groove + 2.92*max(-groove,0.0)*max(-groove,0.0);
    let y=b.y;
    let shell=max(abs(r-wall)-0.004,abs(groove)-0.078);
    let top=max(r-0.042,abs(groove-0.079)-0.005);
    let bands=min(length(vec2f(r-0.073,groove+0.079))-0.007,
                  length(vec2f(r-wall,abs(groove)-0.052))-0.005);
    var metal=min(bands,top);
    metal=min(metal,length(vec2f(r-0.016,groove-0.084))-0.008);
    metal=min(metal,max(r-0.0029,abs(y+0.074)-0.075));
    metal=min(metal,length(vec2f(r,y+0.074))-0.011);
    let clapper=fxRotate(0.24*sin(time*3.68+b.w*1.8-1.1))*vec2f(y+0.126,b.z);
    let nt=length(vec2f(clapper.y,b.x));
    metal=min(metal,max(nt-0.003,abs(clapper.x+0.132)-0.132));
    metal=min(metal,length(vec2f(nt,clapper.x+0.157))-0.019);
    metal=min(metal,length(vec2f(nt-0.012,clapper.x+0.199))-0.003);
    let finial=(nt+0.39*abs(clapper.x+0.257)-0.028)*0.86;
    // A toroidal crown with an arched set of three supports.
    let q=fxFold(p.xz,3.0);
    let spoke=length(vec2f(q.y,p.y-0.604+1.9*q.x*q.x))-0.009;
    let rim=length(vec2f(l-0.194,p.y-0.527))-0.011;
    metal=min(metal,min(rim,max(spoke,q.x-0.197)));
    metal=min(metal,length(vec2f(l-0.114,p.y-0.58))-0.006);
    metal=min(metal,length(vec2f(l-0.034,p.y-0.612))-0.007);
    metal=min(metal,length(vec2f(length(p.xy-vec2f(0,0.677))-0.023,p.z))-0.005);
    let peak=0.86*(l+0.77*abs(p.y-0.622)-0.037);
    var shape=vec2f(metal,1);
    if shell<shape.x { shape=vec2f(shell,2); }
    if min(peak,finial)<shape.x {shape=vec2f(min(peak,finial),3);}
    return shape;
}

fn bellColor(p: vec3f, rd: vec3f, material: f32, time: f32) -> vec3f {
    let e=vec2f(0.00047,-0.00047);
    let n=normalize(e.xyy*chimes(p+e.xyy,time).x+e.yyx*chimes(p+e.yyx,time).x
                   +e.yxy*chimes(p+e.yxy,time).x+e.xxx*chimes(p+e.xxx,time).x);
    let wear=0.81+0.32*noise3(p*94.0);
    let b=bellSpace(p,time);
    let pulse=pow(abs(cos(3.68*time+b.w*1.8)),6.0);
    if material<1.5 {
        return fxBrass(n,rd,brass)*wear + vec3f(0.11,0.042,0.011);
    }
    if material>2.5 {
        return fxBrass(n,rd,jade*0.84) + vec3f(0.04,0.38,0.22)*(0.47+pulse);
    }
    let g=fxFold(b.xz,7.0);
    let h=b.y+0.19;
    let glyph=min(abs(abs(g.y)+0.45*abs(h)-0.018),abs(abs(h)-0.042));
    let decoration=1.0-smoothstep(0.001,0.0026,glyph);
    let col=fxBrass(n,rd,mix(jade*0.61,brass*1.22,decoration));
    return col*wear+vec3f(0.21,0.93,0.75)*(0.07+pulse*0.33);
}

fn chimeRay(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    var col=fxFloor(ro,rd,vec3f(0.031,0.152,0.129),0.33);
    let swing=fxRotate(0.17*time+0.27);
    let u=swing*ro.xz;
    let w=swing*rd.xz;
    let o=vec3f(u.x,ro.y,u.y);
    let d=vec3f(w.x,rd.y,w.y);
    let reach=boxRange(o,d,vec3f(-0.335,0.024,-0.335),vec3f(0.335,0.709,0.335));
    var t=reach.x;
    var limit=20.0;
    for(var i=0; i<108 && t<reach.y; i++) {
        let p=o+t*d;
        let dist=chimes(p,time);
        if dist.x<0.0004 {limit=t; col=bellColor(p,d,dist.y,time); break;}
        t+=dist.x*0.78;
    }
    for(var j=0;j<3;j++) {
        let k=f32(j);
        let phase=time*3.68+k*1.8;
        let a=sin(phase)*0.24;
        let az=fxPolar(k*fxTau/3.0);
        let tang=vec2f(-az.y,az.x);
        let center=az*0.194+tang*0.235*sin(a);
        let origin=vec3f(center.x,0.516-0.235*cos(a),center.y);
        let age=fract(phase/3.141593);
        let tone=mix(vec3f(0.07,0.76,1),vec3f(1,0.72,0.13),k*0.5);
        let dir=normalize(vec3f(tang.x*0.25,1.0,tang.y*0.25));
        let bd=fxPlane(o-origin,d,dir,-0.15*age);
        if bd>0 && bd<limit {
            let r=length(o+bd*d-origin+dir*(0.15*age));
            let aa=0.00195+0.003*exp(-14.0*abs(dot(d,dir)));
            let ring=fxGlow(r-0.06-0.227*age,aa)+0.39*fxGlow(r-0.06-0.183*age,aa);
            col+=tone*ring*(1.0-age);
        }
        for(var n=0;n<14;n++){
            let f=f32(n)+k*14.0;
            let pulse=fract(0.49*phase+hash21(vec2f(11.9,f)));
            let delta=fxPolar(f*2.4+pulse)*(0.048+0.13*pulse);
            let point=origin+vec3f(delta.x,-0.052+0.24*pulse*hash21(vec2f(f,0.5)),delta.y);
            let diff=point-o;
            if dot(diff,d)<limit {
                col+=tone*sin(3.14159*pulse)*fxStar(diff,d,0.0011+0.0017*hash21(vec2f(3.3,f)))*0.68;
            }
        }
        let offset=origin-o;
        if dot(offset,d)<limit+0.075 {
            col+=tone*0.38*exp(-fxRay(offset,d)*14.4)*(1.0-age);
        }
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let ray=0.26*(dpdx(rd)-dpdy(rd));
    return 0.5*(chimeRay(ro,normalize(rd+ray),time)+chimeRay(ro,normalize(rd-ray),time));
}
