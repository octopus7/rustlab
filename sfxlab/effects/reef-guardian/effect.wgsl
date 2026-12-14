fn oval(p:vec3f,r:vec3f)->f32 {
    return (length(p/r)-1.0)*min(r.x,min(r.y,r.z));
}
fn turtle(p:vec3f,t:f32)->vec2f {
    let q=vec3f(p.xy,abs(p.z));
    let body=oval(p,vec3f(2.033,0.791,1.493));
    let r=length(p.xz*vec2f(0.761,1.0));
    let shell=max(oval(p-vec3f(0,0.12,0),vec3f(2.201,1.14,1.726)),0.026-p.y);
    let seam=length(vec2f(r-1.679,p.y-0.047))-0.111;
    let head=oval(p-vec3f(2.124,0.118,0),vec3f(0.793,0.564,0.541));
    let neck=fxRod(p,vec3f(1.43,-0.31,0),vec3f(2.11,0.07,0))-0.397;
    let eye=length(q-vec3f(2.498,0.268,0.434))-0.117;
    let flap=0.58*sin(t*2.391);
    let yz=fxRotate(flap)*(q.yz-vec2f(-0.219,1.108));
    let front=fxRotate(-0.412)*vec2f(q.x-0.962,yz.y-0.867);
    let fore=oval(vec3f(front,yz.x+0.177*front.y*front.y),vec3f(0.379,1.371,0.151))*0.831;
    let back=fxRotate(-0.927)*vec2f(q.x+1.673,q.z-1.137);
    let hind=oval(vec3f(back,q.y+0.431+flap*0.241),vec3f(0.311,0.741,0.161));
    var m=vec2f(min(body,min(head,min(neck,min(fore,hind)))),1.0);
    if(shell<m.x){m=vec2f(shell,2.0);}
    if(seam<m.x){m=vec2f(seam,3.0);}
    if(eye<m.x){m=vec2f(eye,4.0);}
    return m;
}
fn scute(p:vec2f)->f32 {
    let size=vec2f(1,1.73205);
    let a=p-size*round(p/size);
    let b=p-size*(round(p/size-0.5)+0.5);
    let q=abs(select(a,b,dot(a,a)>dot(b,b)));
    return 0.5-max(q.x,dot(q,vec2f(0.5,0.866025)));
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let yaw=-0.587+0.167*cos(1.147*time);
    let xz=fxRotate(yaw)*ro.xz*10.413;
    let dir=fxRotate(yaw)*rd.xz;
    let bank=0.311*sin(1.29*time)+0.372;
    let h=3.463+0.31*cos(2.393*time);
    let o=vec3f(xz.x,fxRotate(-bank)*vec2f(ro.y*10.413-h,xz.y));
    let d=vec3f(dir.x,fxRotate(-bank)*vec2f(rd.y,dir.y));
    var col=fxFloor(ro*10.413,rd,vec3f(0.047,0.232,0.31),2.877);
    if(rd.y< -0.0001){
        let q=10.413*(ro.xz-rd.xz*ro.y/rd.y);
        let ripple=exp(-33.41*abs(fbm(q*3.193+0.379*time)-0.548));
        col+=vec3f(0.151,0.611,0.739)*ripple*exp(-0.122*dot(q,q));
    }
    let b=boxRange(o,d,vec3f(-2.54,-2.47,-3.724),vec3f(3.219,1.917,3.724));
    var s=b.x;
    var end=100.0;
    for(var i=0;i<123 && s<b.y;i++){
        let p=o+d*s;
        let m=turtle(p,time);
        if(m.x<0.0026){
            end=s;
            let e=vec2f(0.005,-0.005);
            let n=normalize(e.xyy*turtle(p+e.xyy,time).x+e.yxy*turtle(p+e.yxy,time).x+
                e.yyx*turtle(p+e.yyx,time).x+e.xxx*turtle(p+e.xxx,time).x);
            let key=0.337+0.69*max(0.0,dot(n,normalize(vec3f(0.521,0.817,0.416))));
            let rim=pow(clamp(1.0+dot(n,d),0.0,1.0),2.31);
            let shine=pow(max(0.0,dot(reflect(d,n),normalize(vec3f(0.41,0.689,0.514)))),16.0);
            let grain=fbm3(p*6.71);
            if(m.y<1.5){
                let tide=mix(vec3f(0.113,0.581,0.473),vec3f(0.741,0.824,0.431),smoothstep(0.386,0.669,grain-0.12*p.y));
                col=tide*key+vec3f(0.153,0.421,0.391)*(rim+shine);
            } else if(m.y<2.5){
                let edge=scute(p.xz*vec2f(1.147,1.391));
                let veins=exp(-39.0*edge);
                let pulse=pow(0.5+0.5*sin(4.319*length(p.xz)-4.271*time),4.0);
                let gold=vec3f(1.0,0.781,0.343);
                col=vec3f(0.017,0.224,0.263)*(key+0.481*grain)+gold*veins*(0.53+0.93*pulse);
                col+=vec3f(0.073,0.824,0.811)*(0.361*pulse+0.721*rim+0.587*exp(-91.0*abs(edge-0.083)));
            } else if(m.y<3.5){
                col=fxBrass(n,d,vec3f(0.919,0.693,0.237));
            } else {col=vec3f(0.009,0.016,0.056)+vec3f(1.0)*shine;}
            break;
        }
        s+=0.877*m.x;
    }
    for(var i=0;i<138;i++){
        let k=f32(i);
        let u=fract(0.43*time+k*0.618034);
        let side=select(-1.0,1.0,i%2==0);
        let wave=0.58*sin(2.391*time-3.414*u);
        let p=vec3f(0.21-3.914*u,-0.437-1.56*sin(wave)+1.031*u+0.394*sin(k*4.31),side*(2.689-0.797*u+0.391*cos(k*6.91)));
        let delta=p-o;
        let r=fxRay(delta,d);
        if(r<0.487 && dot(delta,d)<end){
            let ring=exp(-71.0*abs(r-0.069*hash21(vec2f(k,6.31))));
            col+=vec3f(0.203,0.861,1.0)*(0.63*ring+0.641*fxGlow(r,0.021))*sin(3.14159*u);
        }
    }
    // The guardian projects its chart as a constellation over the scutes.
    let map=array<vec3f,7>(vec3f(-1.62,1.532,0.291),vec3f(-0.991,2.173,0.23),
        vec3f(-0.311,1.981,-0.241),vec3f(0.369,2.36,-0.293),vec3f(0.913,1.793,-0.372),
        vec3f(1.427,1.957,0.197),vec3f(1.862,1.437,0.271));
    var last=map[0];
    for(var i=0;i<7;i++){
        let k=f32(i);
        let p=map[i]+vec3f(0,0.17*sin(2.41*time+k),0.13*cos(k+time));
        let m=fxTrail(o,d,last,p);
        let delta=p-o;
        if(m.z<end && i>0){
            col+=vec3f(0.79,0.636,0.273)*fxGlow(m.x,0.014)*0.681;
        }
        if(dot(delta,d)<end){
            col+=vec3f(1.0,0.776,0.374)*fxStar(delta,d,0.033)*(0.67+0.24*sin(time*3.31+k));
        }
        last=p;
    }
    return col;
}
