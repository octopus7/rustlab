fn mill(p:vec3f,t:f32)->vec2f {
    let radial=length(p.xy);
    let z=abs(p.z);
    let track=length(vec2f(radial-2.174,z-0.631))-0.112;
    let inner=length(vec2f(radial-1.816,z-0.63))-0.071;
    let hub=max(radial-0.524,z-0.917);
    let boss=length(vec2f(radial,z-0.901))-0.318;
    let q=fxFold(fxRotate(t*1.097)*p.xy,14.0);
    let paddle=fxBox(vec3f(fxRotate(-0.23)*(q.xy-vec2f(2.273,0)),p.z),vec3f(0.476,0.091,0.719));
    let bar=fxBox(vec3f(q.xy-vec2f(1.226,0),z-0.595),vec3f(0.991,0.069,0.051));
    let bolt=length(vec3f(q.x-2.147,q.y,z-0.741))-0.09;
    let rim=min(min(track,inner),min(hub,bolt));
    var hit=vec2f(rim,1.0);
    if(min(bar,paddle)<hit.x){hit=vec2f(min(bar,paddle),2.0);}
    if(boss<hit.x){hit=vec2f(boss,3.0);}
    return hit;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let yaw=-0.67+0.11*sin(1.73*time);
    let xz=fxRotate(yaw)*ro.xz;
    let ray=fxRotate(yaw)*rd.xz;
    let world=vec3f(xz.x,ro.y,xz.y)*10.36;
    let o=world-vec3f(0,3.121,0);
    let d=vec3f(ray.x,rd.y,ray.y);
    var col=fxFloor(world,d,vec3f(0.033,0.173,0.236),3.138);
    if(d.y< -0.0001){
        let p=world.xz-d.xz*world.y/d.y;
        let n=fbm(p*vec2f(2.91,5.914)-0.41*time);
        let r=length(p*vec2f(0.793,1.31));
        let ripple=pow(0.5+0.5*cos(r*12.141+5.217*n-6.37*time),4.0);
        col+=vec3f(0.017,0.673,0.912)*(ripple*0.691+n*0.397)*(1.0-smoothstep(2.221,3.811,r+n*0.37));
    }
    let box=boxRange(o,d,vec3f(-2.921,-2.921,-1.271),vec3f(2.921,2.921,1.271));
    var s=box.x;
    var end=99.0;
    for(var i=0;i<102 && s<box.y;i++){
        let p=o+d*s;
        let h=mill(p,time);
        if(h.x<0.0021){
            end=s;
            let e=vec2f(0.004,-0.004);
            let n=normalize(e.xyy*mill(p+e.xyy,time).x+e.yxy*mill(p+e.yxy,time).x+
                e.yyx*mill(p+e.yyx,time).x+e.xxx*mill(p+e.xxx,time).x);
            let gold=vec3f(0.947,0.643,0.236);
            let steel=vec3f(0.166,0.272,0.343);
            col=fxBrass(n,d,select(gold,steel,h.y>1.5));
            if(h.y>2.5){col=vec3f(0.219,0.762,1.0)+vec3f(0.67,0.848,1.0)*abs(n.y);}
            col+=vec3f(0.014,0.263,0.358)*exp(-abs(p.x-2.121))*max(0.0,n.y);
            break;
        }
        s+=0.84*h.x;
    }
    let spout=boxRange(o,d,vec3f(-1.87,-3.121,-0.931),vec3f(3.76,3.981,0.931));
    let extent=min(spout.y,end)-spout.x;
    if(extent>0.0){
        let count=ceil(extent/0.052);
        let ds=extent/count;
        var sum=vec3f(0);
        var trans=1.0;
        for(var i=0;i<i32(count);i++){
            let p=o+d*(spout.x+ds*(f32(i)+0.5));
            let a=atan2(p.y,p.x+0.00001);
            let phase=vec3f(3.07*a+3.33*time,p.z*5.812,3.6*length(p.xy));
            let n=fbm3(phase);
            let r=length(p.xy);
            let splash=0.441*(n-0.481);
            let geometry=max(abs(r-2.74)-0.294,max(abs(p.z)-0.542,max(a-2.11,-1.611-a)));
            let opacity=(1.0-smoothstep(-0.056,0.097,geometry-splash))*(1.0-smoothstep(1.69,2.1,a));
            let foam=smoothstep(0.497,0.778,n+0.126*sin(23.1*r+6.11*a+3.741*time));
            let dye=mix(vec3f(0.014,0.337,0.741),vec3f(0.84,0.991,1.0),foam);
            let alpha=1.0-exp(-3.391*opacity*ds);
            sum+=trans*dye*alpha;
            trans*=1.0-alpha;
        }
        col=col*trans+sum;
    }
    for(var j=0;j<2;j++){
        let p=vec3f(0.0,0.0,select(-1.176,1.176,j==0));
        let m=fxRay(p-o,d);
        if(dot(p-o,d)<end+0.356){col+=vec3f(0.043,0.759,1.0)*fxGlow(m,0.397);}
    }
    for(var i=0;i<178;i++){
        let k=f32(i);
        let u=fract(0.691*time+0.618034*k);
        let theta=1.93-3.73*u;
        let xy=fxPolar(theta)*(2.731+0.846*sin(3.14159*u)*hash21(vec2f(k,7.24)));
        let p=vec3f(xy,0.812*sin(13.71*k));
        let m=fxTrail(o,d,p,p+vec3f(0.091*fxPolar(theta-1.571),0));
        if(m.z<end && m.x<0.417){
            let tint=select(vec3f(0.411,0.912,1.0),vec3f(1.0,0.63,0.217),i%4==0);
            col+=tint*fxGlow(m.x,0.022)*sin(3.14159*u);
        }
    }
    for(var i=0;i<61;i++){
        let k=f32(i);
        let u=fract(0.496*time+0.618034*k);
        let a=-1.79-2.394*u;
        let xy=fxPolar(a)*(2.51+u*(0.369+0.914*hash21(vec2f(k,53.8))));
        let delta=vec3f(xy,0.716*sin(k*4.611))-o;
        let r=fxRay(delta,d);
        if(r<0.712 && dot(delta,d)<end){
            let glint=select(fxGlow(r,0.027),fxStar(delta,d,0.039),i%8==0);
            col+=vec3f(1.0,0.627,0.173)*glint*sin(3.14159*u);
        }
    }
    return col;
}
