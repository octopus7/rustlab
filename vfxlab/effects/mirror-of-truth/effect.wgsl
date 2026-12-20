const silver=vec3f(0.64,0.79,0.94);
const gold=vec3f(1.0,0.57,0.096);
const glass=vec3f(0.08,0.27,0.54);
const mist=vec3f(0.53,0.14,0.81);

fn edgeMetal(p:vec3f)->vec2f {
    let q=vec2f(p.x,p.y*0.775);
    let r=length(q);
    let rim=length(vec2f(abs(r-0.207)-0.013,p.z))-0.009;
    let plate=max(abs(r-0.207)-0.015,abs(p.z)-0.006);
    let f=fxFold(q,16.0);
    let leaf=max(abs(f.x-0.233)+0.71*abs(f.y)-0.022,abs(p.z)-0.007);
    let top=length(vec3f(f.x-0.234,f.y,p.z))-0.012;
    let shell=min(rim,leaf);
    var h=vec2f(shell,1);
    if plate<h.x {h=vec2f(plate,2);}
    if top<h.x {h=vec2f(top,3);}
    return vec2f(h.x*0.64,h.y);
}

fn reveal(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let r=fxRotate(0.57*cos(t*1.47));
    let a=r*ro.xz;
    let b=r*rd.xz;
    let o=vec3f(a.x,ro.y-0.312-0.018*sin(2.3*t),a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let sweep=0.258*cos(2.27*t);
    var col=fxFloor(ro,rd,mix(mist,gold,0.5-sweep)*0.16,0.293);
    var depth=7.0;
    let panel=fxPlane(o,d,vec3f(0,0,1),0.0);
    if panel>0.0 {
        let p=o+d*panel;
        let q=vec2f(p.x,0.775*p.y);
        if length(q)<0.201 {
            depth=panel;
            let sparkle=fbm3(vec3f(q*14.0,0.57*t));
            let gloss=pow(0.5+0.5*cos(13.4*(q.x+q.y)+3.1*d.x),7.0);
            let local=q+0.037*d.xy;
            let v=vec2f(abs(local.x),local.y);
            let face=length(vec2f(v.x,0.82*v.y))+0.14*max(-v.y,0.0)-0.119;
            let eye=length(vec2f(v.x-0.052,1.71*(v.y-0.27*v.x)))-0.023;
            let horn=abs(v.x-0.061-0.28*v.y)-0.022+0.086*v.y;
            let horns=max(horn,abs(v.y-0.113)-0.058);
            let smile=abs(v.y+0.064-7.3*v.x*v.x);
            var dark=mist*(0.15+0.62*sparkle);
            if min(face,horns)<0.0 {
                dark=mix(vec3f(0.036,0.012,0.11),mist,0.24*sparkle);
                dark+=mist*fxGlow(min(face,horns),0.0034);
                if eye<0.0 || (smile<0.004 && v.x<0.061) {dark=vec3f(1.0,0.073,0.39);}
            }
            let f=fxFold(fxRotate(0.47*t)*local,8.0);
            let star=abs(abs(f.x-0.091)*0.41+abs(f.y)-0.022);
            let rim=abs(abs(length(local)-0.114)-0.046);
            let wheel=abs(length(f.xy-vec2f(0.093,0.028))-0.024);
            let light=glass*(0.38+sparkle)+gold*fxGlow(min(star,min(wheel,rim)),0.0023);
            let line=q.x+q.y*0.29-sweep;
            col=mix(dark,light,smoothstep(-0.018,0.018,line));
            col+=silver*(gloss*0.17+fxGlow(line,0.004));
            col+=gold*fxGlow(line,0.019)*0.29;
        }
    }
    let area=boxRange(o,d,vec3f(-0.27,-0.341,-0.021),vec3f(0.27,0.341,0.021));
    var k=area.x;
    for(var j=0;j<78 && k<min(depth,area.y);j++){
        let p=o+d*k;
        let h=edgeMetal(p);
        if h.x<0.00039 {
            depth=k;
            let e=vec2f(0.00052,-0.00052);
            let n=normalize(e.xyy*edgeMetal(p+e.xyy).x+e.yyx*edgeMetal(p+e.yyx).x+e.yxy*edgeMetal(p+e.yxy).x+e.xxx*edgeMetal(p+e.xxx).x);
            col=fxBrass(n,d,silver);
            if h.y>1.5 {col=fxBrass(n,d,gold);}
            if h.y>2.5 {col=fxBrass(n,d,glass)+glass*0.47;}
            break;
        }
        k+=h.x*0.87;
    }
    for(var j=0;j<16;j++){
        let v=fxPolar(f32(j)*0.392699);
        let p=vec3f(v.x*0.234,v.y*0.302,0);
        if dot(p-o,d)<depth+0.014 {
            let glow=exp(-17.3*abs(p.x-sweep));
            col+=gold*fxStar(p-o,d,0.0021+0.0041*glow);
        }
    }
    for(var i=0;i<41;i++){
        let f=f32(i);
        let u=fract(f*0.618+t*0.44);
        let v=fxPolar(f*2.394+0.84*u);
        let p=vec3f(v.x*(0.232+u*0.092),v.y*(0.239+0.101*u),0.166*sin(f)*u);
        if dot(p-o,d)<depth {col+=mix(mist,gold,smoothstep(-0.19,0.19,p.x-sweep))*fxGlow(fxRay(p-o,d),0.0027)*sin(3.14159*u);}
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let v=(dpdx(rd)-dpdy(rd))*0.24;
    return 0.5*(reveal(ro,normalize(rd+v),time)+reveal(ro,normalize(rd-v),time));
}
