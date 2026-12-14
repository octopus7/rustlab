fn tideShell(p:vec3f,axis:vec3f,time:f32)->f32 {
    let r=max(0.00001,length(p));
    let pole=dot(axis,p)/r;
    let surge=0.119*pow(abs(pole),6.0);
    let ripple=0.007*sin(27.0*pole-4.3*time);
    return r-0.163-surge-ripple;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let o=ro-fxCenter;
    let h=fxPolar(1.27*time+0.34);
    let axis=normalize(vec3f(h.x,0.52*h.y+0.47*h.x,h.y));
    let moon=0.361*axis;
    let light=normalize(vec3f(-0.65,0.93,0.55));
    let water=vec3f(0.09,0.62,1);
    let foam=vec3f(0.29,1,0.89);
    let gold=vec3f(1,0.67,0.28);
    let dist=fxRay(o,rd);
    var c=studio(rd)+water*exp(-27.0*dist*dist)*0.19;
    let earth=fxBall(o,rd,0.112);
    var end=8.0;
    if earth.x<earth.y {
        let n=(o+rd*earth.x)/0.112;
        let p=fxRotate(time*0.79)*n.xz;
        let islands=fbm3(vec3f(p.x,n.y,p.y)*3.13);
        let rock=mix(vec3f(0.018,0.077,0.31),vec3f(0.21,0.86,0.39),smoothstep(0.46,0.524,islands));
        c=rock*(0.29+0.74*saturate(dot(n,light)));
        c+=foam*fxGlow(islands-0.486,0.023)*0.41;
        end=earth.x;
    }
    let companion=fxBall(o-moon,rd,0.049);
    if companion.x<companion.y && companion.x<end {
        let n=normalize(o+rd*companion.x-moon);
        let rock=fbm3(6.0*n+vec3f(1,0.32,3.5));
        c=mix(vec3f(0.14,0.17,0.34),vec3f(1,0.91,0.73),smoothstep(-0.15,0.19,dot(n,light)))*(rock+0.49);
        end=companion.x;
    }
    if dot(moon-o,rd)<end+0.05 {c+=gold*fxGlow(fxRay(moon-o,rd)-0.049,0.003)*0.81;}
    let shell=fxBall(o,rd,0.301);
    if shell.x<shell.y {
        let dt=(shell.y-shell.x)/116.0;
        for(var j=0;j<116;j++){
            let t=shell.x+(f32(j)+0.5)*dt;
            if t>end {break;}
            let p=o+t*rd;
            let wall=tideShell(p,axis,time);
            if abs(wall)<0.034 {
                let r=length(p);
                let x=dot(axis,p);
                let v=fxRotate(19.0*x-time)*p.yz;
                let noise=fbm3(vec3f(p.x,v)*26+vec3f(0,time*0.84,0));
                let ripple=exp(-160.0*abs(wall+0.021*(noise-0.5)));
                let tint=mix(water,foam,smoothstep(0.17,0.28,r));
                let front=smoothstep(0.28,0.69,noise);
                c+=tint*ripple*(front*1.73+0.12)*dt*19.0;
            }
        }
    }
    let k=normalize(cross(axis,vec3f(0,1,0)));
    let b=cross(axis,k);
    for(var i=0;i<88;i++){
        let f=f32(i);
        let q=fxPolar(f*2.4+time*2.6);
        let u=fract(0.82*time+f*0.618);
        let r=0.019+0.127*(1-u)*(1-u);
        let side=select(1.0,-1.0,i%2==0);
        let p=side*axis*(0.128+0.174*u)+(k*q.x+b*q.y)*r;
        if dot(p-o,rd)<end {
            c+=foam*fxStar(p-o,rd,0.0029)*sin(3.14159*u)*0.72;
        }
    }
    return c;
}
