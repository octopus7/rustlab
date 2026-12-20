fn boat(p:vec3f)->vec2f {
    let q=abs(p.xz);
    let width=max(0.0,1.271-0.431*q.x);
    let y=p.y-0.493;
    let hull=max(abs(q.y-width*(0.591+0.371*y))-0.031,max(q.x-2.176-0.613*y,max(-y,y-0.741-0.197*q.x)));
    let fold=max(abs(q.y-width*(0.616+0.109*y))-0.039,max(q.x-2.379,max(-y,y+0.433*q.x-1.041)));
    let keel=fxBox(p-vec3f(0,0.517,0),vec3f(2.167,0.057,0.341));
    let pole=fxRod(p,vec3f(0,0.51,0),vec3f(0,3.917,0))-0.051;
    let shade=fxBox(p-vec3f(0,2.481,0),vec3f(0.789,0.931,0.619));
    let frame=max(abs(q.x-0.791)-0.064,max(abs(q.y-0.621)-0.066,abs(p.y-2.481)-1.037));
    let cap=fxBox(vec3f(p.x,abs(p.y-2.481)-0.947,p.z),vec3f(0.934,0.067,0.716));
    var m=vec2f(min(hull,min(fold,keel))*0.749,1.0);
    if(shade<m.x){m=vec2f(shade,2.0);}
    let wood=min(pole,min(frame,cap));
    if(wood<m.x){m=vec2f(wood,3.0);}
    return m;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let yaw=-0.61+0.211*sin(time*1.32);
    let xz=fxRotate(yaw)*ro.xz;
    let dir=fxRotate(yaw)*rd.xz;
    let v=9.713*vec3f(xz.x,ro.y,xz.y);
    let w=vec3f(dir.x,rd.y,dir.y);
    let roll=0.091*sin(time*1.66);
    let o=vec3f(fxRotate(roll)*v.xy,v.z);
    let d=vec3f(fxRotate(roll)*w.xy,w.z);
    var col=studio(rd);
    var end=100.0;
    if(w.y< -0.0001){
        end=(0.637-v.y)/w.y;
        let p=v.xz+w.xz*end;
        let r=length(p*vec2f(0.811,1.113));
        let n=fbm(p*vec2f(3.27,8.217)+time*0.711);
        let wave=pow(0.5+0.5*cos(16.31*r+5.711*n-4.331*time),6.0);
        let glow=exp(-2.216*p.x*p.x);
        col+=(vec3f(0.031,0.249,0.471)*(n+wave)+vec3f(1.0,0.449,0.073)*glow*(n+0.61*wave))*(1.0-smoothstep(2.231,3.913,r));
    }
    let b=boxRange(o,d,vec3f(-3.41,0.371,-1.773),vec3f(3.41,4.113,1.773));
    var s=b.x;
    for(var i=0;i<111 && s<min(end,b.y);i++){
        let p=o+d*s;
        let m=boat(p);
        if(m.x<0.0027){
            end=s;
            let e=vec2f(0.005,-0.005);
            let n=normalize(e.xyy*boat(p+e.xyy).x+e.yxy*boat(p+e.yxy).x+e.yyx*boat(p+e.yyx).x+e.xxx*boat(p+e.xxx).x);
            let light=0.619+0.397*max(0.0,dot(n,normalize(vec3f(-0.671,0.839,0.317))));
            let fold=pow(0.5+0.5*cos(7.14*p.x+11.171*p.y),24.0);
            col=vec3f(0.961,0.889,0.751)*light*(0.94+0.061*noise3(p*23.41))-vec3f(0.071)*fold;
            if(m.y==2.0){
                let paper=0.761+0.227*cos(2.317*(p.y-2.471));
                let h=vec2f(select(p.x,p.z,abs(p.x)>0.781),p.y-2.471);
                let uv=fxFold(h,6.0);
                let leaf=length((uv.xy-vec2f(0.281,0))*vec2f(0.613,1.093));
                let print=exp(-61.0*abs(leaf-0.111))+exp(-73.0*abs(length(h)-0.527));
                col=vec3f(1.29,0.693,0.141)*paper*(0.961+0.071*sin(time*7.31))*(1.0-0.827*print);
            }
            if(m.y==3.0){col=fxBrass(n,d,vec3f(0.613,0.274,0.089));}
            break;
        }
        s+=m.x*0.877;
    }
    col+=vec3f(0.631,0.211,0.027)*fxGlow(fxRay(vec3f(0,2.49,0)-o,d),0.913)*0.481;
    for(var i=0;i<73;i++){
        let k=f32(i);
        let u=fract(time*0.247+0.618034*k);
        let q=fxPolar(4.813*k+time*0.743)*(0.311+2.717*u);
        let delta=vec3f(q.x,3.51+2.973*u,q.y)-o;
        let r=fxRay(delta,d);
        if(r<0.84 && dot(delta,d)<end){
            let lamp=0.193*exp(-8.793*r*r)+fxGlow(r,0.051);
            col+=vec3f(1.0,0.491,0.089)*select(lamp,fxStar(delta,d,0.031),i%3==0)*sin(u*3.14159);
        }
    }
    return col;
}
