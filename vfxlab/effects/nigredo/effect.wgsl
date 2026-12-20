fn fragment(p: vec3f,t: f32,level: f32) -> vec2f {
    let r=length(p);
    let field=fbm3(p*15.71-vec3f(0,t*0.55,0));
    let edge=p.y-level+0.171*(field-0.5);
    let stone=max(abs(r-0.194)-0.016,-edge);
    let pitch=r-0.152-0.057*(field-0.49);
    let v=fract(0.93*t);
    let neck=length(vec2f(length(p.xz),max(0.0,abs(p.y+0.148)-0.033)))-0.027;
    let bead=length((p+vec3f(0,0.178+0.12*v*v,0))*vec3f(1,0.81,1))-0.033*sin(3.14159*v);
    let drop=min(neck,bead);
    let heart=min(pitch,drop);
    return select(vec2f(stone,1),vec2f(heart,0),heart<stone);
}

fn featherFall(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let level=0.189*sin(t*1.45-2.88);
    let lift=0.314+0.016*cos(t*1.9);
    let o=ro-vec3f(0,lift,0);
    let ivory=vec3f(0.89,0.85,0.78);
    let silver=vec3f(0.476,0.613,0.804);
    let plum=vec3f(0.419,0.143,0.773);
    let onyx=vec3f(0.039,0.043,0.078);
    var c=fxFloor(ro,rd,plum*0.19,0.36);
    let clip=fxBall(o,rd,0.319);
    var depth=clip.x;
    var cut=6.0;
    for(var i=0;i<98 && depth<clip.y;i++){
        let p=o+rd*depth;
        let h=fragment(p,t,level);
        if h.x<0.00037 {
            cut=depth;
            let e=vec2f(0.00071,-0.00071);
            let n=normalize(e.xyy*fragment(p+e.xyy,t,level).x+e.yyx*fragment(p+e.yyx,t,level).x
                            +e.yxy*fragment(p+e.yxy,t,level).x+e.xxx*fragment(p+e.xxx,t,level).x);
            let edge=pow(1.0-clamp(-dot(n,rd),0.0,1.0),2.13);
            let k=fbm3(p*15.71-vec3f(0,t*0.55,0));
            let height=p.y-level+0.171*(k-0.5);
            if h.y>0.5 {
                let fleck=fbm3(p*51.0);
                let light=max(0.0,dot(n,normalize(vec3f(0.42,0.69,0.51))));
                c=ivory*(0.28+0.61*light)*(0.53+0.64*fleck);
                c=mix(onyx,c,smoothstep(0.006,0.093,height));
                c+=plum*fxGlow(height-0.009,0.0052);
            } else {
                c=fxBrass(n,rd,onyx)*0.74+plum*(0.91*edge+0.35*fxGlow(k-0.55,0.017));
            }
            break;
        }
        depth+=h.x*0.38;
    }
    let gas=fxBall(o,rd,0.429);
    let ds=(min(gas.y,cut)-gas.x)/35.0;
    if ds>0.0 {
        for(var i=0;i<35;i++){
            let p=o+rd*(gas.x+(f32(i)+0.51)*ds);
            let q=vec3f(fxRotate(4.16*p.y+t*1.37)*p.xz,p.y-t*0.22);
            let k=fbm3(q*12.6);
            let fog=max(0.0,k-0.443)*exp(-19.0*abs(length(p.xz)-0.24));
            let rise=1.0-smoothstep(0.096,0.331,abs(p.y-level));
            c+=plum*ds*7.43*fog*rise;
        }
    }
    for(var j=0;j<27;j++) {
        let f=f32(j);
        let seed=hash21(vec2f(f*12.4,2.1));
        let age=fract(t*(0.23+0.19*seed)+f*0.618);
        let a=f*4.63+age*2.84+t*0.43;
        let side=fxPolar(a)*(0.233+0.142*age);
        let q=vec3f(side.x,-0.269+0.624*age,side.y);
        let n=normalize(vec3f(cos(a),0.55*cos(3.0*t+f),sin(a)));
        let v=normalize(cross(n,vec3f(0,1,0)));
        let w=cross(n,v);
        let h=fxPlane(o-q,rd,n,0.0);
        if h<0.0 || h>cut {continue;}
        let p=o+rd*h-q;
        let uv=fxRotate(0.641+0.87*sin(t*1.56+f))*vec2f(dot(v,p),dot(w,p));
        let y=uv.y/(0.032+0.059*seed);
        let x=uv.x-0.007*y*y;
        let radius=abs(x)-0.019*max(0.0,1.0-y*y)*(1.0+0.23*cos(29.0*y-681.0*abs(x)));
        let feather=max(radius,abs(y)*0.04-0.04);
        let opacity=(1.0-smoothstep(0.0,0.0011,feather))*sin(age*3.14159);
        let colour=onyx+silver*(0.41*fxGlow(x,0.001)+0.16*fxGlow(feather,0.0013))+plum*0.16*max(0.0,sign(x));
        c=mix(c,colour,opacity);
        c+=silver*fxGlow(feather,0.00201)*0.69*sin(age*3.14159);
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.23;
    return 0.5*(featherFall(ro,normalize(rd+delta),time)+featherFall(ro,normalize(rd-delta),time));
}
