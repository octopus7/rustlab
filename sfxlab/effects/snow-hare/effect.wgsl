fn roundJoin(a:f32,b:f32,k:f32)->f32 {
    let f=max(0.0,k-abs(a-b));
    return min(a,b)-f*f/(4.0*k);
}
fn oval(q:vec3f,r:vec3f)->f32 {
    return (length(q/r)-1.0)*min(r.x,min(r.y,r.z));
}
fn rabbit(p:vec3f,t:f32)->vec2f {
    let stride=sin(3.91*t);
    let q=vec3f(p.x,p.y,abs(p.z));
    let head=vec3f(0.967,0.773,0.0);
    let body=oval(p,vec3f(1.412,0.882,0.815));
    let skull=oval(p-head,vec3f(0.843,0.846,0.776));
    let cheek=oval(q-vec3f(1.589,0.524,0.209),vec3f(0.351,0.287,0.277));
    var d=roundJoin(roundJoin(body,skull,0.31),cheek,0.16);
    let knee=vec3f(-0.789,-0.269,0.548);
    let haunch=oval(q-knee,vec3f(0.669,0.662,0.362));
    let hock=vec3f(-1.373-0.373*stride,-0.894+0.263*stride,0.574);
    let hind=fxRod(q,knee,hock)-0.251;
    let foot=oval(q-hock-vec3f(-0.193,-0.139,0),vec3f(0.519,0.179,0.194));
    d=roundJoin(d,roundJoin(haunch,min(hind,foot),0.167),0.112);
    let paw=vec3f(1.263+0.293*stride,-0.861+0.287*stride,0.392);
    let arm=fxRod(q,vec3f(0.447,-0.293,0.386),paw)-0.214;
    d=roundJoin(d,arm,0.167);
    let tail=length(p-vec3f(-1.521,0.434+0.17*stride,0))-0.362;
    d=roundJoin(d,tail,0.089);
    let tilt=0.467+0.146*stride+0.133*sign(p.z);
    let up=fxRotate(-tilt)*(p.xy-vec2f(0.807,1.228));
    let ear=vec3f(up.x,up.y-0.887,q.z-0.323-0.193*up.y);
    let petal=oval(ear,vec3f(0.276,1.218,0.303));
    let pink=length(vec2f(ear.y,ear.z)/vec2f(0.981,0.186))<1.0 && ear.x>0.0;
    let eye=length(q-vec3f(1.481,0.931,0.574))-0.122;
    let nose=oval(p-vec3f(1.928,0.649,0),vec3f(0.084,0.083,0.116));
    var hit=vec2f(d,1.0);
    if(petal<hit.x){hit=vec2f(petal,select(1.0,2.0,pink));}
    if(eye<hit.x){hit=vec2f(eye,3.0);}
    if(nose<hit.x){hit=vec2f(nose,2.0);}
    let collar=fxRotate(-0.641)*(p.xy-vec2f(0.671,0.482));
    let chain=length(vec2f(collar.x,length(vec2f(collar.y,p.z))-0.813))-0.054;
    let charm=length(q-vec3f(0.979,0.111,0.659))-0.153;
    if(min(chain,charm)<hit.x){hit=vec2f(min(chain,charm),4.0);}
    return hit;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let yaw=0.598+0.17*sin(time*1.64);
    let hop=0.5+0.5*sin(3.91*time);
    let turn=0.18*cos(3.91*time)+0.063;
    let xz=fxRotate(-yaw)*ro.xz*9.26;
    let v=fxRotate(-yaw)*rd.xz;
    let h=1.87+1.28*hop;
    let o=vec3f(fxRotate(-turn)*vec2f(xz.x,ro.y*9.26-h),xz.y);
    let d=vec3f(fxRotate(-turn)*vec2f(v.x,rd.y),v.y);
    var col=fxFloor(ro*9.26,rd,vec3f(0.176,0.324,0.556),2.791);
    if(rd.y< -0.0001){
        let q=9.26*(ro.xz-rd.xz*ro.y/rd.y);
        let r=length(q);
        let crack=exp(-43.0*abs(fbm(q*3.91)-0.549));
        let arc=fxGlow(r-0.72-2.44*hop,0.062)*(1.0-hop);
        col+=vec3f(0.387,0.769,1.0)*(0.531*crack*exp(-0.138*r*r)+arc);
    }
    let span=boxRange(o,d,vec3f(-2.73,-1.71,-1.318),vec3f(2.18,3.671,1.318));
    var end=100.0;
    var s=span.x;
    for(var i=0;i<119 && s<span.y;i++){
        let p=o+s*d;
        let m=rabbit(p,time);
        if(m.x<0.0026){
            end=s;
            let e=vec2f(0.004,-0.004);
            let n=normalize(e.xyy*rabbit(p+e.xyy,time).x+e.yxy*rabbit(p+e.yxy,time).x+
                e.yyx*rabbit(p+e.yyx,time).x+e.xxx*rabbit(p+e.xxx,time).x);
            let light=0.388+0.61*max(0.0,dot(n,normalize(vec3f(0.454,0.791,0.436))));
            let rim=pow(clamp(1.0+dot(n,d),0.0,1.0),1.64);
            let snow=noise3(p*41.31);
            let fur=mix(vec3f(0.286,0.514,0.928),vec3f(1.0,1.0,0.982),light)*(0.847+0.131*snow);
            col=select(fur,vec3f(1.0,0.43,0.592)*light,m.y>1.5)+vec3f(0.43,0.79,1.0)*rim;
            if(m.y>3.5){col=fxBrass(n,d,vec3f(1.0,0.624,0.213));} else if(m.y>2.5){
                let gloss=pow(max(0.0,dot(reflect(d,n),normalize(vec3f(0.51,0.61,0.571)))),16.0);
                col=vec3f(0.024,0.041,0.107)+vec3f(1.0)*gloss+vec3f(0.051,0.127,0.238)*rim;
            }
            break;
        }
        s+=m.x*0.79;
    }
    for(var i=0;i<116;i++){
        let k=f32(i);
        let age=fract(time*0.73+0.618034*k);
        let x=-0.76-3.26*age;
        let y=0.36+age*(2.27*hash21(vec2f(k,2.48))-1.32)-1.47*age*age;
        let z=sin(k*63.74)*(0.72+0.72*age);
        let delta=vec3f(x,y,z)-o;
        let r=fxRay(delta,d);
        if(r<1.13 && dot(delta,d)<end){
            let glow=select(fxGlow(r,0.028),fxStar(delta,d,0.034),i%7==0);
            col+=vec3f(0.453,0.82,1.0)*glow*sin(3.14159*age);
        }
    }
    for(var i=0;i<47;i++){
        let k=f32(i);
        let u=fract(0.213*time+0.618034*k);
        let xzSnow=fxPolar(k*4.123+0.42*time)*(1.51+1.52*hash21(vec2f(k,51.31)));
        let w=vec3f(xzSnow.x,5.78*(1.0-u)-h,xzSnow.y)-o;
        let gap=fxRay(w,d);
        if(gap<0.387 && dot(w,d)<end){col+=vec3f(0.441,0.721,0.934)*fxGlow(gap,0.021)*sin(u*3.14159);}
    }
    return col;
}
