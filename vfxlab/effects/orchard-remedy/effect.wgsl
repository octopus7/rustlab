fn sq(x: f32) -> f32 {
    return x*x;
}

fn radial(a: f32, radius: f32, y: f32) -> vec3f {
    let v = fxPolar(a)*radius;
    return vec3f(v.x,y,v.y);
}


const honey=vec3f(0.98,0.43,0.042);
const green=vec3f(0.49,0.91,0.067);
const cream=vec3f(1.0,0.83,0.43);
const coral=vec3f(0.92,0.146,0.041);

fn distanceOut(t: f32) -> f32 {
    return 1.01*smoothstep(-0.78,0.81,sin(2.61*t+2.41));
}

fn field(p: vec3f,t: f32) -> vec2f {
    let spread=distanceOut(t);
    let f=fxFold(p.xz,8.0);
    let q=vec3f(f.x-spread,p.y-0.29*spread*cos(f.z*3.14159),f.y);
    let r=length(q.xz);
    let h=q.y+0.164*exp(-sq(r/0.43));
    let s=length(vec2f(r-0.411,h*0.93))-1.17-0.143*q.y;
    let edge=abs(q.z)*0.92388-0.38268*q.x+0.011;
    var hit=vec2f(max(s,edge),select(1.0,2.0,edge>s+0.049));
    let stem=fxRod(p,vec3f(0,0.69+0.32*spread,0),vec3f(0.19,1.93,0))-0.083;
    if(stem<hit.x){hit=vec2f(stem,3.0);}
    let leaf=fxRotate(0.43)*(p.xy-vec2f(-0.44,1.83));
    let folio=max(length(vec2f(leaf.x*0.54,p.z+0.14))-0.412,abs(leaf.y-0.83*p.z)-0.061);
    if(folio<hit.x){hit=vec2f(folio,4.0);}
    return vec2f(hit.x*0.74,hit.y);
}
fn normal(p: vec3f, t: f32) -> vec3f {
    let e = vec2f(0.005,-0.005);
    let n = e.xyy*field(p+e.xyy,t).x + e.yyx*field(p+e.yyx,t).x
          + e.yxy*field(p+e.yxy,t).x + e.xxx*field(p+e.xxx,t).x;
    return n*inverseSqrt(max(1e-14,dot(n,n)));
}

fn trace(eye: vec3f, rd: vec3f, t: f32, bounds: vec3f) -> vec2f {
    let span = boxRange(eye,rd,-bounds,bounds);
    var z = span.x;
    for (var i=0; i<120 && z<span.y; i++) {
        let hit = field(eye+rd*z,t);
        if (hit.x<0.004) {return vec2f(z,hit.y);}
        z += 0.84*hit.x;
    }
    return vec2f(1e4,0);
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let a=time*0.71-1.19;
    let up=vec3f(0,1,0);
    let m=transpose(mat3x3f(radial(a,1.0,0.0),up,radial(a+1.570796,1.0,0.0)));
    let o=m*((ro-fxCenter)*10.0-up*0.19*sin(time*2.11));
    let d=m*rd;
    let hit=trace(o,d,time,vec3f(2.96,2.49,2.96));
    let amount=distanceOut(time);
    var rgb=fxFloor(ro,rd,honey*0.32,0.24);
    if(hit.x<100.0){
        let p=o+d*hit.x;
        let n=normal(p,time);
        let v=reflect(d,n);
        let key=0.61+0.32*dot(n,normalize(vec3f(0.47,0.71,0.53)));
        let rim=sq(1.0-abs(dot(n,d)));
        let glint=pow(max(0.0,dot(v,normalize(vec3f(-0.61,0.59,0.46)))),19.0);
        let speckles=pow(noise3(29.7*p),9.0);
        let fruit=mix(coral,honey,0.61+0.31*p.y+0.11*noise3(4.6*p));
        rgb=fruit*(key+0.31*speckles)+cream*(0.44*rim+0.86*glint);
        if(hit.y==2.0){rgb=cream*(0.33+0.29*key)+honey*amount*0.27;}
        if(hit.y==3.0){rgb=vec3f(0.34,0.139,0.048)*key;}
        if(hit.y==4.0){rgb=green*(key+0.37*rim)+cream*exp(-sq((p.z+0.14)/0.031))*0.56;}
    }
    for(var j=0;j<8;j++){
        let angle=(f32(j)+0.5)*fxTau/8.0;
        let spark=radial(angle,1.63+amount,0.19*cos(2.19*time));
        if(dot(spark-o,d)<hit.x){
            rgb+=cream*fxStar(spark-o,d,0.094)*(1.0-amount);
        }
    }
    for(var i=0;i<89;i++){
        let j=f32(i);
        let u=fract(j*0.61803+time*0.39);
        let r=1.81+amount+0.73*sq(sin(j*3.37));
        let p=radial(j*2.57+u*4.0,r,-2.43+5.61*u);
        let tip=p+vec3f(0,0.29*sin(3.14159*u),0);
        let h=fxTrail(o,d,p,tip);
        if(h.z<hit.x){
            let tint=mix(green,cream,sq(sin(j*2.51)));
            rgb+=tint*fxGlow(h.x,0.014+0.033*h.y)*sin(3.14159*u)*0.47;
            rgb+=cream*fxStar(tip-o,d,0.017)*sin(3.14159*u);
        }
    }
    return rgb+honey*fxGlow(fxRay(o,d),0.89)*(0.19+0.51*amount);
}
