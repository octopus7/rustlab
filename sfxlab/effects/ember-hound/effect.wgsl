// Opposite feet land out of phase. The chest rises slightly before the
// hips, keeping the stride readable from a side or a three-quarter view.
fn run(t:f32)->f32 {return t*8.63;}

fn paw(side:f32,front:f32,t:f32) -> vec3f {
    let a=run(t)+1.57*side+2.37*front;
    let lift=pow(max(0.0,sin(a)),1.27);
    return vec3f(0.143*front+0.102*cos(a)+0.023,0.021+0.113*lift,0.054*side);
}

fn bounce(t:f32)->f32 {
    return 0.271+0.033*sin(run(t)*2.0-0.62);
}

fn hound(p:vec3f,t:f32)->vec2f {
    let h=bounce(t);
    let q=p-vec3f(0,h,0);
    let body=length((q-vec3f(-0.012,0,0))*vec3f(0.46,1.09,1.34))-0.089;
    let neck=fxRod(q,vec3f(0.123,0.018,0),vec3f(0.204,0.118,0))-0.073;
    let head=q-vec3f(0.218,0.13+0.014*sin(run(t)),0);
    let cheek=length(head*vec3f(0.9,1.0,1.04))-0.074;
    let muzzle=fxRod(head,vec3f(0.034,-0.006,0),vec3f(0.126,0.013,0))-0.037;
    let chin=fxRod(head,vec3f(0.016,-0.051,0),vec3f(0.112,-0.065,0))-0.018;
    let u=clamp((head.y-0.029)/0.105,0.0,1.0);
    let ear=fxRod(vec3f(abs(head.z),head.y,head.x),
        vec3f(0.041,0.032,-0.023),vec3f(0.067,0.128,-0.071))-0.039*(1.0-u)-0.002;
    let eye=length(vec3f(head.x-0.046,head.y-0.027,abs(head.z)-0.052)*vec3f(0.77,1.21,1.0))-0.013;
    let torso=min(min(body,neck),min(cheek,min(muzzle,chin)));
    var hit=vec2f(min(torso,ear*0.74),0);
    if eye<hit.x {hit=vec2f(eye,1);}
    for(var k=0;k<4;k++){
        let front=select(-1.0,1.0,k<2);
        let side=select(-1.0,1.0,k%2==0);
        let base=vec3f(0.135*front,h-0.01,side*0.043);
        let toe=paw(side,front,t);
        let knee=mix(base,toe,0.56)+vec3f(-0.057*front,0.008,0);
        let muscle=length((p-base)*vec3f(1,0.81,1.42))-0.064;
        let thigh=fxRod(p,base,knee)-0.038;
        let shin=fxRod(p,knee,toe)-0.019;
        let pad=length((p-toe-vec3f(0.017,0,0))*vec3f(0.72,1.32,1.0))-0.029;
        let limb=min(min(muscle,thigh),min(shin,pad));
        if limb<hit.x {hit=vec2f(limb,select(0.0,2.0,pad<=limb));}
    }
    let collar=length(vec2f(length(vec2f(q.z,(q.x-q.y-0.095)*0.707))-0.073,
                            (q.x+q.y-0.269)*0.707))-0.014;
    if collar<hit.x {hit=vec2f(collar,3.0);}
    let nose=length((head-vec3f(0.147,0.024,0))*vec3f(1.0,1.0,0.76))-0.021;
    if nose<hit.x {hit=vec2f(nose,4.0);}
    return hit;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let tilt=fxRotate(-0.169+0.14*sin(time*2.32));
    let a=tilt*ro.xz;
    let b=tilt*rd.xz;
    let o=vec3f(a.x,ro.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let amber=vec3f(1.0,0.53,0.051);
    let red=vec3f(1.0,0.097,0.012);
    let span=boxRange(o,d,vec3f(-0.34,0,-0.15),vec3f(0.409,0.603,0.15));
    var col=fxFloor(ro,rd,red*0.23,0.338);
    let floorT=fxPlane(o,d,vec3f(0,1,0),0.0);
    if floorT>0.0 {
        let q=(o+floorT*d).xz;
        for(var k=0;k<4;k++){
            let front=select(-1.0,1.0,k<2);
            let side=select(-1.0,1.0,k%2==0);
            let foot=paw(side,front,time);
            let dv=(q-foot.xz)*vec2f(0.68,1.0);
            col+=red*0.7*exp(-dot(dv,dv)*253.0-16.0*foot.y);
        }
    }
    var t=span.x;
    var limit=9.0;
    for(var j=0;j<84 && t<span.y;j++){
        let p=o+d*t;
        let g=hound(p,time);
        if g.x<0.00049 {
            limit=t;
            let e=vec2f(0.00056,-0.00056);
            let n=normalize(e.xyy*hound(p+e.xyy,time).x+e.yxy*hound(p+e.yxy,time).x
                           +e.xxx*hound(p+e.xxx,time).x+e.yyx*hound(p+e.yyx,time).x);
            let rim=pow(1.0-clamp(-dot(d,n),0.0,1.0),2.0);
            let uvw=p-vec3f(0,bounce(time),0);
            let cracks=abs(fbm3(uvw*14.3)-0.46);
            let coal=vec3f(0.137,0.118,0.149)*(0.81+0.48*n.y+0.41*noise3(uvw*119.0));
            col=coal+red*(0.063+0.93*rim)+red*fxGlow(cracks,0.019)*0.76;
            if g.y>0.5 {col=vec3f(1.56,1.33,0.42);}
            if g.y>1.5 {col=red*(0.63+0.24*n.y)+amber*(0.28+0.77*rim+0.36*max(0.0,n.y));}
            if g.y>2.5 {col=fxBrass(n,d,vec3f(1,0.62,0.21));}
            if g.y>3.5 {col=fxBrass(n,d,vec3f(0.21,0.09,0.073));}
            break;
        }
        t+=g.x*0.88;
    }
    let gas=boxRange(o,d,vec3f(-0.45,0.038,-0.182),vec3f(0.222,0.651,0.172));
    let len=min(gas.y,limit)-gas.x;
    if len>0.0 {
        var light=vec3f(0);
        var trans=1.0;
        let ds=len/73.0;
        for(var j=0;j<73;j++){
            let p=o+(gas.x+(f32(j)+0.5)*ds)*d;
            let h=p.y-bounce(time);
            let slope=smoothstep(-0.139,0.148,p.x);
            let flow=vec3f(p.x+time*0.94,h-time*0.37,p.z)*vec3f(8.3,17.0,19.0);
            let noise=fbm3(flow)-0.5;
            let curl=noise3(flow*2.67+vec3f(2.3*noise))-0.5;
            let tailY=0.056+0.081*sin(-13.8*p.x-2.36+0.46*sin(run(time)));
            let tail=0.067-length(vec2f(h-tailY,p.z))-(0.14+p.x)*0.018;
            let mane=0.092-length(vec2f(h-0.092-0.068*slope,p.z));
            let field=mix(tail,mane,smoothstep(-0.204,-0.042,p.x))+0.172*noise+0.077*curl;
            let size=smoothstep(-0.448,-0.31,p.x)*(1.0-smoothstep(0.039,0.173,p.x));
            let heat=smoothstep(-0.011,0.069,field);
            let density=heat*size;
            let opacity=1.0-exp(-density*ds*29.0);
            light+=trans*opacity*mix(red*1.32,amber*1.67,heat*heat);
            trans*=1.0-opacity;
        }
        col=col*trans+light;
    }
    for(var k=0;k<83;k++){
        let f=f32(k);
        let age=fract(1.42*time+f*0.61803);
        let foot=paw(select(-1.0,1.0,k%2==0),select(-1.0,1.0,k%4<2),time-age*0.46);
        let seed=hash21(vec2f(f,1.71));
        let q=foot+vec3f(-0.41*age,0.34*age*(1.0-age)*seed,(seed-0.5)*0.13);
        let dash=fxTrail(o,d,q,q-vec3f(-0.023,0.006,0));
        if dash.z<limit && dash.x<0.031 {
            col+=amber*fxGlow(dash.x,0.0029)*(1.0-dash.y)*(1.0-age)*(1.0-smoothstep(0.31,0.46,-q.x));
        }
    }
    for(var k=-1;k<=1;k+=2) {
        let point=vec3f(0.269,bounce(time)+0.155+0.014*sin(run(time)),0.064*f32(k))-o;
        if dot(point,d)<limit+0.014 {col+=amber*fxStar(point,d,0.0045);}
    }
    return col;
}
