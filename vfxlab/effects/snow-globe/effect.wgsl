const globe=vec3f(0,3.57,0);
const radius=2.93;
fn fir(p:vec3f,size:f32)->vec2f {
    let q=p/size;
    let r=length(q.xz);
    let shape=max(r-0.13,abs(q.y-0.36)-0.36);
    var hit=vec2f(shape,3.0);
    for(var i=0;i<4;i++){
        let k=f32(i);
        let base=0.345+0.476*k;
        let y=q.y-base;
        let h=max(0.808*r+0.469*y-0.687+0.081*k,-y);
        if(h<hit.x){hit=vec2f(h,select(2.0,1.0,y>0.105));}
    }
    return vec2f(size*hit.x,hit.y);
}
fn scene(p:vec3f)->vec2f {
    let r=length(p.xz);
    let base=max(r-2.52-0.11*cos(p.y*16.0),abs(p.y-0.531)-0.49);
    let trim=min(length(vec2f(r-2.635,p.y-0.177)),length(vec2f(r-2.569,p.y-0.947)))-0.112;
    var hit=vec2f(min(base,trim),select(5.0,6.0,trim<base));
    let snow=max(length(p-globe)-2.89,p.y-1.623+0.063*r*r-0.087*cos(p.x*3.3)*sin(p.z*3.82));
    if(snow<hit.x){hit=vec2f(snow,1.0);}
    let a=fir(p-vec3f(-1.25,1.34,0.46),0.93);
    let b=fir(p-vec3f(-0.55,1.31,-1.21),1.25);
    let c=fir(p-vec3f(1.52,1.32,-0.91),0.713);
    if(a.x<hit.x){hit=a;}
    if(b.x<hit.x){hit=b;}
    if(c.x<hit.x){hit=c;}
    let xz=fxRotate(0.36)*(p.xz-vec2f(0.631,0.39));
    let q=vec3f(xz.x,p.y-1.44,xz.y);
    let wall=max(fxBox(q-vec3f(0,0.79,0),vec3f(0.827,0.83,0.693)),q.y+0.73*abs(q.x)-1.653);
    let roof=fxBox(vec3f(fxRotate(0.641)*(vec2f(abs(q.x),q.y)-vec2f(0.469,1.38)),q.z),vec3f(0.703,0.122,0.831));
    let chimney=fxBox(q-vec3f(0.522,1.64,0.0),vec3f(0.155,0.44,0.14));
    let timber=min(wall,chimney);
    if(timber<hit.x){
        let u=select(q.x,q.z,abs(q.x)>0.821);
        let window=abs(vec2f(abs(u)-0.476,q.y-0.618));
        let lit=all(window<vec2f(0.187,0.22)) && min(window.x,window.y)>0.016;
        hit=vec2f(timber,select(3.0,4.0,lit));
        if(q.z>0.66 && abs(q.x)<0.198 && q.y<0.799){
            hit.y=select(7.0,4.0,length(vec2f(q.x-0.121,q.y-0.442))<0.032);
        }
    }
    if(roof<hit.x){hit=vec2f(roof,select(3.0,1.0,q.y+0.744*abs(q.x)>1.708));}
    return hit;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let o=10.37*ro;
    var col=fxFloor(o,rd,vec3f(0.096,0.185,0.312),2.91);
    let span=boxRange(o,rd,vec3f(-2.86,0,-2.86),vec3f(2.86,5.43,2.86));
    var s=span.x;
    var end=100.0;
    for(var i=0;i<121 && s<span.y;i++){
        let p=o+s*rd;
        let h=scene(p);
        if(h.x<0.0026){
            end=s;
            let e=vec2f(0.004,-0.004);
            let n=normalize(e.xyy*scene(p+e.xyy).x+e.yxy*scene(p+e.yxy).x+e.yyx*scene(p+e.yyx).x+e.xxx*scene(p+e.xxx).x);
            let light=0.48+0.51*max(0.0,dot(n,normalize(vec3f(-0.41,0.84,0.38))));
            let grain=noise3(p*23.17);
            let shine=exp(-1.7*length(p-vec3f(0.43,2.1,1.16)));
            if(h.y<1.5){col=vec3f(0.69,0.864,1.0)*light*(0.79+0.28*grain);}
            else if(h.y<2.5){col=vec3f(0.069,0.394,0.275)*light;}
            else if(h.y<3.5){col=vec3f(0.54,0.241,0.096)*light*(0.863+0.18*sin(p.y*52.1));}
            else if(h.y<4.5){col=vec3f(1.72,0.958,0.327)*(0.93+0.07*sin(time*5.71));}
            else if(h.y>6.5){col=vec3f(0.134,0.203,0.23)*light;}
            else {
                let a=atan2(p.x,p.z+0.00001);
                let cut=abs(abs(p.y-0.543)-0.217*abs(cos(12.0*a+time)));
                let gold=vec3f(0.967,0.631,0.282);
                let tarnish=vec3f(0.153,0.218,0.277);
                col=fxBrass(n,rd,select(tarnish,gold,h.y>5.5 || cut<0.027));
                col+=gold*exp(-58.0*cut)*0.42;
            }
            col+=vec3f(1.0,0.418,0.047)*0.72*shine;
            break;
        }
        s+=0.69*h.x;
    }
    let ball=fxBall(o-globe,rd,radius);
    if(ball.x<ball.y && ball.x<end){
        let p=o+rd*ball.x;
        let n=normalize(p-globe);
        let r=reflect(rd,n);
        let rim=pow(1.0-clamp(-dot(n,rd),0.0,1.0),2.74);
        let lamp=pow(max(0.0,dot(r,normalize(vec3f(-0.73,0.63,0.32)))),49.0);
        let line=exp(-31.0*abs(r.y-0.48))*max(0.0,r.x)*0.3;
        col+=vec3f(0.186,0.536,0.93)*(0.091*(min(end,ball.y)-ball.x)+rim)+vec3f(0.887,0.968,1.0)*(0.89*lamp+line+0.53*rim);
        for(var i=0;i<195;i++){
            let k=f32(i);
            let u=fract(time*(0.127+0.156*hash21(vec2f(k,9.81)))+k*0.618034);
            let a=k*2.71+time*(0.59+0.43*hash21(vec2f(7.5,k)));
            let xz=fxPolar(a)*(2.671*sqrt(hash21(vec2f(k,0.737))));
            let q=globe+vec3f(xz.x,2.861-5.34*u,xz.y);
            let delta=q-o;
            let h=fxRay(delta,rd);
            if(dot(delta,rd)<end && h<0.69){
                let alpha=1.0-smoothstep(2.53,2.89,length(q-globe));
                let size=0.012+0.026*hash21(vec2f(k,8.3));
                col+=vec3f(0.862,0.941,1.0)*alpha*fxGlow(h,size);
            }
        }
    }
    // Thin smoke from the chimney curls behind the front glass.
    for(var i=0;i<16;i++){
        let u=fract(0.41*time+0.0625*f32(i));
        let chimney=vec3f(1.119+0.11*sin(3.57*u+time)+0.332*u,3.518+1.68*u,0.209);
        let v=chimney-o;
        if(dot(v,rd)<end){
            let d=fxRay(v,rd)/(0.061+0.231*u);
            col+=vec3f(0.787,0.856,1.0)*exp(-d*d)*0.141*(1.0-u);
        }
    }
    let edge=abs(fxRay(globe-o,rd)-radius);
    if(dot(globe-o,rd)<end+0.19){
        col+=vec3f(0.224,0.517,0.878)*0.351*fxGlow(edge,0.037);
    }
    return col;
}
