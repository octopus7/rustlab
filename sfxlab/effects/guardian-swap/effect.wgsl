fn swapPhase(t: f32) -> f32 {
    return floor(t*0.691)+smoothstep(0.146,0.827,fract(t*0.691));
}

fn swapOrigin(k: f32, t: f32) -> vec3f {
    let a = 3.14159265*(swapPhase(t)+k);
    return vec3f(0.212*cos(a),0.093+abs(sin(a))*(0.248-0.127*k),0.158*sin(a));
}

fn swapPiece(q: vec3f, k: f32) -> vec2f {
    let r = length(q.xz);
    let foot = max(r-0.085,abs(q.y-0.013)-0.013);
    let base = max(r+q.y*0.62-0.098,abs(q.y-0.047)-0.026);
    let ridge = length(vec2f(r-0.068,q.y-0.041))-0.007;
    let height = 0.219-0.064*k;
    let shaft = max(r-0.061+0.119*q.y,max(-q.y+0.041,q.y-height));
    let collar = max(r-0.059,abs(q.y-height)-0.013);
    var body = min(min(base,foot),shaft);
    if k<0.5 {
        let top = max(r-0.078,abs(q.y-0.238)-0.022);
        let notch = fxFold(q.xz,6.0);
        let tooth = fxBox(vec3f(notch.xy,q.y)-vec3f(0.059,0,0.267),vec3f(0.018,0.018,0.018));
        body = min(body,min(top,tooth));
    } else {
        body=min(body,length(q-vec3f(0,0.209,0))-0.053);
    }
    let gold = min(collar,ridge);
    return vec2f(min(body,gold),select(0.0,1.0,gold<body));
}

fn exchange(p: vec3f, t: f32) -> vec2f {
    let a = swapPiece(p-swapOrigin(0.0,t),0.0);
    let b = swapPiece(p-swapOrigin(1.0,t),1.0);
    var hit = select(a,b+vec2f(0,2),b.x<a.x);
    let c = clamp(round(p.xz/0.143),vec2f(-2,-1),vec2f(2,1));
    let base = fxBox(p-vec3f(c*0.143,0.067).xzy,vec3f(0.066,0.021,0.066))-0.004;
    if base<hit.x {hit=vec2f(base,4.0+abs(c.x+c.y)%2.0);}
    let plinth=fxBox(p-vec3f(0,0.024,0),vec3f(0.349,0.018,0.206))-0.004;
    if plinth<hit.x {hit=vec2f(plinth,6.0);}
    return hit;
}

fn swapRay(ro: vec3f, rd: vec3f,t: f32) -> vec3f {
    let colors = array<vec3f,2>(vec3f(0.961,0.731,0.473),vec3f(0.071,0.284,0.529));
    var rgb = fxFloor(ro,rd,vec3f(0.162,0.087,0.073),0.312);
    let range = boxRange(ro,rd,vec3f(-0.37,0.0,-0.252),vec3f(0.37,0.66,0.252));
    var d = range.x;
    var block = 8.0;
    for(var k=0;k<91;k++){
        if d>range.y {break;}
        let p = ro+rd*d;
        let hit = exchange(p,t);
        if hit.x<0.00048 {
            block=d;
            let e=vec2f(0.00054,0);
            let n = normalize(vec3f(exchange(p+e.xyy,t).x,exchange(p+e.yxy,t).x,exchange(p+e.yyx,t).x)-hit.x);
            let key=0.34+0.66*max(0.0,dot(n,normalize(vec3f(-0.43,0.79,0.59))));
            let gold=fxBrass(n,rd,vec3f(1.32,0.768,0.16));
            if hit.y<4.0 {
                let hue=colors[u32(hit.y)/2u];
                rgb=hue*key+0.24*fxBrass(n,rd,hue);
                if hit.y==1.0 || hit.y==3.0 {rgb=gold;}
                let q=p-swapOrigin(floor(hit.y/2.0),t);
                let cut=fxFold(q.xz,5.0);
                let mark=abs(abs(q.y-0.108)+abs(cut.y)*1.38-0.019);
                rgb+=vec3f(0.71,0.35,0.061)*fxGlow(mark,0.00182);
            } else {
                let tile=select(vec3f(0.121,0.174,0.234),vec3f(0.488,0.357,0.243),hit.y>4.5);
                rgb=tile*key+0.11*gold;
                if hit.y==6.0 {rgb=gold*0.66;}
                let ao0 = length(p-swapOrigin(0.0,t));
                let ao1 = length(p-swapOrigin(1.0,t));
                rgb*=0.48+0.52*smoothstep(0.043,0.145,min(ao0,ao1));
                let radius = length(vec2f(abs(p.x)-0.212,p.z));
                rgb+=vec3f(1.04,0.501,0.057)*fxGlow(radius-0.092,0.0037);
            }
            break;
        }
        d+=hit.x*0.82;
    }
    for(var j=0;j<2;j++){
        let f=f32(j);
        let tint = select(vec3f(1.54,0.724,0.11),vec3f(0.055,0.61,1.17),j==1);
        var prev = swapOrigin(f,t);
        var light = 0.0;
        for(var k=1;k<=36;k++){
            let age=f32(k)/36.0;
            let next=swapOrigin(f,t-0.67*age);
            let hit=fxTrail(ro,rd,prev,next);
            if hit.z<block {light=max(light,fxGlow(hit.x,0.0068)*(1.0-age));}
            prev=next;
        }
        rgb+=tint*light;
        for(var i=0;i<14;i++){
            let g=f32(i);
            let age=fract(1.68*t+hash21(vec2f(f,g+3.0)));
            let offset=vec3f(fxPolar(g*2.4)*(0.072+0.041*age),0.031+0.123*age).xzy;
            let pos=swapOrigin(f,t-age*0.57)+offset;
            if dot(pos-ro,rd)<block {rgb+=tint*fxStar(pos-ro,rd,0.0024)*sin(3.14*age);}
        }
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (swapRay(ro, normalize(rd + diagonal), time)
                + swapRay(ro, normalize(rd - diagonal), time));
}
