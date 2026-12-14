fn ell(p:vec3f,r:vec3f)->f32 {
    return (length(p/r)-1.0)*min(r.x,min(r.y,r.z));
}
fn crab(p:vec3f,t:f32)->vec2f {
    let side=select(-1.0,1.0,p.x>0.0);
    let q=vec3f(abs(p.x),p.yz);
    let body=ell(p-vec3f(0,1.553,0),vec3f(1.601,0.871,1.126));
    let belly=ell(p-vec3f(0,1.28,0.143),vec3f(1.539,0.571,1.06));
    let top=vec3f(0.551,2.411,0.66);
    let stalk=fxRod(q,vec3f(0.47,1.77,0.69),top)-0.141;
    let eye=length(q-top)-0.269;
    let iris=length(q-top-vec3f(-0.041,0.057,0.154))-0.156;
    let smile=length(vec2f(q.y-1.617-0.67*q.x*q.x,q.z-1.117+0.171*q.x*q.x));
    var hit=vec2f(min(stalk,body),1.0);
    if(belly<hit.x){hit=vec2f(belly,2.0);}
    if(eye<hit.x){hit=vec2f(eye,3.0);}
    if(iris<hit.x){hit=vec2f(iris,4.0);}
    if(smile-0.067<hit.x && q.x<0.376){hit=vec2f(smile-0.067,4.0);}
    for(var i=0;i<4;i++){
        let k=f32(i);
        let phase=t*4.931+k*1.931+side*1.57;
        let root=vec3f(0.783,1.331,-0.987+0.473*k);
        let joint=vec3f(1.936+0.377*sin(1.131*k),1.021+0.164*sin(phase),-1.484+0.761*k);
        let foot=vec3f(2.361+0.394*sin(1.731*k)+0.164*cos(phase),0.088+0.263*max(0.0,sin(phase)),joint.z+0.157*(k-1.5));
        let lower=fxRod(q,joint,foot)-0.087-0.096*clamp(q.y,0.0,1.0);
        let leg=min(lower,fxRod(q,root,joint)-0.191);
        if(leg<hit.x){hit=vec2f(leg,1.0);}
    }
    let beat=sin(t*3.411+0.914*side);
    let palm=vec3f(2.281,2.611+0.267*beat,0.617);
    let elbow=vec3f(2.042,1.554,0.631);
    let arm=min(fxRod(q,vec3f(1.04,1.577,0.421),elbow),fxRod(q,elbow,palm))-0.263;
    let u=q-palm;
    let claw=ell(u,vec3f(0.638,0.537,0.397));
    let finger=ell(vec3f(fxRotate(0.087+0.329*beat)*(u.xy-vec2f(0.281,0.497)),u.z),vec3f(0.257,0.721,0.266));
    let thumb=ell(vec3f(fxRotate(-0.109-0.237*beat)*(u.xy-vec2f(-0.239,0.449)),u.z),vec3f(0.224,0.627,0.241));
    let limb=min(arm,min(claw,min(finger,thumb)));
    if(limb<hit.x){hit=vec2f(limb,1.0);}
    return hit;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let yaw=0.614+0.323*cos(time*1.81);
    let xz=fxRotate(yaw)*ro.xz*10.18;
    let ray=fxRotate(yaw)*rd.xz;
    let o=vec3f(xz.x-0.343*sin(time*2.14),ro.y*10.18,xz.y);
    let d=vec3f(ray.x,rd.y,ray.y);
    var col=fxFloor(o,d,vec3f(0.048,0.178,0.263),3.336);
    if(d.y< -0.0001){
        let q=o.xz-d.xz*o.y/d.y;
        let r=length(q*vec2f(0.79,1.21));
        let n=fbm(q*4.73+time*0.371);
        let foam=pow(0.5+0.5*cos(13.21*r+4.31*n-5.41*time),6.0);
        col+=vec3f(0.113,0.673,0.761)*(foam*n+0.241*n)*(1.0-smoothstep(1.97,4.13,r));
    }
    let b=boxRange(o,d,vec3f(-3.331,0,-2.132),vec3f(3.331,4.37,1.941));
    var s=b.x;
    var end=99.0;
    for(var i=0;i<124 && s<b.y;i++){
        let p=o+d*s;
        let h=crab(p,time);
        if(h.x<0.0024){
            end=s;
            let e=vec2f(0.004,-0.004);
            let n=normalize(e.xyy*crab(p+e.xyy,time).x+e.yxy*crab(p+e.yxy,time).x+
                e.yyx*crab(p+e.yyx,time).x+e.xxx*crab(p+e.xxx,time).x);
            let light=0.411+0.61*max(0.0,dot(n,normalize(vec3f(-0.57,0.674,0.484))));
            let gloss=pow(max(0.0,dot(reflect(d,n),normalize(vec3f(-0.327,0.837,0.516)))),21.0);
            let rim=pow(clamp(1.0+dot(d,n),0.0,1.0),2.71);
            let shell=mix(vec3f(0.837,0.041,0.034),vec3f(1.0,0.286,0.091),smoothstep(1.1,3.2,p.y));
            col=shell*light+vec3f(1.0,0.579,0.218)*rim;
            if(h.y==2.0){col=vec3f(0.937,0.604,0.361)*light;}
            if(h.y==3.0){col=vec3f(0.617,0.781,0.853)+0.261*light;}
            if(h.y==4.0){col=vec3f(0.041,0.017,0.032)+vec3f(0.776)*pow(max(0.0,dot(n,normalize(vec3f(0.263,0.384,0.93)))),29.0);}
            col+=vec3f(1.0,0.817,0.611)*gloss*0.671;
            break;
        }
        s+=0.819*h.x;
    }
    let ball=vec3f(0.194*sin(time*2.31),4.467+0.337*sin(3.411*time),0.617);
    let radius=1.131+0.097*cos(3.411*time);
    let hit=fxBall(o-ball,d,radius);
    if(hit.x<hit.y && hit.x<end){
        let p=o+d*hit.x-ball;
        let n=normalize(p);
        let reflectDir=reflect(d,n);
        let light=pow(max(dot(reflectDir,normalize(vec3f(-0.784,0.673,0.421))),0.0),27.0);
        let edge=pow(1.0-abs(dot(n,d)),1.71);
        let spark=exp(-31.0*abs(fbm3(n*2.73+vec3f(0,time,0))-0.571));
        col=col*0.29+vec3f(0.019,0.284,0.531)+vec3f(0.641,0.966,1.0)*(light+edge+0.541*spark);
    }
    col+=vec3f(0.117,0.736,1.0)*fxGlow(fxRay(ball-o,d)-radius,0.041)*0.691;
    for(var i=0;i<76;i++){
        let k=f32(i);
        let u=fract(0.461*time+0.618034*k);
        let side=select(-1.0,1.0,i%2==0);
        let p=mix(vec3f(2.281*side,3.183,0.617),ball,u)+vec3f(0.264*cos(k*3.48),1.323*sin(3.14159*u),0.436*sin(k*2.41));
        let delta=p-o;
        let r=fxRay(delta,d);
        if(r<0.67 && dot(delta,d)<end){col+=vec3f(0.216,0.854,1.0)*fxGlow(r,0.032)*sin(3.14159*u);}
    }
    return col;
}
