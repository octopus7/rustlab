fn hex(q:vec2f)->f32 {
    let p=abs(q);
    return max(p.x,0.5*p.x+0.8660254*p.y);
}
fn crest(p:vec3f,t:f32)->vec2f {
    let r=hex(p.xy);
    let z=p.z+0.127*r*r;
    let slab=max(r-2.464,abs(z)-0.123);
    let gold=max(abs(r-2.464)-0.099,abs(z)-0.177);
    let inner=max(abs(r-2.123)-0.041,abs(z)-0.151);
    let core=(abs(p.x)+abs(p.y)+0.731*abs(p.z)-0.627)*0.646;
    var hit=vec2f(slab*0.747,1.0);
    if(min(gold,inner)*0.719<hit.x){hit=vec2f(min(gold,inner)*0.719,2.0);}
    if(core<hit.x){hit=vec2f(core,3.0);}
    let q=fxFold(fxRotate(0.523599)*p.xy,6.0);
    let point=vec3f(q.x,abs(q.y),abs(z));
    let a=fxRod(point,vec3f(0,0,0.163),vec3f(2.22,0,0.163))-0.063;
    let b=fxRod(point,vec3f(1.131,0,0.163),vec3f(1.741,0.517,0.163))-0.059;
    let c=fxRod(point,vec3f(1.661,0,0.163),vec3f(2.011,0.326,0.163))-0.041;
    let d=fxRod(point,vec3f(0.747,0,0.163),vec3f(1.149,0.537,0.163))-0.044;
    let mark=min(min(a,b),min(c,d))*0.671;
    if(mark<hit.x){hit=vec2f(mark,4.0);}
    let orb=fxFold(fxRotate(t*0.681)*p.xy,6.0);
    let gem=(abs(orb.x-3.23)+0.617*abs(orb.y)+abs(p.z+0.391)-0.271)*0.591;
    if(gem<hit.x){hit=vec2f(gem,3.0);}
    return hit;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let xz=fxRotate(0.707+0.447*cos(1.714*time))*ro.xz;
    let ray=fxRotate(0.707+0.447*cos(1.714*time))*rd.xz;
    let h=3.739+0.131*sin(2.391*time);
    let spin=0.181*sin(0.894*time);
    let o=vec3f(fxRotate(spin)*vec2f(xz.x*11.174,ro.y*11.174-h),xz.y*11.174);
    let d=vec3f(fxRotate(spin)*vec2f(ray.x,rd.y),ray.y);
    var col=fxFloor(ro*11.174,rd,vec3f(0.039,0.104,0.293),2.746);
    let box=boxRange(o,d,vec3f(-3.841,-3.841,-1.413),vec3f(3.841,3.841,1.031));
    var s=box.x;
    var end=100.0;
    for(var i=0;i<131 && s<box.y;i++){
        let p=o+d*s;
        let hit=crest(p,time);
        if(hit.x<0.0027){
            end=s;
            let e=vec2f(0.004,-0.004);
            let n=normalize(e.xyy*crest(p+e.xyy,time).x+e.yxy*crest(p+e.yxy,time).x+
                e.yyx*crest(p+e.yyx,time).x+e.xxx*crest(p+e.xxx,time).x);
            let r=length(p.xy);
            let rim=pow(clamp(1.0+dot(n,d),0.0,1.0),1.971);
            let grain=fbm3(p*3.791);
            let veins=exp(-37.0*abs(grain-0.614));
            let pulse=pow(0.5+0.5*cos(4.317*r-4.814*time),6.0);
            col=vec3f(0.017,0.157,0.411)*(0.61+grain)+vec3f(0.081,0.547,0.894)*(0.411*pulse+0.37*veins+rim);
            if(hit.y==2.0){col=fxBrass(n,d,vec3f(0.934,0.683,0.239));}
            if(hit.y==3.0){col=fxBrass(n,d,vec3f(0.437,0.233,0.967))+vec3f(0.191,0.096,0.291);}
            if(hit.y==4.0){col=fxBrass(n,d,vec3f(0.571,0.791,0.943))+vec3f(0.394,0.696,1.0)*(0.431+0.541*pulse);}
            break;
        }
        s+=hit.x*0.891;
    }
    let hub=vec3f(0,0,select(-0.843,0.843,o.z>0.0));
    let flash=0.61+0.317*sin(4.814*time);
    col+=vec3f(0.771,0.471,1.0)*fxStar(hub-o,d,0.051)*flash;
    let launch=fract(time*0.614);
    let depth=fxPlane(o,d,vec3f(0,0,1),0.19+0.621*launch);
    if(depth>0.0 && depth<end){
        let p=o+d*depth;
        let delta=hex(p.xy)-launch*3.23;
        col+=vec3f(0.229,0.716,0.977)*fxGlow(delta,0.024)*sin(3.14159*launch);
    }
    for(var j=0;j<6;j++){
        let a=1.047198*f32(j)-0.681*time;
        let p=vec3f(3.23*fxPolar(a),-0.391);
        let delta=p-o;
        let r=fxRay(delta,d);
        col+=vec3f(0.497,0.227,1.0)*fxGlow(r,0.264)*0.531;
        col+=vec3f(0.717,0.873,1.0)*fxStar(delta,d,0.036);
        for(var i=0;i<13;i++){
            let k=f32(i);
            let u=fract(0.793*time+0.618034*k);
            let pos=vec3f((3.23+0.141*sin(k*31.13))*fxPolar(a+0.731*u),p.z+0.131*sin(k*14.137));
            let q=pos-o;
            if(dot(q,d)<end){
                col+=vec3f(0.414,0.631,1.0)*fxGlow(fxRay(q,d),0.023)*(1.0-u);
            }
        }
    }
    return col;
}
