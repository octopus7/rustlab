fn spindle(p:vec3f,a:vec3f,b:vec3f,ra:f32,rb:f32)->f32 {
    let u=b-a;
    let h=clamp(dot(p-a,u)/dot(u,u),0.0,1.0);
    return length(p-a-u*h)-mix(ra,rb,h);
}
fn join(a:f32,b:f32,k:f32)->f32 {
    let h=clamp(0.5+0.5*(b-a)/k,0.0,1.0);
    return mix(b,a,h)-k*h*(1.0-h);
}
fn hand(t:f32)->vec3f {
    return vec3f(2.34,4.18+0.547*sin(t*1.72),0.46*cos(1.72*t));
}
fn figure(p:vec3f,t:f32)->vec2f {
    let foot=vec3f(0,0.14,0.16);
    let ankle=vec3f(-0.05,0.49,-0.051);
    let knee=vec3f(-0.026,1.72,0.063);
    let hip=vec3f(-0.07,3.02,0);
    let back=vec3f(-1.29,2.724+0.34*sin(t*1.72),-0.31);
    let toe=vec3f(-2.63,2.923+0.729*sin(t*1.72),-0.478);
    let calf=mix(ankle,knee,0.62)+vec3f(-0.027,0,-0.018);
    let shin=join(spindle(p,ankle,calf,0.078,0.162),spindle(p,calf,knee,0.162,0.122),0.068);
    let leg=join(shin,spindle(p,knee,hip,0.117,0.279),0.061);
    let free=join(spindle(p,hip,back,0.248,0.139),spindle(p,back,toe,0.135,0.067),0.087);
    var d=min(leg,free);
    let waist=vec3f(0.13,3.596,0.115);
    let chest=vec3f(0.378,4.41,0.18);
    d=min(d,spindle(p,hip,waist,0.361,0.216));
    d=join(d,spindle(p,waist,chest,0.201,0.359),0.142);
    let neck=vec3f(0.451,4.87,0.23);
    d=join(d,spindle(p,chest,neck,0.195,0.128),0.172);
    let head=vec3f(0.536,5.163,0.271);
    let skull=(length((p-head)*vec3f(1.14,0.884,1.0))-0.364)*0.88;
    d=join(d,skull,0.093);
    let armL=vec3f(-0.092,4.45,0.084);
    let armR=vec3f(0.776,4.381,0.173);
    let elbow=vec3f(1.514,4.193+0.301*sin(t*1.72),0.272);
    let high=vec3f(-0.527,5.269,-0.06);
    d=join(d,spindle(p,armL,armR,0.122,0.155),0.207);
    d=join(d,join(spindle(p,armR,elbow,0.143,0.095),spindle(p,elbow,hand(t),0.109,0.044),0.053),0.09);
    d=join(d,join(spindle(p,armL,high,0.137,0.101),spindle(p,high,vec3f(-0.092,6.057,0.191),0.103,0.042),0.053),0.086);
    let circlet=length(vec2f(length((p.xz-head.xz)*vec2f(1.13,1))-0.346,p.y-5.32))-0.036;
    let bun=min(circlet,length(p-vec3f(0.331,5.408,-0.034))-0.21);
    let shoe=min(spindle(p,foot,ankle,0.078,0.103),spindle(p,toe,toe+vec3f(-0.262,0.118,0.04),0.098,0.053));
    var hit=vec2f(d,1.0);
    if(min(bun,shoe)<d){hit=vec2f(min(bun,shoe),2.0);}
    let q=p-waist;
    let r=length(q.xz);
    let theta=atan2(q.x,q.z+0.0001);
    let flute=cos(theta*13.0+1.58*r);
    let frill=0.091*r*flute+0.11*r*sin(3.0*theta+1.71*t);
    let h=q.y+0.62*(1.0-exp(-2.08*r))-frill;
    let skirt=max(abs(h)-0.063,r-1.551-0.136*flute)*0.412;
    if(skirt<hit.x){hit=vec2f(skirt,select(3.0,2.0,r>1.463+0.136*flute));}
    return hit;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let spin=1.985*time-3.64;
    let xz=fxRotate(spin)*ro.xz;
    let dir=fxRotate(spin)*rd.xz;
    let o=vec3f(xz.x,ro.y,xz.y)*9.47;
    let d=vec3f(dir.x,rd.y,dir.y);
    var col=fxFloor(o,d,vec3f(0.117,0.185,0.337),2.68);
    if(d.y< -0.0001){
        let q=o.xz-d.xz*o.y/d.y;
        let r=length(q);
        let ring=fxGlow(r-2.92,0.025)+0.53*fxGlow(r-2.78,0.031);
        let star=pow(abs(cos(6.0*atan2(q.x,q.y+0.0001))),12.0);
        col+=vec3f(0.131,0.684,1.0)*(ring+star*0.412*exp(-0.39*r*r));
        col+=vec3f(0.336,0.187,0.462)*exp(-0.122*r*r)*noise2(q*7.38);
    }
    let b=boxRange(o,d,vec3f(-3.28,0,-1.84),vec3f(2.61,6.27,1.87));
    var s=b.x;
    var end=99.0;
    for(var i=0;i<127 && s<b.y;i++){
        let p=o+d*s;
        let m=figure(p,time);
        if(m.x<0.0024){
            end=s;
            let e=vec2f(0.003,-0.003);
            let n=normalize(e.xyy*figure(p+e.xyy,time).x+e.yxy*figure(p+e.yxy,time).x+
                e.yyx*figure(p+e.yyx,time).x+e.xxx*figure(p+e.xxx,time).x);
            let r=reflect(d,n);
            let rim=pow(clamp(1.0+dot(d,n),0.0,1.0),1.83);
            let accent=0.5+0.5*sin(4.7*r.y+2.86*r.x+1.31*time);
            let base=mix(vec3f(0.063,0.161,0.488),vec3f(0.378,0.889,1.0),accent);
            let silk=mix(vec3f(0.263,0.119,0.493),vec3f(0.849,0.417,0.94),accent);
            col=select(base,silk,m.y>2.5)+vec3f(0.72,0.891,1.0)*(rim+0.73*exp(-12.0*abs(r.y-0.274)));
            if(m.y==2.0){col=fxBrass(n,d,vec3f(1.0,0.628,0.245));}
            break;
        }
        s+=m.x*0.86;
    }
    for(var i=0;i<113;i++){
        let u=f32(i)/113.0;
        let t=time-u*1.812;
        let point=hand(t);
        let arc=fxRotate(spin-(1.985*t-3.64))*point.xz;
        let jitter=sin(f32(i)*47.61);
        let q=vec3f(arc.x,point.y-2.97*u*u+0.236*jitter*u,arc.y)-o;
        let r=fxRay(q,d);
        if(dot(q,d)<end && r<0.57){
            col+=mix(vec3f(0.58,0.882,1.0),vec3f(1.0,0.411,0.897),u)*fxGlow(r,0.029+0.012*jitter)*(1.0-u)*0.58;
        }
    }
    if(dot(hand(time)-o,d)<end+0.13){col+=vec3f(0.712,0.901,1.0)*fxStar(hand(time)-o,d,0.041);}
    for(var i=0;i<74;i++){
        let k=f32(i);
        let u=fract(time*0.247+0.618034*k);
        let xz=fxPolar(k*4.311+spin-0.47*time)*(2.34+0.87*sin(11.7*k));
        let q=vec3f(xz.x,6.04*u,xz.y)-o;
        let r=fxRay(q,d);
        if(r<0.46 && dot(q,d)<end){col+=vec3f(0.36,0.746,1.0)*sin(3.14159*u)*fxGlow(r,0.023);}
    }
    return col;
}
