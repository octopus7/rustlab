fn rootRod(p: vec3f,a: vec3f,b: vec3f,r0: f32,r1: f32) -> f32 {
    let h=clamp(dot(p-a,b-a)/dot(b-a,b-a),0.0,1.0);
    return length(p-a-(b-a)*h)-mix(r0,r1,h);
}

fn herb(p: vec3f,t: f32,shout: f32) -> vec2f {
    let q=vec3f(abs(p.x),p.yz);
    let bulb=length(p*vec3f(1.0,0.823,1.14))-0.139;
    let knee=vec3f(0.071+0.021*cos(t*10.8),-0.168,0.018);
    let foot=vec3f(0.047+0.024*sin(t*11.1),-0.256,-0.033);
    let root=rootRod(q,vec3f(0.044,-0.093,0),knee,0.059,0.041);
    let toe=rootRod(q,knee,foot,0.042,0.002);
    let elbow=vec3f(0.159,-0.009+0.043*shout,0.033);
    let hand=vec3f(0.226,0.074+0.063*shout,0.012);
    let branch=rootRod(q,vec3f(0.097,-0.038,0),elbow,0.038,0.028);
    let arm=rootRod(q,elbow,hand,0.03,0.005);
    let side=min(min(root,toe),min(branch,arm));
    let flesh=min(side,bulb);
    let whorl=fxFold(fxRotate(t*0.88)*p.xz,5.0);
    let leaf=fxRotate(-0.64+0.18*shout)*(vec2f(whorl.x,p.y)-vec2f(0.101,0.212));
    let blade=length(vec3f(leaf.x*0.29,leaf.y,whorl.y*0.73))-0.042;
    let stem=rootRod(p,vec3f(0,0.11,0),vec3f(0,0.217,0),0.032,0.013);
    let sprout=min(stem,blade);
    let eye=fxRod(q,vec3f(0.039,0.026,0.111),vec3f(0.086,0.047,0.089))-0.008;
    let crease=fxRod(q,vec3f(0.039,0.026,0.111),vec3f(0.08,0.013,0.093))-0.007;
    var best=select(vec2f(flesh,0),vec2f(sprout,1),sprout<flesh);
    let face=min(eye,crease);
    if face<best.x {best=vec2f(face,2);}
    return best;
}

fn screech(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let shout=0.5+0.5*sin(9.1*t+2.03);
    let lift=0.274+0.076*(0.5+0.5*cos(t*4.13));
    let tilt=fxRotate(0.129*cos(5.1*t));
    let o=vec3f(tilt*vec2f(ro.x,ro.y-lift),ro.z);
    let d=vec3f(tilt*rd.xy,rd.z);
    let gold=vec3f(1.0,0.67,0.126);
    let leafy=vec3f(0.31,0.88,0.081);
    let bark=vec3f(0.79,0.397,0.144);
    let ink=vec3f(0.126,0.029,0.014);
    var c=fxFloor(ro,rd,bark*0.22,0.305);
    let range=boxRange(o,d,vec3f(-0.279,-0.281,-0.269),vec3f(0.279,0.37,0.269));
    var depth=range.x;
    var cut=6.0;
    for(var i=0;i<153 && depth<range.y;i++){
        let p=o+d*depth;
        let h=herb(p,t,shout);
        if h.x<0.00036 {
            cut=depth;
            let e=vec2f(0.00072,-0.00072);
            let n=normalize(e.xyy*herb(p+e.xyy,t,shout).x+e.yyx*herb(p+e.yyx,t,shout).x
                            +e.yxy*herb(p+e.yxy,t,shout).x+e.xxx*herb(p+e.xxx,t,shout).x);
            let diffuse=0.4+0.59*max(0.0,dot(n,normalize(vec3f(-0.61,0.69,0.48))));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.19);
            let grain=noise3(p*vec3f(61.0,24.0,62.0));
            if h.y<0.5 {
                c=bark*(0.693+0.41*grain)*diffuse+gold*rim*0.29;
                if p.z>0.071 {
                    let uv=vec2f(p.x,(p.y+0.036)/(0.54+0.61*shout));
                    let mouth=length(uv)-0.046;
                    let tongue=length(uv+vec2f(0,0.04))-0.027;
                    let inside=mix(ink,vec3f(0.93,0.193,0.169),1.0-smoothstep(-0.001,0.001,tongue));
                    c=mix(c,inside,1.0-smoothstep(-0.001,0.001,mouth));
                    c+=vec3f(0.32,0.037,0.043)*fxGlow(length(vec2f(abs(p.x)-0.083,(p.y+0.007)*1.68)),0.017);
                }
            } else if h.y<1.5 {
                let fold=fxFold(fxRotate(t*0.88)*p.xz,5.0);
                c=leafy*(diffuse+0.13*grain+0.091*cos(136.0*fold.x-39.0*abs(fold.y)))+gold*fxGlow(fold.y,0.0019)*0.38;
            } else {c=ink;}
            break;
        }
        depth+=h.x*0.53;
    }
    for(var j=0;j<8;j++){
        let side=select(-1.0,1.0,j%2==0);
        let a=fract(1.67*t+0.25*f32(j/2));
        let q=vec3f(side*(0.075+0.22*a),0.026+0.065*a-0.179*a*a,0.107+0.081*a);
        let delta=q-o;
        if dot(delta,d)>cut {continue;}
        let scale=sin(a*3.14159);
        let r=fxRay(delta,d);
        c+=vec3f(0.16,0.73,1.0)*fxGlow(r,0.009)*scale;
        c+=vec3f(0.99,0.95,0.91)*fxGlow(r-0.007,0.0015)*scale;
    }
    let wave=fract(1.45*t);
    for(var j=0;j<3;j++) {
        let a=fract(wave+f32(j)/3.0);
        let y=-0.033+a*0.05;
        let h=fxPlane(o,d,vec3f(0,0,1),0.13+0.122*a);
        if h<0.0 || h>cut {continue;}
        let q=o.xy+d.xy*h-vec2f(0,y);
        let radius=0.092+0.266*a;
        let r=length(q);
        let mask=smoothstep(0.31,0.86,abs(q.x)/max(0.0001,r));
        c+=gold*fxGlow(r-radius,0.00292)*(1.0-a)*mask*1.3;
    }
    for(var j=0;j<59;j++){
        let f=f32(j);
        let seed=hash21(vec2f(9.83*f,3.1));
        let age=fract(1.33*t+f*0.621);
        let side=fxPolar(5.47*f)*(0.056+age*0.283);
        let p=vec3f(side.x,0.006+0.552*age*(1.0-age)*seed,side.y);
        if dot(p-ro,rd)>cut {continue;}
        let delta=p-ro;
        let r=fxRay(delta,rd);
        c+=bark*fxGlow(r,0.006+0.003*seed)*sin(3.14159*age)*0.64;
        if j%6==0 {c+=gold*fxStar(delta,rd,0.0019);}
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.229;
    return 0.5*(screech(ro,normalize(rd+delta),time)+screech(ro,normalize(rd-delta),time));
}
