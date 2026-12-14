fn unite(a: vec2f, b: vec2f) -> vec2f {
    return select(a,b,b.x<a.x);
}

fn smoothMin(a: f32, b: f32, k: f32) -> f32 {
    let u=max(k-abs(a-b),0.0)/k;
    return min(a,b)-0.25*u*u*k;
}

fn ferry(p: vec3f, pole: vec3f, grip: vec3f, sway: f32) -> vec2f {
    let x=p.x;
    let y=p.y;
    let u=x/0.369;
    let lift=0.122*u*u*u*u;
    let r=abs(p.z);
    let end=abs(x)-0.368;
    let width=0.122*(1.0-u*u);
    let deck=y-lift*0.84-0.168;
    let wall=r-width+0.38*max(0.0,0.13-y);
    let hull=max(max(max(wall,deck),end),0.052+lift*0.66-y);
    let hollow=max(wall+0.013,0.118+lift*0.65-y);
    var h=vec2f(max(hull,-hollow)*0.58,1);
    let rail=length(vec2f(r-width,deck))-0.009;
    let strake=length(vec2f(r-width,deck+0.037))-0.004;
    h=unite(h,vec2f(max(min(rail,strake),end)*0.53,2));
    let stem=length(vec3f(abs(x)-0.371,y-0.271,p.z))-0.021;
    h=unite(h,vec2f(stem,4));
    // The hood and mantle rock with the oar stroke.
    let body=p-vec3f(-0.078+0.12*sway*y,0.514,-0.023);
    let b=fxRotate(0.62)*body.xz;
    let q=vec3f(b.x,body.y,b.y);
    let hood=length(q*vec3f(1,0.88,0.97))-0.084;
    let hole=length((q-vec3f(0,-0.021,0.062))*vec3f(1.12,0.96,1.0))-0.071;
    let cowl=max(hood,-hole*0.87);
    let angle=atan2(q.x,q.z);
    let folds=0.009*sin(angle*9.0+4.67*y);
    let cloak=length(q.xz)-0.048+0.117*q.y+0.68*folds;
    let hem=0.141+0.013*sin(5.0*angle);
    let cloth=max(cloak,max(q.y+0.071,hem-y));
    h=unite(h,vec2f(min(cowl,cloth)*0.57,3));
    let mask=length(q-vec3f(0,-0.012,0.008))-0.052;
    h=unite(h,vec2f(mask,5));
    let eyes=length(vec3f(abs(q.x)-0.019,q.y*2.47+0.034,q.z-0.054))-0.009;
    h=unite(h,vec2f(eyes*0.41,4));
    let collar=length(vec2f(length(q.xz)-0.07,q.y+0.068+0.23*q.z))-0.008;
    h=unite(h,vec2f(collar,2));
    let oar=fxRod(p,grip-pole*0.454,grip+pole*0.268)-0.01;
    h=unite(h,vec2f(oar,2));
    for(var j=0;j<2;j++){
        let signX=select(-1.0,1.0,j==1);
        let hand=grip+pole*signX*0.065;
        let arm=vec3f(-0.078+0.049*sway+0.033*signX,0.412,-0.013);
        let elbow=arm+vec3f(0.08,-0.063+0.016*signX,0.069-0.067*signX);
        let sleeve=smoothMin(fxRod(p,arm,elbow)-0.035,fxRod(p,elbow,mix(elbow,hand,0.84))-0.024,0.019);
        h=unite(h,vec2f(sleeve*0.91,3));
        let fingers=p-hand-vec3f(0.009,0.0,0.011);
        let v=dot(fingers,pole);
        let joint=round(clamp(v*79.0,-1.0,1.0));
        let center=joint*0.0125*pole;
        let knuckle=fxRod(fingers,center+vec3f(-0.013,0.0,0.001),center+vec3f(0.007,0,-0.01))-0.0102;
        h=unite(h,vec2f(knuckle,6));
        let cuff=fxRod(p,mix(elbow,hand,0.69),mix(elbow,hand,0.77))-0.034;
        h=unite(h,vec2f(cuff,2));
    }
    let lantern=p-vec3f(0.242,0.271,0);
    let post=fxRod(lantern,vec3f(0,-0.136,0),vec3f(0,0.091,0))-0.007;
    let lamp=length(vec3f(lantern.x,lantern.y*0.72,lantern.z))-0.039;
    let cap=length(vec2f(length(lantern.xz),(abs(lantern.y)-0.043)*2.0))-0.038;
    h=unite(h,vec2f(min(post,cap*0.5),2));
    return unite(h,vec2f(lamp,4));
}

fn crossing(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let sway=sin(time*2.47);
    let yaw=0.38+0.24*cos(time*0.76);
    let xz=fxRotate(yaw)*ro.xz;
    let dir=fxRotate(yaw)*rd.xz;
    let bob=0.011*cos(time*2.67);
    let o=vec3f(xz.x,ro.y-bob,xz.y);
    let d=vec3f(dir.x,rd.y,dir.y);
    let pole=normalize(vec3f(-0.17+0.58*sway,1,-0.207));
    let grip=vec3f(0.067+0.055*sway,0.391+0.035*cos(2.47*time),0.14);
    let jade=vec3f(0.094,0.94,0.76);
    let amber=vec3f(1.14,0.48,0.117);
    let span=boxRange(o,d,vec3f(-0.435,0.042,-0.19),vec3f(0.427,0.71,0.292));
    var t=span.x;
    var depth=8.0;
    var color=studio(rd);
    let water=fxPlane(o,d,vec3f(0,1,0),0.079-bob);
    if water>0 {
        depth=water;
        let p=o+d*water;
        let q=p.xz*vec2f(0.79,1.0);
        let distance=length(q);
        let fade=1.0-smoothstep(0.243,0.421,distance);
        let grain=fbm3(vec3f(22.0*p.x+3.3*time,p.z*81.0,0.87*time));
        let wave=length(q*vec2f(0.69,1.02))+0.019*grain;
        let crest=pow(0.5+0.5*sin(wave*127.0+6.4*time),3.0);
        let reflection=exp(-121.0*(p.x-0.245)*(p.x-0.245));
        color+=fade*(jade*(0.13+0.48*crest)*grain+amber*reflection*grain*grain);
        let paddle=(grip-pole*((grip.y-0.079+bob)/pole.y)).xz;
        let splash=length(p.xz-paddle);
        color+=jade*fxGlow(splash-0.054-0.033*abs(sway),0.004)*fade;
    }
    for(var i=0;i<147 && t<min(depth,span.y);i++){
        let p=o+d*t;
        let h=ferry(p,pole,grip,sway);
        if h.x<0.00044 {
            depth=t;
            let e=vec2f(0.00061,-0.00061);
            let n=normalize(e.xyy*ferry(p+e.xyy,pole,grip,sway).x+e.yyx*ferry(p+e.yyx,pole,grip,sway).x
                +e.yxy*ferry(p+e.yxy,pole,grip,sway).x+e.xxx*ferry(p+e.xxx,pole,grip,sway).x);
            let edge=pow(clamp(1.0+dot(n,d),0,1),2.1);
            let key=max(0.0,dot(n,normalize(vec3f(0.51,0.78,0.44))));
            let grain=fbm3(p*vec3f(14,79,23));
            color=vec3f(0.103,0.065,0.064)*(0.41+0.53*key+0.71*grain);
            if h.y==2 {color=fxBrass(n,d,vec3f(0.81,0.41,0.146));}
            if h.y==3 {
                color=vec3f(0.041,0.051,0.093)+vec3f(0.07,0.17,0.23)*(0.18+0.86*key);
                let body=p-vec3f(-0.078+0.12*sway*p.y,0.514,-0.023);
                let q=fxRotate(0.62)*body.xz;
                let hem=length(vec3f(q.x*1.12,(body.y+0.021)*0.96,q.y-0.062));
                if p.y>0.457 {color+=amber*fxGlow(hem-0.08,0.0018);}
            }
            if h.y==1 {
                let deck=p.y-0.10248*pow(abs(p.x)/0.369,4.0)-0.168;
                let mark=abs(fract(p.x*21.0)-0.5)/21.0+abs(deck+0.021);
                if abs(p.x)<0.352 {color+=jade*fxGlow(mark-0.008,0.0014);}
            }
            if h.y==4 {color=select(jade,amber,p.x>0.158 && p.x<0.31);}
            if h.y==5 {color=vec3f(0.009,0.01,0.026);}
            if h.y==6 {color=vec3f(0.86,0.71,0.51)*(0.31+0.68*key);}
            color+=jade*(0.53*edge+0.69*exp(-35.0*max(0.0,p.y-0.079)));
            break;
        }
        t+=h.x*0.91;
    }
    for(var side=0;side<2;side++){
        let q=fxRotate(-0.62)*vec2f(select(-0.019,0.019,side==1),0.054);
        let eye=vec3f(q.x-0.078+0.06*sway,0.500,q.y-0.023)-o;
        if dot(eye,d)<depth+0.022 {
            color+=jade*0.83*fxStar(eye,d,0.0055);
        }
    }
    let light=vec3f(0.242,0.271,0)-o;
    if dot(light,d)<depth+0.054 {color+=amber*fxStar(light,d,0.017)*0.66;}
    for(var i=0;i<64;i++){
        let id=f32(i);
        let u=fract(time*0.23+0.618*id);
        let xz0=fxPolar(id*1.79+1.23*u)*(0.181+0.19*hash21(vec2f(id,7.1)));
        let delta=vec3f(xz0.x,0.079+u*0.419,xz0.y)-o;
        if dot(delta,d)<depth {
            color+=jade*fxGlow(fxRay(delta,d),0.0029)*sin(3.14159*u);
        }
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e=0.25*(dpdx(rd)+dpdy(rd));
    return 0.5*(crossing(ro,normalize(rd+e),time)+crossing(ro,normalize(rd-e),time));
}
