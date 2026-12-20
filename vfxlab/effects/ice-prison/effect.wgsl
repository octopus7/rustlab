fn turn(p: vec2f, angle: f32) -> vec2f {
    let c = cos(angle);
    let s = sin(angle);
    return vec2f(c*p.x - s*p.y, s*p.x + c*p.y);
}


// Distance to a moving point from a unit camera ray and its depth along it.
fn mote(o: vec3f, d: vec3f, center: vec3f) -> vec2f {
    let v = center-o;
    let s = dot(v,d);
    let off = v-d*s;
    return vec2f(dot(off,off),s);
}

fn cell(p:vec3f,t:f32)->vec2f{
    let r=length(p.xz);
    let a=atan2(p.x,p.z+1e-7);
    let h=clamp(p.y/6.1,0.0,1.0);
    let curl=0.41*sin(1.3*t-2.72*h);
    let theta=a-0.621*h-curl;
    let seg=theta*(8.0/6.2831853);
    let side=(fract(seg+0.5)-0.5)*0.785398;
    let lateral=r*sin(side);
    let center=1.83+0.39*sin(3.14*h)-1.44*h*h*h*h*h-0.121*cos(2.9*t-h);
    let radial=r*cos(side)-center;
    let scale=0.362-0.191*h;
    let facet=max(0.568*abs(lateral)+0.794*abs(radial),abs(lateral));
    let tip=0.125*(1.0-cos(4.0*(theta-side)));
    let prism=max(max(facet-scale,p.y-6.145+tip+2.92*facet),-p.y)*0.304;
    let band_y=abs(p.y-2.817)-1.74;
    let lock=length(vec2f(r-center-0.18,band_y-0.18*sin(4.0*theta)))-0.101;
    let twin=length(vec2f(r-center-0.18,band_y+0.18*sin(4.0*theta)))-0.059;
    let belt=min(lock,twin)*0.479;
    var hit=select(vec2f(prism,1.0),vec2f(belt,2.0),belt<prism);
    let core=p-vec3f(0.137*sin(1.68*t),2.883+0.296*sin(t*2.43),0.117*cos(t*2.28));
    let u=turn(core.xz,-1.13*t);
    let ruby=(abs(u.x)+abs(u.y)+0.588*abs(core.y)-0.697)*0.62;
    if(ruby<hit.x){hit=vec2f(ruby,3.0);}
    let dais=max(max(r-2.477,abs(p.y-0.12)-0.13),1.65-r);
    if(dais<hit.x){hit=vec2f(dais,2.0);}
    // A gilded closing ring holds a sliver of the captive stone.
    let apex=p-vec3f(0,6.17+0.071*sin(2.73*t),0);
    let gem=(abs(apex.x)+abs(apex.z)+0.58*abs(apex.y)-0.264)*0.59;
    let latch=length(vec2f(r-0.512,p.y-5.944))-0.063;
    if(gem<hit.x){hit=vec2f(gem,3.0);}
    if(latch<hit.x){hit=vec2f(latch,4.0);}
    return hit;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let o=ro*10.0;
    let t=time;
    let heart=vec3f(0.137*sin(1.68*t),2.883+0.296*sin(t*2.43),0.117*cos(t*2.28));
    let pulse=pow(max(0.0,sin(5.51*t)),4.0);
    var col=studio(rd);
    var depth=100.0;
    if(rd.y < -0.0001) {
        depth=-o.y/rd.y;
        let p=(o+rd*depth).xz;
        let r=length(p);
        let glow=exp(-0.196*r*r);
        let veins=exp(-52.0*abs(fbm(p*2.56)-0.477));
        let halo=0.317*exp(-49.0*abs(r-2.84));
        let seals=pow(abs(cos(atan2(p.x,p.y+1e-7)*32.0)),7.0);
        col+=vec3f(0.119,0.548,1.0)*(glow*(0.61+veins)+halo+seals*0.832*exp(-50.0*abs(r-2.71)));
        col+=vec3f(0.681,0.036,0.152)*exp(-r*r)*(0.57+0.43*pulse);
    }
    let span=boxRange(o,rd,vec3f(-3.04,-0.04,-3.04),vec3f(3.04,6.85,3.04));
    var s=span.x;
    for(var i=0;i<168 && s<min(span.y,depth);i++) {
        let p=o+rd*s;
        let ice=cell(p,t);
        if(ice.x<0.0026){
            depth=s;
            let e=vec2f(0.004,-0.004);
            let n=normalize(e.xyy*cell(p+e.xyy,t).x+e.yxy*cell(p+e.yxy,t).x+
                e.yyx*cell(p+e.yyx,t).x+e.xxx*cell(p+e.xxx,t).x);
            let refl=reflect(rd,n);
            let rim=pow(clamp(1.0+dot(n,rd),0.0,1.0),2.47);
            let shine=pow(max(0.0,dot(refl,normalize(vec3f(-0.537,0.636,0.56)))),17.0);
            let light=max(0.0,dot(n,normalize(vec3f(-0.69,0.83,0.436))));
            let tinge=vec3f(0.913,0.052,0.19)*(0.819+0.32*pulse);
            if(ice.y>3.5 || (ice.y>1.5 && ice.y<2.5 && p.y>0.29)){
                col=fxBrass(n,rd,vec3f(1.1,0.688,0.28))+vec3f(0.28,0.195,0.096)*rim;
            } else if(ice.y>2.5) {
                let flame=fbm3(p*4.0-vec3f(0.0,time*2.85,0.0));
                col=tinge*(0.39+light+flame)+vec3f(1.0,0.52,0.281)*(shine+rim+0.24*flame);
            } else {
                let crack=exp(-47.0*abs(fbm3(p*3.3)-0.564));
                let slide=fract(0.377*t-p.y*0.154);
                let mark=exp(-38.0*abs(slide-0.51));
                let crystal=vec3f(0.037,0.23,0.543)+vec3f(0.175,0.49,0.625)*(0.73*crack+light+mark);
                let steel=vec3f(0.122,0.143,0.231)*(0.83+light)+vec3f(0.103,0.488,0.975)*abs(refl.y*refl.x)*2.02;
                col=select(crystal,steel,ice.y>1.5);
                col+=vec3f(0.537,0.931,1.0)*(shine+rim+0.32*mark+0.14*crack);
                col+=tinge*max(0.0,dot(n,normalize(heart-p)))*exp(-0.54*length(p-heart));
            }
            break;
        }
        s+=ice.x;
    }
    let glare=mote(o,rd,heart);
    col+=vec3f(0.944,0.036,0.145)*(0.79+0.46*pulse)*exp(-glare.x*0.92)*smoothstep(-1.0,0.6,depth-glare.y);
    let lock=vec3f(0,6.17+0.071*sin(2.73*t),0);
    col+=vec3f(1.0,0.15,0.083)*0.34*fxGlow(fxRay(lock-o,rd),0.29);
    col+=vec3f(1.0,0.765,0.41)*fxStar(lock+vec3f(0,0.424,0)-o,rd,0.036)*(0.36+0.58*pulse);
    for(var i=0;i<53;i++) {
        let k=f32(i);
        let age=fract(t*0.219+0.618*k);
        let a=k*5.37+0.95*t;
        let center=vec3f(2.63*cos(a),5.931*age,2.63*sin(a));
        let m=mote(o,rd,center);
        if(m.y<depth && m.x<0.08) {
            col+=vec3f(0.431,0.831,1.0)*sin(age*3.14159)*(exp(-m.x*912.0)+0.17*exp(-m.x*62.0));
        }
    }
    return col;
}
