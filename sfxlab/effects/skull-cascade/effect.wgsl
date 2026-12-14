fn unite(a: vec2f, b: vec2f) -> vec2f {
    return select(a,b,b.x<a.x);
}

fn smoothMin(a: f32, b: f32, k: f32) -> f32 {
    let u=max(k-abs(a-b),0.0)/k;
    return min(a,b)-0.25*u*u*k;
}

fn relic(p: vec3f,t: f32)->vec2f {
    let b=p-vec3f(0,0.484+0.023*sin(t*2.45),-0.051);
    let q=vec3f(abs(b.x),b.y,b.z);
    let head=length(b*vec3f(0.969,0.939,1.086))-0.144;
    let cheek=length(q-vec3f(0.081,-0.056,0.065))-0.046;
    let jaw=fxBox(q-vec3f(0,-0.107,0.057),vec3f(0.063,0.044,0.049))-0.016;
    let face=smoothMin(smoothMin(head,cheek,0.029),jaw,0.016);
    let socket=length((q-vec3f(0.062,0.009,0.109))*vec3f(1.0,1.187,1))-0.048;
    let nostril=length((q-vec3f(0.012,-0.052,0.124))*vec3f(1,0.42,1))-0.012;
    let hole=length((b-vec3f(0,-0.107,0.109))*vec3f(1.0,1.41,0.81))-0.057;
    var h=vec2f(max(face,-min(min(socket,nostril),hole))*0.71,1);
    let teeth=vec3f(fract(q.x*47.0)*0.021-0.0105,abs(q.y+0.109)-0.037,q.z-0.124);
    let tooth=fxBox(teeth,vec3f(0.0076,0.009,0.009))-0.002;
    h=unite(h,vec2f(max(q.x-0.06,tooth),1));
    h=unite(h,vec2f(max(socket+0.017,b.z-0.092),2));
    let crown=fxFold(b.xz,10.0);
    let horn=length(crown.xy-vec2f(0.111+0.37*(b.y-0.09),0))-0.024+0.209*(b.y-0.09);
    h=unite(h,vec2f(max(horn,0.084-b.y)*0.81,3));
    h=unite(h,vec2f(length(vec2f(length(b.xz)-0.121,b.y-0.087))-0.012,3));
    let r=length(p.xz);
    let bowl=max(abs(length(vec2f(r,p.y-0.447))-0.401)-0.019,p.y-0.157);
    h=unite(h,vec2f(bowl,4));
    let stem=max(r-0.148+0.49*p.y,abs(p.y-0.051)-0.047);
    h=unite(h,vec2f(stem,4));
    let rim=length(vec2f(r-0.279,p.y-0.154))-0.023;
    h=unite(h,vec2f(rim,3));
    let ridge=fxFold(p.xz,14.0);
    let jewel=length(vec3f(ridge.x-0.295,p.y-0.154,ridge.y))-0.012;
    h=unite(h,vec2f(jewel,6));
    let base=length(vec2f(r-0.136,p.y-0.017))-0.012;
    h=unite(h,vec2f(base,3));
    let water=max(r-0.268,abs(p.y-0.133)-0.011);
    return unite(h,vec2f(water,5));
}
fn fountain(ro: vec3f,rd: vec3f,time: f32)->vec3f {
    let twist=fxRotate(0.51*sin(time*1.39));
    let xz=twist*ro.xz;
    let dd=twist*rd.xz;
    let o=vec3f(xz.x,ro.y,xz.y);
    let d=vec3f(dd.x,rd.y,dd.y);
    let acid=vec3f(0.163,1.057,0.491);
    let cyan=vec3f(0.109,0.71,0.824);
    let gold=vec3f(0.908,0.511,0.166);
    var color=fxFloor(ro,rd,acid*0.112,0.298);
    let range=fxBall(o-fxCenter,d,0.445);
    var t=range.x;
    var depth=9.0;
    for(var j=0;j<149 && t<range.y;j++){
        let p=o+d*t;
        let h=relic(p,time);
        if h.x<0.00035 {
            depth=t;
            let e=vec2f(0.00061,-0.00061);
            let n=normalize(e.xyy*relic(p+e.xyy,time).x+e.yyx*relic(p+e.yyx,time).x
                +e.yxy*relic(p+e.yxy,time).x+e.xxx*relic(p+e.xxx,time).x);
            let key=max(0.0,dot(n,normalize(vec3f(-0.56,0.78,0.64))));
            let rim=pow(clamp(1.0+dot(n,d),0,1),2.6);
            let grit=fbm3(p*64.0);
            color=vec3f(0.834,0.786,0.654)*(0.13+0.74*key+0.179*grit)+cyan*rim*0.44;
            if h.y==2 {
                let q=vec2f(abs(p.x)-0.062,p.y-0.493-0.023*sin(time*2.45));
                let iris=length(q*vec2f(1.0,1.187));
                color=acid*(1.15+0.36*sin(time*4.14))*fxGlow(iris,0.021);
                color+=vec3f(0.84,1,0.76)*fxGlow(iris,0.009);
            }
            if h.y==6 {color=acid*(0.53+key);}
            if h.y==3 {color=fxBrass(n,d,gold);}
            if h.y==4 {color*=vec3f(0.136,0.242,0.261);}
            if h.y==5 {
                let r=length(p.xz-vec2f(0,0.165));
                color=acid*(0.325+0.241*sin(r*109.0-time*12.0))+cyan*grit*0.61;
            }
            break;
        }
        t+=h.x*0.91;
    }
    for(var k=0;k<2;k++){
        let delta=vec3f(f32(k)*0.124-0.062,0.493+0.023*sin(time*2.45),0.049)-o;
        if dot(delta,d)<depth+0.025 {color+=acid*0.23*fxGlow(fxRay(delta,d),0.044);}
    }
    let y=0.377+0.023*sin(time*2.45);
    var flow=0.0;
    for(var k=0;k<7;k++){
        let a=f32(k)*fxTau/7.0;
        var prev=vec3f(0);
        for(var j=0;j<=23;j++){
            let u=f32(j)/23.0;
            let tube=0.012+0.009*cos(time*5.0-9.0*u+a);
            let off=tube*fxPolar(a+time-4.0*u);
            let point=vec3f(off.x,y-(y-0.138)*u*u,0.042+u*0.124+off.y);
            if j>0 {
                let ray=fxTrail(o,d,prev,point);
                if ray.z<depth {flow=max(flow,fxGlow(ray.x,0.009+u*0.003)*(0.85+0.25*sin(time*12.0+a-14.0*u)));}
            }
            prev=point;
        }
    }
    color+=mix(acid,cyan,0.42)*flow;
    for(var j=0;j<42;j++){
        let id=f32(j);
        let age=fract(id*0.367+time*(1.58+0.27*sin(id)));
        let pos=vec2f(0,0.165)+fxPolar(id*2.5)*(0.024+0.071*age);
        let p=vec3f(pos.x,0.143+(0.183+0.126*sin(id))*age*(1.0-age),pos.y);
        if dot(p-o,d)<depth {color+=acid*fxGlow(fxRay(p-o,d),0.004)*(1.0-age);}
    }
    return color;
}
fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let e=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(fountain(ro,normalize(rd+e),time)+fountain(ro,normalize(rd-e),time));
}
