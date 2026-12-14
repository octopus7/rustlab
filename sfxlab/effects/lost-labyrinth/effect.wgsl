fn unite(a: vec2f, b: vec2f) -> vec2f {
    return select(a,b,b.x<a.x);
}



fn dial(p: vec3f, time: f32) -> vec2f {
    let r=length(p.xz);
    let slab=max(r-0.346,abs(p.y+0.034)-0.024)-0.004;
    let rim=length(vec2f(r-0.348,p.y+0.019))-0.012;
    let band=length(vec2f(r-0.337,p.y+0.057))-0.008;
    var h=vec2f(slab,1);
    h=unite(h,vec2f(min(rim,band),2));
    let rimFold=fxFold(p.xz,28.0);
    let lock=length(vec3f(rimFold.x-0.352,p.y+0.026,rimFold.y))-0.016;
    h=unite(h,vec2f(lock,3));
    for(var j=0;j<5;j++){
        let id=f32(j);
        let n=3.0+id;
        let radius=0.086+0.057*id;
        let direction=select(-1.0,1.0,j%2==0);
        let speed=direction*(0.26+id*0.041);
        let phase=1.73*id+speed*time;
        let q=fxFold(fxRotate(phase)*p.xz,n);
        let side=abs(q.y)-0.029;
        let segment=fxFold(fxRotate(phase+3.14159/n)*p.xz,n);
        let height=0.044+0.018*cos(time*2.43+segment.z+id*1.79);
        let wall=max(abs(r-radius)-0.009,-side);
        let gate=max(wall,max(p.y-height,-p.y-0.011));
        h=unite(h,vec2f(gate*0.79,4));
        let trim=max(abs(r-radius)-0.011,max(abs(p.y-height)-0.0033,-side));
        h=unite(h,vec2f(trim*0.77,2));
        let joint=fxFold(fxRotate(phase+1.41/n)*p.xz,n);
        let cross0=max(abs(joint.y)-0.009,abs(joint.x-radius+0.024)-0.022);
        h=unite(h,vec2f(max(cross0,max(p.y-height+0.021,-p.y-0.011)),4));
    }
    // A tapered, faceted keystone hangs beneath the board.
    let q=fxFold(p.xz,7.0);
    let tip=max(q.x-0.138-0.68*p.y,p.y+0.049);
    h=unite(h,vec2f(tip*0.74,4));
    let core=length(p-vec3f(0,0.091+0.024*cos(3.91*time),0))-0.052;
    return unite(h,vec2f(core,5));
}

fn maze(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let tilt=0.722+0.206*cos(time*1.03);
    let yaw=0.41*sin(time*0.81);
    let front=vec3f(sin(yaw),0,cos(yaw));
    let up=vec3f(0,1,0);
    let basis=mat3x3f(cross(up,front),up*cos(tilt)+front*sin(tilt),front*cos(tilt)-up*sin(tilt));
    let o=(ro-vec3f(0,0.331+0.018*cos(time*2.49),0))*basis;
    let d=rd*basis;
    let gold=vec3f(1.01,0.489,0.143);
    let cyan=vec3f(0.103,0.81,1.091);
    let violet=vec3f(0.349,0.092,0.931);
    var color=fxFloor(ro,rd,violet*0.21,0.317);
    let span=fxBall(o,d,0.411);
    var t=span.x;
    var depth=9.0;
    for(var k=0;k<154 && t<span.y;k++){
        let p=o+t*d;
        let h=dial(p,time);
        if h.x<0.00043 {
            depth=t;
            let e=vec2f(0.00069,-0.00069);
            let n=normalize(e.xyy*dial(p+e.xyy,time).x+e.yyx*dial(p+e.yyx,time).x
                +e.yxy*dial(p+e.yxy,time).x+e.xxx*dial(p+e.xxx,time).x);
            let rim=pow(clamp(1.0+dot(d,n),0,1),2.38);
            let key=max(0.0,dot(n,normalize(vec3f(-0.59,0.72,0.396))));
            let grain=fbm3(p*47.0);
            let radius=length(p.xz);
            color=vec3f(0.073,0.069,0.151)*(0.39+0.97*key+0.26*grain);
            if h.y==1 {
                let lane=fract((radius-0.086)/0.057);
                let pulse=0.5+0.5*cos(46.0*radius+3.91*time);
                color+=violet*(0.31+0.31*pulse)*fxGlow(lane-0.5,0.063);
                if p.y< -0.05 {
                    let v=fxFold(fxRotate(-time*0.51)*p.xz,8.0);
                    let knot=0.51*v.x+0.86*abs(v.y);
                    color+=gold*(fxGlow(knot-0.155,0.0021)+fxGlow(radius-0.307,0.0022));
                    color+=cyan*fxGlow(abs(v.y)+abs(v.x-0.211)-0.043,0.0024);
                }
            }
            if h.y==2 {color=fxBrass(n,d,gold)*(0.64+0.27*grain);}
            if h.y==3 {color=cyan*(0.37+0.67*key+0.48*rim);}
            if h.y==4 {
                color=vec3f(0.137,0.127,0.214)*(0.41+0.761*key);
                color+=violet*0.51*fxGlow(p.y-0.011,0.0019);
            }
            if h.y==5 {
                let pupil=normalize(vec3f(0.21*sin(2.49*time),0.76,0.652));
                let side=normalize(cross(pupil,vec3f(0,0,1)));
                let iris=length(vec2f(dot(n,side)*2.43,dot(n,cross(side,pupil))));
                color=violet*(0.59+0.77*rim+0.61*grain)*smoothstep(0.31,0.46,iris);
                color+=vec3f(1.29,0.39,0.085)*fxGlow(iris-0.421,0.079);
            }
            color+=cyan*0.23*rim;
            break;
        }
        t+=h.x*0.87;
    }
    // Captive sparks race around the corridors and vault moving gates.
    for(var j=0;j<5;j++){
        let id=f32(j);
        let size=0.0575+0.057*id;
        let direction=select(1.0,-1.0,j%2==0);
        let speed=direction*(0.26+id*0.041);
        let n=3.0+id;
        let phase=-1.73*id+speed*time;
        let travel=time*(1.79-0.19*id)+id*1.3;
        var trace=0.0;
        var prev=vec3f(0);
        for(var k=0;k<=23;k++){
            let u=f32(k)/23.0;
            let a=travel-u*1.56;
            let ring=fxPolar(a+phase)*size;
            let jump=pow(0.5+0.5*cos(a*n+1.41),7.0);
            let point=vec3f(ring.x,0.02+0.057*jump,ring.y);
            if k>0 {
                let ray=fxTrail(o,d,prev,point);
                if ray.z<depth {trace=max(trace,fxGlow(ray.x,0.0024)*(1.0-u));}
            } else if dot(point-o,d)<depth {
                color+=cyan*fxStar(point-o,d,0.009);
            }
            prev=point;
        }
        color+=cyan*trace;
    }
    for(var j=0;j<63;j++){
        let id=f32(j);
        let age=fract(time*0.31+0.618*id);
        let ring=fxPolar(id*1.93+age*2.7)*(0.319+0.099*hash21(vec2f(id,0.73)));
        let v=vec3f(ring.x,age*0.26-0.07,ring.y)-o;
        if dot(v,d)<depth {
            color+=mix(violet,cyan,age)*fxGlow(fxRay(v,d),0.0026)*sin(age*3.14159);
        }
    }
    return color;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let e=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(maze(ro,normalize(rd+e),time)+maze(ro,normalize(rd-e),time));
}
