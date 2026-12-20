fn unite(a: vec2f, b: vec2f) -> vec2f {
    return select(a,b,b.x<a.x);
}

fn smoothMin(a: f32, b: f32, k: f32) -> f32 {
    let u=max(k-abs(a-b),0.0)/k;
    return min(a,b)-0.25*u*u*k;
}

fn extent(time: f32)->f32 {
    return 0.071+0.184*smoothstep(-0.94,0.22,-cos(time*fxTau/4.0));
}

fn ink(u: f32) -> vec2f {
    return vec2f(mix(-0.148,0.142,u)+0.016*cos(52.0*u),-0.132+0.026*sin(52.0*u)+0.014*cos(21.0*u));
}

fn tip(time: f32)->vec3f {
    let u=(smoothstep(0.26,0.69,fract(time*0.25))-smoothstep(0.813,1.0,fract(time*0.25)));
    let point=ink(u);
    let lift=0.102*(1.0-smoothstep(0.09,0.216,extent(time)))+0.089*(1.0-smoothstep(0.041,0.18,abs(sin(time*2.51))))*0.27;
    return vec3f(point,0.041+lift+0.24*point.x*point.x);
}

fn parchment(p: vec3f,time: f32)->vec2f {
    let roll=extent(time);
    let q=vec3f(abs(p.x),abs(p.y)-roll,p.z-0.037);
    let r=length(q.yz);
    let edge=0.212+0.004*sin(91.0*p.y)+0.003*cos(167.0*p.y);
    let sheet=max(max(abs(p.y)-roll,q.x-edge),abs(p.z-p.x*p.x*0.24-0.006*cos(21.0*p.y+time*2.0))-0.005);
    var h=vec2f(sheet*0.78,1);
    h=unite(h,vec2f(max(r-0.041,q.x-0.218),2));
    h=unite(h,vec2f(max(r-0.031,q.x-0.247),3));
    h=unite(h,vec2f(max(r-0.047,abs(q.x-0.223)-0.007),4));
    h=unite(h,vec2f(length(vec3f(q.x-0.253,q.yz))-0.023,5));
    let b=p-tip(time);
    let tangent=normalize(vec3f(0.26+0.12*sin(time*5.0),0.79,0.52));
    let side=normalize(cross(tangent,vec3f(0,0,1)));
    let local=vec3f(dot(side,b),dot(tangent,b),dot(cross(side,tangent),b));
    let shaft=fxRod(local,vec3f(0),vec3f(0,0.311,0))-0.0056;
    h=unite(h,vec2f(shaft,4));
    let width=0.053*sin(clamp((local.y-0.084)*12.82,0,3.14159));
    let x=local.x-0.016*sin(local.y*22.0);
    let vane=max(max(abs(x)-width,abs(local.y-0.206)-0.121),abs(local.z)-0.006);
    return unite(h,vec2f(vane*0.74,6));
}

fn oath(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let angle=0.61*sin(time*1.19-1.98);
    let front=vec3f(sin(angle),0,cos(angle));
    let right=vec3f(front.z,0,-front.x);
    let up=vec3f(0,1,0);
    let basis=mat3x3f(right,up*0.955-front*0.296,front*0.955+up*0.296);
    let o=(ro-fxCenter)*basis;
    let d=rd*basis;
    let red=vec3f(1.5,0.071,0.141);
    let gold=vec3f(1.08,0.62,0.214);
    let span=fxBall(o,d,0.443);
    var t=span.x;
    var color=fxFloor(ro,rd,red*0.076,0.289);
    var depth=9.0;
    let pen=tip(time);
    for(var j=0;j<147 && t<span.y;j++){
        let p=o+d*t;
        let h=parchment(p,time);
        if h.x<0.00038 {
            depth=t;
            let e=vec2f(0.00067,-0.00067);
            let n=normalize(e.xyy*parchment(p+e.xyy,time).x+e.yyx*parchment(p+e.yyx,time).x
                +e.yxy*parchment(p+e.yxy,time).x+e.xxx*parchment(p+e.xxx,time).x);
            let key=max(0.0,dot(n,normalize(vec3f(-0.54,0.83,0.52))));
            let rough=fbm3(p*vec3f(59,131,59));
            color=vec3f(0.818,0.62,0.421)*(0.39+0.63*key+0.29*rough);
            if h.y==1 {
                let rune=fxFold(p.xy-vec2f(0,0.105),5.0);
                let r=length(rune.xy);
                let star=max(abs(0.466*rune.x+0.886*abs(rune.y)-0.032),r-0.069);
                let line=fract((p.y+0.078)*42.0);
                let words=step(0.49,noise3(vec3f(p.x*147.0,p.y*336.0,0)))*step(line,0.42)*step(abs(p.y+0.034),0.044)*step(abs(p.x),0.159);
                let glyph=fxGlow(star,0.0017)+fxGlow(r-0.076,0.0021)+fxGlow(abs(p.x)-0.187,0.0013);
                color*=1.0-words*0.71;
                color=mix(color,red*0.5,clamp(glyph,0,1));
                var dist=1.0;
                let u=(smoothstep(0.26,0.69,fract(time*0.25))-smoothstep(0.813,1.0,fract(time*0.25)));
                var prev=ink(0.0);
                for(var k=1;k<=80;k++){
                    let point=ink(f32(k)*u/80.0);
                    dist=min(dist,fxRod(vec3f(p.xy,0),vec3f(prev,0),vec3f(point,0)));
                    prev=point;
                }
                color=mix(color,red*0.54,fxGlow(dist,0.0023));
            }
            if h.y==3 {color*=vec3f(0.25,0.109,0.103);}
            if h.y==4 {color=fxBrass(n,d,gold);}
            if h.y==5 {color=red*(key+0.45)+vec3f(1.0,0.78,0.71)*pow(max(0.0,dot(reflect(d,n),normalize(vec3f(-0.54,0.83,0.52)))),16.0);}
            if h.y==6 {
                let tipDir=normalize(vec3f(0.26+0.12*sin(time*5.0),0.79,0.52));
                let v=p-pen;
                let b=dot(v,tipDir);
                let s=dot(v,normalize(cross(tipDir,vec3f(0,0,1))))-0.016*sin(b*22.0);
                let barb=sin(b*482.0-abs(s)*347.0);
                color=vec3f(0.122,0.054,0.163)*(0.68+key+0.43*barb)+gold*fxGlow(s,0.0018)*0.93+red*0.23*smoothstep(0.024,0.059,abs(s));
            }
            break;
        }
        t+=h.x;
    }
    if dot(pen-o,d)<depth+0.024 {
        color+=red*fxStar(pen-o,d,0.009);
    }
    return color;
}
fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let e=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(oath(ro,normalize(rd+e),time)+oath(ro,normalize(rd-e),time));
}
