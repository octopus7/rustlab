fn unite(a: vec2f, b: vec2f) -> vec2f {
    return select(a,b,b.x<a.x);
}

fn smoothMin(a: f32, b: f32, k: f32) -> f32 {
    let u=max(k-abs(a-b),0.0)/k;
    return min(a,b)-0.25*u*u*k;
}

fn timepiece(p: vec3f,time: f32)->vec2f {
    let b=p-vec3f(0,0.467,0.031);
    let r=length(b.xy);
    let q=vec3f(abs(p.x),p.y,p.z);
    let caseD=fxBox(p-vec3f(0,0.286,-0.061),vec3f(0.124,0.257,0.021))-0.009;
    let foot=fxBox(p-vec3f(0,0.029,0),vec3f(0.171,0.021,0.103))-0.008;
    let shaft=length(q.xz-vec2f(0.127,0.047));
    let pole=max(shaft-0.019,abs(p.y-0.219)-0.161);
    let stepD=fxBox(p-vec3f(0,0.069,0),vec3f(0.146,0.009,0.088))-0.004;
    var h=vec2f(min(caseD,foot),1);
    h=unite(h,vec2f(min(pole,stepD),2));
    let dial=max(r-0.161,abs(b.z)-0.057);
    h=unite(h,vec2f(dial,3));
    let rim=length(vec2f(r-0.167,abs(b.z)-0.052))-0.015;
    h=unite(h,vec2f(rim,2));
    let crown=fxFold(b.xy,12.0);
    let stud=length(vec3f(crown.x-0.167,crown.y,b.z-0.065))-0.012;
    h=unite(h,vec2f(stud,5));
    let anchor=vec3f(0,0.376,0.013);
    let v=anchor+vec3f(fxPolar(-1.571+0.318*sin(time*4.4))*0.227,0);
    h=unite(h,vec2f(fxRod(p,anchor,v)-0.006,2));
    h=unite(h,vec2f(length(p-v)-0.036,2));
    let a=b-vec3f(0,0,0.068);
    let hand=min(fxRod(a,vec3f(0),vec3f(fxPolar(-time*1.96)*0.124,0))-0.004,
        fxRod(a,vec3f(0),vec3f(fxPolar(-time*0.163+0.912)*0.084,0))-0.007);
    h=unite(h,vec2f(hand,4));
    h=unite(h,vec2f(length(a)-0.019,2));
    return h;
}
fn clockwork(ro: vec3f,rd: vec3f,time: f32)->vec3f {
    let twist=fxRotate(0.56*sin(1.18*time-2.16));
    let a=twist*ro.xz;
    let b=twist*rd.xz;
    let o=vec3f(a.x,ro.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let glow=vec3f(1.37,0.142,0.213);
    let gold=vec3f(1.0,0.588,0.224);
    var color=fxFloor(ro,rd,glow*0.077,0.186);
    let range=fxBall(o-fxCenter,d,0.411);
    var t=range.x;
    var depth=8.0;
    for(var i=0;i<112 && t<range.y;i++){
        let p=o+d*t;
        let h=timepiece(p,time);
        if h.x<0.00042 {
            depth=t;
            let e=vec2f(0.00069,-0.00069);
            let n=normalize(e.xyy*timepiece(p+e.xyy,time).x+e.yyx*timepiece(p+e.yyx,time).x
                +e.yxy*timepiece(p+e.yxy,time).x+e.xxx*timepiece(p+e.xxx,time).x);
            let key=max(0.0,dot(n,normalize(vec3f(-0.61,0.87,0.55))));
            let rim=pow(clamp(1.0+dot(n,d),0,1),2.46);
            color=vec3f(0.247,0.082,0.094)*(0.37+0.72*key+0.42*fbm3(p*vec3f(172,22,85)))+rim*glow*0.24;
            if h.y==2 {color=fxBrass(n,d,gold);}
            if h.y==3 {
                let q=p.xy-vec2f(0,0.467);
                let r=length(q);
                let small=fxFold(q,60.0);
                let large=fxFold(q,12.0);
                let tick=fxGlow(small.y,0.0013)*step(abs(small.x-0.137),0.006);
                let mark=fxGlow(large.y,0.0035)*step(abs(large.x-0.128),0.014);
                color=vec3f(0.109,0.047,0.124)+gold*(tick+mark+0.47*fxGlow(r-0.107,0.0016));
                color+=glow*0.51*fxGlow(r-0.059,0.0017);
            }
            if h.y==4 {color=glow;}
            if h.y==5 {color=glow*(0.66+key);}
            break;
        }
        t+=h.x*0.86;
    }
    let pulse=fract(time*1.4);
    let q=o-vec3f(0,0.467,0.029);
    let plane=fxPlane(q,d,vec3f(0,0,1),0);
    if plane>0 && plane<depth {
        let p=q+plane*d;
        color+=glow*fxGlow(length(p.xy)-0.183-pulse*0.081,0.004)*(1.0-pulse);
    }
    // A veil of falling cinders follows the beat into the foot of the case.
    for(var j=0;j<83;j++){
        let id=f32(j);
        let speed=0.37+0.095*sin(id);
        let age=fract(speed*time+id*0.391);
        let phi=2.439*id+age*2.61;
        let r=0.226+0.058*cos(id-4.74*age);
        let v=vec3f(r*cos(phi),0.539-0.521*age,r*sin(phi));
        let delta=v-o;
        if dot(delta,d)<depth {
            let weight=(0.24+0.76*pow(abs(cos(id*3.0+time*3.0)),2.0))*sin(age*3.14159);
            color+=mix(glow,gold,age)*fxStar(delta,d,0.0029)*weight;
        }
    }
    let spoke=vec3f(fxPolar(-time*1.96)*0.124,0.099)+vec3f(0,0.467,0);
    if dot(spoke-o,d)<depth+0.014 {color+=glow*0.67*fxStar(spoke-o,d,0.006);}
    return color;
}
fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let e=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(clockwork(ro,normalize(rd+e),time)+clockwork(ro,normalize(rd-e),time));
}
