fn hand(side:f32,t:f32)->vec3f{
    let a=1.49*sin(t*1.93+side*1.56);
    return vec3f(side*(0.146+0.137*cos(a)),0.453+0.207*sin(a),0.085*cos(2.19*t+side));
}

fn dancer(p:vec3f,t:f32)->vec2f{
    let q=vec3f(abs(p.x),p.y,p.z);
    let h=q-vec3f(0,0.546,0.024);
    let mask=length(h*vec3f(1.12,0.90,1.13))-0.063;
    let gem=length((h-vec3f(0.022,0.006,0.049))*vec3f(1.22,0.61,1.0))-0.009;
    let w=clamp((p.y-0.328)/0.136,0.0,1.0);
    let bust=length((p-vec3f(0,0.437,0))*vec3f(0.97,1.55,1.14))-0.068;
    let corset=min(bust,max(length(p.xz)-0.039-0.018*w,abs(p.y-0.384)-0.054));
    let neck=fxRod(p,vec3f(0,0.449,0),vec3f(0,0.509,0.009))-0.019;
    let belt=length(vec2f(length(p.xz)-0.041,abs(p.y-0.353)-0.017))-0.009;
    let tiara=0.65*(abs(h.x-0.024)+abs(h.z-0.027)+0.46*abs(h.y-0.051)-0.029);
    let spike=length(vec3f(h.x,0.46*(h.y-0.077),h.z-0.019))-0.019;
    let band=length(vec2f(length(h.xz)-0.049,h.y-0.032))-0.007;
    let shoulder=fxRod(q,vec3f(0.03,0.454,0),vec3f(0.086,0.445,0))-0.027;
    let cloth=min(min(neck,shoulder),corset);
    let gemClip=length((q-vec3f(0.083,0.456,0))*vec3f(0.89,1.27,1.0))-0.031;
    let gold=min(min(tiara,band),min(belt,min(gemClip,spike)));
    var hit=vec2f(min(cloth,mask),0.0);
    if gold<hit.x {hit=vec2f(gold,1.0);}
    if gem<hit.x {hit=vec2f(gem,2.0);}
    for(var j=-1;j<=1;j+=2){
        let side=f32(j);
        let wrist=hand(side,t);
        let start=vec3f(side*0.084,0.445,0);
        let elbow=mix(start,wrist,0.49)+vec3f(side*0.037,-0.011,-0.043);
        let arm=fxRod(p,start,elbow)-0.019;
        let forearm=fxRod(p,elbow,wrist)-0.013;
        let orb=length(p-wrist)-0.024;
        if min(arm,forearm)<hit.x {hit=vec2f(min(arm,forearm),0.0);}
        if orb<hit.x {hit=vec2f(orb,2.0);}
    }
    return hit;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let yaw=fxRotate(time*1.61-2.76);
    let org=yaw*ro.xz;
    let ray=yaw*rd.xz;
    let o=vec3f(org.x,ro.y,org.y);
    let d=vec3f(ray.x,rd.y,ray.y);
    let red=vec3f(1,0.105,0.017);
    let gold=vec3f(1,0.613,0.128);
    let violet=vec3f(0.283,0.127,0.339);
    let domain=boxRange(o,d,vec3f(-0.329,0.192,-0.145),vec3f(0.329,0.708,0.142));
    var t=domain.x;
    var depth=8.0;
    var col=fxFloor(ro,rd,red*0.31,0.358);
    for(var i=0;i<81 && t<domain.y;i++){
        let p=o+t*d;
        let h=dancer(p,time);
        if h.x<0.00049 {
            depth=t;
            let e=vec2f(0.00057,-0.00057);
            let n=normalize(e.xyy*dancer(p+e.xyy,time).x+e.yxy*dancer(p+e.yxy,time).x
                           +e.xxx*dancer(p+e.xxx,time).x+e.yyx*dancer(p+e.yyx,time).x);
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let copper=mix(violet,vec3f(0.47,0.078,0.047),smoothstep(0.31,0.61,p.y));
            col=fxBrass(n,d,copper)+red*0.61*rim;
            if h.y>0.5 {col=fxBrass(n,d,gold)+gold*0.41;}
            if h.y>1.5 {col=vec3f(1.73,1.24,0.52);}
            break;
        }
        t+=h.x*0.87;
    }
    let smoke=boxRange(o,d,vec3f(-0.402,0,-0.402),vec3f(0.402,0.37,0.402));
    let len=min(depth,smoke.y)-smoke.x;
    if len>0.0 {
        let count=ceil(len/0.0056);
        let ds=len/count;
        var trans=1.0;
        var light=vec3f(0);
        for(var i=0;i<i32(count);i++){
            let p=o+d*(smoke.x+(f32(i)+0.5)*ds);
            let v=clamp((0.341-p.y)/0.339,0.0,1.0);
            let q=fxRotate(1.73*v)*p.xz;
            let stream=vec3f(q,p.y+time*0.153);
            let noise=fbm3(stream*vec3f(15.1,15.1,9.7))-0.5;
            let angle=atan2(q.y,q.x);
            let scallop=sin(angle*7.0+v*2.19+1.29*noise);
            let ring=0.039+v*v*0.271+v*(0.031*scallop+0.103*noise);
            let fog=abs(length(q)-ring);
            let rim=exp(-610.0*fog*fog);
            let folds=0.5+0.5*cos(26.0*angle+v*7.4+noise*6.3);
            let flame=smoothstep(0.34,0.97,v+0.37*noise+0.18*scallop);
            let taper=(1.0-smoothstep(0.336,0.362,p.y))*smoothstep(0.0,0.051,p.y);
            let gas=25.0*rim*taper*(0.71+0.33*folds+noise);
            let a=1.0-exp(-ds*gas);
            let c=mix(violet*(0.88+noise*0.91)+gold*0.17*pow(folds,2.3),red+gold*folds,flame);
            light+=trans*a*c;
            trans*=1.0-a;
        }
        col=col*trans+light;
    }
    for(var side=-1;side<=1;side+=2){
        let palm=hand(f32(side),time)-o;
        if dot(palm,d)<depth+0.037 {col+=gold*fxStar(palm,d,0.0091);}
        var prev=hand(f32(side),time);
        var trail=vec3f(0);
        for(var j=1;j<=49;j++){
            let u=f32(j)/49.0;
            let past=time-0.81*u;
            let h=hand(f32(side),past);
            let q=fxRotate(1.61*(time-past))*h.xz;
            let next=vec3f(q.x,h.y-0.061*u,q.y);
            let span=fxTrail(o,d,prev,next);
            if span.z<depth && span.x<0.086 {
                let glow=fxGlow(span.x,0.0089*(1.0-u)+0.0013);
                trail=max(trail,mix(gold,red,u)*glow*(1.0-u));
            }
            prev=next;
        }
        col+=trail;
    }
    for(var j=0;j<118;j++){
        let f=f32(j);
        let age=fract(f*0.618+time*0.51);
        let pitch=f*2.71+2.17*age;
        let u=1.0-age;
        let q=fxPolar(pitch)*(0.083+0.271*u*u+0.022*sin(7.0*pitch-11.4*u));
        let v=vec3f(q.x,0.346*age+0.012,q.y)-o;
        if dot(v,d)<depth {
            let seed=hash21(vec2f(f,2.19));
            col+=gold*fxGlow(fxRay(v,d),0.0016+0.002*seed)*sin(3.14*age);
        }
    }
    return col;
}
