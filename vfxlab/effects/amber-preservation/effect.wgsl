fn resin(p: vec3f) -> f32 {
    let q=fxFold((fxRotate(0.27)*p.xz)*vec2f(0.90,1.13),7.0);
    let r=q.x;
    let shoulder=abs(p.y+0.012);
    let vertical=r+0.093*p.y;
    let bevel=0.67*r+0.741*shoulder;
    return max(max(vertical-0.245,bevel-0.304),shoulder-0.285);
}

fn dragonfly(p: vec3f) -> vec2f {
    let skull=length(p-vec3f(0,0.127,0))-0.032;
    let eye=length(vec3f(abs(p.x)-0.024,p.y-0.133,p.z-0.013))-0.021;
    let head=length(vec3f(p.x,(p.y-0.074)*0.612,p.z))-0.036;
    let tail=fxRod(p,vec3f(0,0.048,0),vec3f(0,-0.19,0))-(0.018+0.039*p.y);
    let tip=length(p+vec3f(0,0.189,0))-0.014;
    let stem=min(min(skull,head),min(tip,tail));
    return select(vec2f(stem,0),vec2f(eye,1),eye<stem);
}

fn fossil(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let turn=fxRotate(0.68*sin(t*0.87-1.57));
    let tilt=fxRotate(-0.21+0.1*sin(t*2.13));
    let a=turn*ro.xz;
    let b=turn*rd.xz;
    let o=vec3f(tilt*vec2f(a.x,ro.y-0.331-0.021*cos(t*1.8)),a.y);
    let d=vec3f(tilt*vec2f(b.x,rd.y),b.y);
    let gold=vec3f(1.0,0.52,0.082);
    let honey=vec3f(0.89,0.274,0.028);
    let mint=vec3f(0.074,0.91,0.79);
    var c=fxFloor(ro,rd,honey*0.19,0.31);
    let range=fxBall(o,d,0.414);
    var depth=range.x;
    var surface=8.0;
    var outer=vec3f(0.0);
    for(var i=0;i<55 && depth<range.y;i++) {
        let p=o+d*depth;
        let sd=resin(p);
        if sd<0.00038 {
            surface=depth;
            let e=vec2f(0.00076,-0.00076);
            let n=normalize(e.xyy*resin(p+e.xyy)+e.yyx*resin(p+e.yyx)
                            +e.yxy*resin(p+e.yxy)+e.xxx*resin(p+e.xxx));
            let edge=pow(1.0-clamp(-dot(d,n),0.0,1.0),2.0);
            let veins=fbm3(p*19.0-vec3f(0,0.41*t,0));
            let r=reflect(d,n);
            let sky=exp(-57.0*abs(r.y-0.073));
            outer=gold*(edge*0.89+sky*0.305)+fxBrass(n,d,honey)*0.34;
            outer+=vec3f(1.0,0.79,0.48)*exp(-54.0*abs(r.x+0.46))*0.29;
            outer+=honey*fxGlow(veins-0.63,0.008)*0.24;
            c=honey*(0.207+veins*0.36);
            c+=gold*0.26*fxGlow(length(p.xy)-0.184,0.079);
            break;
        }
        depth+=sd*0.78;
    }
    if surface<8.0 {
        let flap=0.19*sin(9.6*t)*pow(0.5+0.5*cos(1.66*t),5.0);
        for(var j=0;j<4;j++) {
            let s=select(-1.0,1.0,j%2==0);
            let side=select(-1.0,1.0,j<2);
            let base=vec3f(s*0.008,0.067+side*0.009,0.0);
            let direction=normalize(vec3f(s,side*0.31,0.11+flap));
            let axis=normalize(cross(direction,vec3f(0,0,1)));
            let normal=cross(axis,direction);
            let h=fxPlane(o-base,d,normal,0.0);
            if h<surface {continue;}
            let q=o+d*h-base;
            let v=vec2f(dot(q,direction),dot(q,axis));
            let shape=length(vec2f((v.x-0.107)/0.112,(v.y-0.006*sin(v.x*31.1))/0.036));
            if shape>1.0 {continue;}
            let veins=fxGlow(sin(161.0*v.x+12.0*abs(v.y)),0.121)+fxGlow(v.y,0.0013);
            let tip=fxGlow(shape-0.96,0.039);
            let tint=mix(mint,vec3f(0.56,0.69,1.0),0.5+0.5*sin(shape*4.73+2.4*t));
            c=mix(c,vec3f(0.071,0.304,0.39),0.79)+tint*(0.27+veins*0.227+tip*0.37);
        }
        var hit=surface;
        for(var i=0;i<54 && hit<range.y;i++){
            let p=o+d*hit;
            let body=dragonfly(p);
            if body.x<0.00036 {
                let e=vec2f(0.00076,-0.00076);
                let n=normalize(e.xyy*dragonfly(p+e.xyy).x+e.yyx*dragonfly(p+e.yyx).x
                                +e.yxy*dragonfly(p+e.yxy).x+e.xxx*dragonfly(p+e.xxx).x);
                let tint=select(mint,vec3f(0.13,0.19,0.49),body.y>0.5);
                c=fxBrass(n,d,tint)*0.61+tint*0.13;
                if body.y>0.5 {c+=vec3f(0.9,0.87,0.78)*pow(max(0.0,dot(n,normalize(vec3f(-0.21,0.47,0.78)))),24.0);}
                if p.y<0.021 {c+=gold*fxGlow(sin(p.y*117.0),0.18)*0.56;}
                break;
            }
            hit+=body.x*0.82;
        }
    }
    c+=outer;
    for(var i=0;i<76;i++){
        let f=f32(i);
        let seed=hash21(vec2f(12.7*f,16.3));
        let age=fract(f*0.621+t*0.12);
        let side=fxPolar(f*2.386+age*0.79)*(0.09+0.211*seed);
        let q=vec3f(side.x,-0.303+age*0.603,side.y);
        let delta=q-o;
        if dot(delta,d)>surface && q.z< -0.055 {continue;}
        let fade=sin(age*3.14159);
        c+=gold*fxGlow(fxRay(delta,d)-0.007*seed,0.0014)*fade*0.71;
        if i%4==0 {c+=gold*fxStar(delta,d,0.0028)*fade;}
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.227;
    return 0.5*(fossil(ro,normalize(rd+delta),time)+fossil(ro,normalize(rd-delta),time));
}
