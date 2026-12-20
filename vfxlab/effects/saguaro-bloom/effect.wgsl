fn tip(i:f32,t:f32)->vec3f {
    return vec3f(i*0.19,0.517-0.157*abs(i)+0.043*i+0.014*sin(2.87*t+i),0.061*i);
}
fn cactus(p:vec3f,t:f32)->vec3f {
    let r=length(p.xz);
    var hit=vec3f(0.235*(length(vec2f(r,p.y*4.31))-0.219),1,0);
    let sand=fxFold(p.xz,11.0);
    let pebble=vec3f(sand.x-0.197,1.44*p.y,sand.y-0.011*sin(sand.z*4.71));
    let rock=0.64*(length(pebble)-0.027-0.014*cos(sand.z*2.41));
    if rock<hit.x {hit=vec3f(rock,1,1);}
    for(var i=0;i<3;i++){
        let f=f32(i)-1.0;
        let apex=tip(f,t);
        let root=vec3f(apex.x,0.139*abs(f)+0.052*f,apex.z);
        let q=p-apex;
        let radius=0.079-0.022*abs(f);
        let fold=fxFold(q.xz,12.0);
        let len=length(q.xz);
        let rib=cos(12.0*atan2(q.z,q.x));
        let bulb=fxRod(p,root,apex)-radius-0.004*smoothstep(0.01,0.051,len)*rib;
        if bulb<hit.x {hit=vec3f(bulb,2,rib);}
        let start=vec3f(0,root.y+0.038,0);
        let arm=fxRod(p,start,root)-radius;
        if i!=1 && arm<hit.x {hit=vec3f(arm,2,rib);}
        let row=round(q.y/0.054);
        let v=vec3f(fold.x-radius,q.y-row*0.054,fold.y);
        let thorns=fxRod(v,vec3f(0),vec3f(0.028,0.015,0))-max(0.0009,0.006-0.207*v.x);
        let thorn=max(max(q.y-0.008,root.y-p.y),thorns);
        if thorn<hit.x {hit=vec3f(thorn,3,0);}
        let open=0.18+0.82*smoothstep(-0.77,0.79,sin(t*2.73+1.79*f));
        let base=radius-0.014;
        for(var k=0;k<2;k++){
            let layer=f32(k);
            let petal=fxFold(fxRotate(0.348*layer)*q.xz,9.0);
            let tilt=0.221+1.081*open-0.33*layer;
            let u=fxRotate(tilt)*vec2f(petal.x,q.y-base);
            let size=0.117-0.028*layer-0.019*abs(f);
            let phase=clamp(u.y/size,0.0,1.0);
            let bend=0.024*phase*phase-0.22*abs(petal.y);
            let wide=0.022*sqrt(max(0.0,sin(3.14159*phase)));
            let d=max(max(abs(u.x-bend)-0.005,abs(petal.y)-wide),max(-u.y,u.y-size));
            if d<hit.x {hit=vec3f(d,4.0+layer,phase);}
        }
        let dotCenter=q-vec3f(0,base+0.023,0);
        let seed=length(dotCenter)-0.029;
        if seed<hit.x {hit=vec3f(seed,6,open);}
    }
    return hit;
}
fn desert(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let pink=vec3f(0.99,0.054,0.434);
    let gold=vec3f(1,0.674,0.141);
    let leaf=vec3f(0.102,0.641,0.317);
    var col=fxFloor(ro,rd,gold*0.131,0.35);
    let span=boxRange(ro,rd,vec3f(-0.363,0,-0.236),vec3f(0.363,0.738,0.236));
    var z=span.x;
    var stop=5.0;
    for(var j=0;j<127 && z<span.y;j++){
        let p=ro+rd*z;
        let m=cactus(p,t);
        if m.x<0.00048 {
            let e=vec2f(0.00062,-0.00062);
            let n=normalize(e.xyy*cactus(p+e.xyy,t).x+e.yyx*cactus(p+e.yyx,t).x+
                           e.yxy*cactus(p+e.yxy,t).x+e.xxx*cactus(p+e.xxx,t).x);
            let light=0.36+0.73*max(0.0,dot(n,normalize(vec3f(-0.62,0.81,0.54))));
            let rim=pow(clamp(dot(n,rd)+1.0,0.0,1.0),2.31);
            let grit=fbm3(p*114.0);
            col=vec3f(0.74,0.411,0.179)*light*(0.61+0.73*grit);
            if m.y==1.0 && m.z==1.0 {col*=0.61;}
            if m.y==2.0 {
                col=leaf*light*(0.84+0.268*m.z)+leaf*0.27*grit;
                col+=gold*0.51*fxGlow(p.y-0.59*fract(t*0.43),0.015);
            } else if m.y==3.0 {
                col=gold*(0.47+0.44*light);
            } else if m.y>=4.0 && m.y<6.0 {
                col=mix(vec3f(1.0,0.61,0.54),pink,m.z)*(0.68+0.43*light);
                col+=vec3f(1,0.287,0.62)*rim*0.42;
            } else if m.y==6.0 {col=gold*(0.731+0.59*m.z+0.38*light);}
            col+=gold*0.18*rim;
            stop=z;
            break;
        }
        z+=0.59*m.x;
    }
    for(var i=0;i<86;i++){
        let f=f32(i);
        let seed=hash21(vec2f(f,4.161));
        let lane=f32(i%3)-1.0;
        let age=fract(0.43449*t+0.2849*lane-0.17*seed);
        let u=pow(age,0.61);
        let root=tip(lane,t-age/0.43449);
        let r=(0.076+0.128*seed)*u;
        let offset=root+vec3f(fxPolar(f*2.39996+age*0.73)*r,0.072+(0.068+0.071*seed)*sin(4.87*u)-0.118*u*u).xzy-ro;
        if dot(offset,rd)>stop {continue;}
        let glow=smoothstep(0.0,0.164,u)*(1.0-smoothstep(0.41,0.99,u));
        col+=mix(pink,gold,seed)*fxGlow(fxRay(offset,rd),0.0031)*glow;
        if i%8==0 {col+=gold*0.54*glow*fxStar(offset,rd,0.0042);}
    }
    return col;
}
fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(desert(ro,normalize(rd+delta),t)+desert(ro,normalize(rd-delta),t));
}
