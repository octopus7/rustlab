fn unite(a: vec2f, b: vec2f) -> vec2f {
    return select(a,b,b.x<a.x);
}



fn path(time: f32) -> vec2f {
    return vec2f(0.173*sin(1.49*time),0.116*cos(2.21*time+0.59));
}

fn altar(p: vec3f,time: f32) -> vec2f {
    let radius=length(p.xz);
    let board=max(radius-0.357,abs(p.y+0.047)-0.027)-0.008;
    let trim=length(vec2f(radius-0.36,p.y+0.021))-0.009;
    let base=length(vec2f(radius-0.344,p.y+0.079))-0.008;
    var h=vec2f(board,1);
    h=unite(h,vec2f(min(trim,base),2));
    let u=fxRotate(0.63*sin(time*1.61))*(p.xz-path(time));
    let q=fxFold(u,3.0);
    let edge=q.x-0.051;
    let shape=max(max(edge-0.007,0.032-length(u)),abs(p.y-0.01)-0.013)-0.004;
    h=unite(h,vec2f(shape*0.79,3));
    let rim=length(vec2f(length(u)-0.032,p.y-0.024))-0.005;
    h=unite(h,vec2f(rim,2));
    let seat=fxFold(-u,3.0);
    let inset=length(vec3f(seat.x-0.094,p.y-0.025,seat.y))-0.01;
    h=unite(h,vec2f(inset,4));
    let fold=fxFold(p.xz,8.0);
    let foot=length(vec2f(fold.x-0.317,fold.y));
    let height=0.087+0.036*cos(2.73*fold.z);
    let candle=max(foot-0.027,max(-0.018-p.y,p.y-height));
    let holder=max(foot-0.036,abs(p.y-0.004)-0.011);
    let wick=length(vec2f(foot,p.y-height-0.006))-0.008;
    h=unite(h,vec2f(candle,5));
    h=unite(h,vec2f(holder,2));
    return unite(h,vec2f(wick,4));
}

// A compact alphabet of angular divination marks, arranged on two rings.
fn inscription(p: vec2f) -> f32 {
    let r=length(p);
    let ring=select(0.184,0.255,r>0.217);
    let n=select(17.0,24.0,r>0.217);
    let q=fxFold(p,n);
    let a=vec3f(q.y,q.x-ring,0);
    let top=vec3f(0,0.017,0);
    let bottom=vec3f(0,-0.017,0);
    let k=i32(q.z);
    var edge=fxRod(a,top,bottom);
    if k%2==0 {edge=min(edge,fxRod(a,top,vec3f(-0.014,0.003,0)));}
    if k%3==0 {edge=min(edge,fxRod(a,bottom,vec3f(0.014,-0.003,0)));}
    if k%5<3 {edge=min(edge,fxRod(a,vec3f(-0.014,-0.004,0),vec3f(0.014,0.009,0)));}
    if k%4<2 {edge=min(edge,fxRod(a,vec3f(-0.014,0.012,0),vec3f(0.014,-0.007,0)));}
    return fxGlow(edge,0.00135);
}

fn seance(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let angle=0.658+0.13*sin(0.94*time);
    let yaw=0.251*cos(time*0.71);
    let front=vec3f(sin(yaw),0,cos(yaw));
    let up=vec3f(0,1,0);
    let basis=mat3x3f(cross(up,front),up*cos(angle)+front*sin(angle),front*cos(angle)-up*sin(angle));
    let o=(ro-vec3f(0,0.304,0))*basis;
    let d=rd*basis;
    let gold=vec3f(0.961,0.518,0.169);
    let blue=vec3f(0.109,0.581,1.189);
    let lilac=vec3f(0.713,0.17,1.091);
    let span=fxBall(o,d,0.427);
    var depth=9.0;
    var color=fxFloor(ro,rd,lilac*0.117,0.298);
    var t=span.x;
    for(var i=0;i<124 && t<span.y;i++){
        let p=o+t*d;
        let h=altar(p,time);
        if h.x<0.00039 {
            depth=t;
            let e=vec2f(0.00061,-0.00061);
            let n=normalize(e.xyy*altar(p+e.xyy,time).x+e.yyx*altar(p+e.yyx,time).x
                +e.yxy*altar(p+e.yxy,time).x+e.xxx*altar(p+e.xxx,time).x);
            let key=max(0.0,dot(n,normalize(vec3f(-0.54,0.73,0.52))));
            let rim=pow(clamp(1.0+dot(n,d),0,1),2.34);
            let worn=fbm3(p*vec3f(71,29,17));
            let radius=length(p.xz);
            color=vec3f(0.167,0.076,0.086)*(0.47+0.64*key+0.37*worn);
            if h.y==1 {
                let q=fxFold(p.xz,7.0);
                let lines=abs(q.x*0.47+abs(q.y)*0.89-0.069);
                let circle=fxGlow(radius-0.144,0.0014)+fxGlow(radius-0.219,0.0016)+fxGlow(radius-0.287,0.0014);
                let focus=length(p.xz-path(time));
                let glyph=inscription(p.xz);
                color+=gold*(0.48*circle+0.64*glyph+0.81*fxGlow(lines,0.0015));
                color+=lilac*fxGlow(focus,0.043)*(0.71+glyph);
            }
            if h.y==2 {color=fxBrass(n,d,gold);}
            if h.y==3 {color=fxBrass(n,d,vec3f(0.26,0.148,0.298))+lilac*rim;}
            if h.y==4 {color=blue*(0.61+0.63*key+rim);}
            if h.y==5 {
                let fold=fxFold(p.xz,8.0);
                let height=0.087+0.036*cos(2.73*fold.z);
                let stripe=abs(p.y-height*0.56);
                color=vec3f(0.082,0.051,0.109)*(0.71+0.49*key)+lilac*rim*0.31;
                color+=gold*fxGlow(stripe-0.007,0.00135)*0.63;
                color+=blue*0.28*fxGlow(p.y-height,0.019);
            }
            break;
        }
        t+=h.x*0.84;
    }
    // The planchette leaves a luminous, receding record of its route.
    var prev=vec3f(0);
    var trace=0.0;
    for(var j=0;j<=61;j++){
        let u=f32(j)/61.0;
        let point=path(time-1.67*u);
        let v=vec3f(point.x,-0.002,point.y);
        if j>0 {
            let ray=fxTrail(o,d,prev,v);
            if ray.z<depth {trace=max(trace,fxGlow(ray.x,0.0026)*(1.0-u));}
        }
        prev=v;
    }
    color+=blue*trace;
    for(var j=0;j<8;j++){
        let id=f32(j);
        let xz=fxPolar(id*fxTau/8.0)*0.317;
        let y=0.092+0.036*cos(id*2.73);
        let wick=vec3f(xz.x,y,xz.y);
        let tip=wick+vec3f(0.013*sin(7.9*time+id),0.061+0.012*cos(9.4*time+id),0.013*cos(time*6.7+id));
        let ray=fxTrail(o,d,wick,tip);
        if ray.z<depth+0.044 {
            let width=0.004+0.018*(1.0-ray.y);
            color+=mix(blue,lilac,ray.y)*fxGlow(ray.x,width);
            color+=vec3f(0.74,0.89,1.13)*fxGlow(ray.x,width*0.57)*(1.0-ray.y);
        }
    }
    for(var j=0;j<38;j++){
        let id=f32(j);
        let age=fract(id*0.278+time*(0.57+0.156*sin(id)));
        let pos=path(time-0.26*age)+fxPolar(5.37*id-4.4*age)*(0.022+0.084*age);
        let v=vec3f(pos.x,0.023+0.22*age,pos.y)-o;
        if dot(v,d)<depth {
            color+=mix(blue,lilac,age)*fxStar(v,d,0.0028)*sin(age*3.14159);
        }
    }
    return color;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let e=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(seance(ro,normalize(rd+e),time)+seance(ro,normalize(rd-e),time));
}
