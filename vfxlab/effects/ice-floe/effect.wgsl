fn oval(p:vec3f,r:vec3f)->f32 {
    return (length(p/r)-1.0)*min(r.x,min(r.y,r.z));
}
fn cub(p:vec3f,t:f32)->vec2f {
    let q=vec3f(abs(p.x),p.yz);
    let body=oval(p-vec3f(0,1.179,-0.216),vec3f(1.171,1.349,1.113));
    let rear=oval(q-vec3f(0.936,0.512,0.216),vec3f(0.536,0.573,0.791));
    let paw=oval(q-vec3f(0.943,0.427,0.904),vec3f(0.479,0.436,0.431));
    let arm=fxRod(q,vec3f(0.617,1.749,0.373),vec3f(0.627,0.432,1.131))-0.314;
    let pad=length(q-vec3f(0.627,0.331,1.143))-0.364;
    let head=vec3f(fxRotate(0.129*sin(1.984*t))*(p.xy-vec2f(0,2.567)),p.z-0.191);
    let v=vec3f(abs(head.x),head.yz);
    let skull=oval(head,vec3f(1.249,1.087,1.043));
    let cheek=oval(head-vec3f(0,-0.243,0.904),vec3f(0.611,0.421,0.417));
    let ear=length(v-vec3f(0.886,0.777,0.033))-0.334;
    let earIn=length(v-vec3f(0.886,0.777,0.236))-0.194;
    let eye=length(v-vec3f(0.479,0.089,0.956))-0.101;
    let nose=oval(head-vec3f(0,-0.139,1.317),vec3f(0.227,0.137,0.091));
    let scarf=length(vec2f(length(p.xz)-0.967,p.y-1.864+0.073*p.x))-0.221;
    let end=fxBox(p-vec3f(-0.339,1.447,1.068),vec3f(0.217,0.491,0.137));
    var hit=vec2f(min(min(body,min(rear,paw)),min(min(arm,pad),min(ear,skull))),1.0);
    if(cheek<hit.x){hit=vec2f(cheek,2.0);}
    if(min(eye,nose)<hit.x){hit=vec2f(min(eye,nose),3.0);}
    if(earIn<hit.x){hit=vec2f(earIn,4.0);}
    if(min(scarf,end)<hit.x){hit=vec2f(min(scarf,end),5.0);}
    let axis=fxFold(p.xz,8.0);
    let slab=max(axis.x-2.343+0.178*p.y,abs(p.y+0.481)-0.461);
    if(slab<hit.x){hit=vec2f(slab,6.0);}
    return hit;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let yaw=0.717+0.376*cos(time*1.711);
    let xz=fxRotate(yaw)*ro.xz;
    let ray=fxRotate(yaw)*rd.xz;
    let w=9.317*vec3f(xz.x,ro.y,xz.y);
    let v=vec3f(ray.x,rd.y,ray.y);
    let roll=0.079*sin(time*2.14);
    let o=vec3f(fxRotate(roll)*(w.xy-vec2f(0,1.137+0.143*sin(1.41*time))),w.z);
    let d=vec3f(fxRotate(roll)*v.xy,v.z);
    var col=studio(rd);
    var end=100.0;
    if(v.y< -0.0001){
        end=(0.414-w.y)/v.y;
        let q=w.xz+v.xz*end;
        let r=length(q);
        let n=fbm(q*3.69+time*0.331);
        let ripple=pow(0.5+0.5*sin(13.094*r+4.31*n-4.173*time),6.0);
        col+=vec3f(0.134,0.613,0.811)*(0.137+n*0.33+ripple*n)*(1.0-smoothstep(2.761,4.183,r+0.311*n));
    }
    let box=boxRange(o,d,vec3f(-2.863,-1.013,-2.863),vec3f(2.863,3.921,2.863));
    var s=box.x;
    for(var i=0;i<119 && s<min(box.y,end);i++){
        let p=o+d*s;
        let m=cub(p,time);
        if(m.x<0.0026){
            end=s;
            let e=vec2f(0.004,-0.004);
            let n=normalize(e.xyy*cub(p+e.xyy,time).x+e.yxy*cub(p+e.yxy,time).x+
                e.yyx*cub(p+e.yyx,time).x+e.xxx*cub(p+e.xxx,time).x);
            let light=0.387+0.614*max(0.0,dot(n,normalize(vec3f(-0.37,0.823,0.521))));
            let grain=noise3(p*43.14);
            let shine=pow(max(0.0,dot(reflect(d,n),normalize(vec3f(0.641,0.719,0.743)))),19.0);
            col=mix(vec3f(0.219,0.413,0.717),vec3f(0.961,0.986,1),light)*(0.913+0.137*grain);
            if(m.y==2.0){col=vec3f(0.969,0.831,0.727)*(0.69+0.349*light);}
            if(m.y==3.0){col=vec3f(0.037,0.026,0.059)+0.897*shine;}
            if(m.y==4.0){col=vec3f(0.836,0.401,0.457)*light;}
            if(m.y==5.0){col=mix(vec3f(0.713,0.039,0.134),vec3f(1.0,0.713,0.163),smoothstep(0.47,0.551,sin(p.y*26.473)))*light;}
            if(m.y==6.0){
                let crack=exp(-41.0*abs(fbm3(p*3.417)-0.617));
                col=vec3f(0.064,0.436,0.761)*light+vec3f(0.53,0.919,1.0)*(0.147+0.616*crack+0.392*max(0.0,n.y));
            }
            break;
        }
        s+=m.x*0.779;
    }
    for(var i=0;i<91;i++){
        let k=f32(i);
        let u=fract(time*0.519+hash21(vec2f(k,63.17)));
        let z=1.47+u*(0.863+1.273*hash21(vec2f(k,13.71)));
        let xy=fxPolar(5.481*k+time)*u*1.251;
        let p=vec3f(xy.x,2.181+1.731*u+xy.y,z);
        let delta=p-o;
        let r=fxRay(delta,d);
        if(dot(delta,d)<end){
            let fade=sin(3.14159*u)*(0.61+0.39*sin(time*2.127-3.421*u));
            col+=vec3f(0.591,0.844,1.0)*fade*(select(fxGlow(r,0.021),fxStar(delta,d,0.023),i%7==0)+0.021*exp(-r*r*8.14));
        }
    }
    for(var i=0;i<85;i++){
        let k=f32(i);
        let u=fract(time*0.214+0.618034*k);
        let x=fxPolar(k*3.314+0.37*time)*(1.361+1.717*hash21(vec2f(k,0.843)));
        let delta=vec3f(x.x,5.91*(1.0-u)-0.71,x.y)-o;
        let r=fxRay(delta,d);
        if(dot(delta,d)<end && r<0.461){col+=vec3f(0.537,0.791,1.0)*fxGlow(r,0.021)*sin(u*3.14159);}
    }
    return col;
}
