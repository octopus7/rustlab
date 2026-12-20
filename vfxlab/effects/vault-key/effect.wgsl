// Lock axis is +X. A spring raises the shackle only after the key
// reaches the stop and the tumbler completes a quarter turn.
fn safe(p: vec3f, slide: f32, twist: f32, unlock: f32) -> vec2f {
    let q=p-vec3f(0.187,0.263,0);
    let plate=fxBox(q,vec3f(0.075,0.111,0.146))-0.016;
    let lip=max(fxBox(q,vec3f(0.084,0.121,0.154))-0.016,0.092-abs(q.y));
    let bars=max(fxBox(q,vec3f(0.089,0.108,0.154))-0.013,abs(abs(q.z)-0.128)-0.009);
    let ring=length(vec2f(q.x+0.094,length(q.yz)-0.078))-0.012;
    let disk=max(abs(q.x+0.094)-0.008,length(q.yz)-0.077);
    let opening=fxRotate(-twist)*q.yz;
    let hole=min(length(q.yz)-0.031,max(abs(opening.y)-0.021,abs(opening.x+0.036)-0.033));
    let slot=max(hole,q.x-0.003);
    let rim=min(min(bars,lip),ring);
    var m=vec2f(max(plate,-slot),1);
    if rim<m.x {m=vec2f(rim,2);}
    if max(disk,-slot)<m.x {m=vec2f(max(disk,-slot),3);}
    let h=q.y-0.211-0.079*unlock;
    let bottom=q.y-0.042-unlock*0.079;
    let arch=length(vec2f(q.x,length(vec2f(q.z,max(h,0.0)))-0.101))-0.022;
    let hoop=max(arch,select(-bottom,-bottom+0.071,q.z>0.0));
    let cup=max(length(vec2f(q.x,abs(q.z)-0.101))-0.034,abs(q.y-0.136)-0.013);
    if hoop<m.x {m=vec2f(hoop,4);}
    if cup<m.x {m=vec2f(cup,2);}
    // The key includes a fully pierced trefoil bow and three wards.
    let key=vec3f(p.x+slide,fxRotate(-twist)*vec2f(p.y-0.263,p.z));
    let left=key.x+0.153;
    let shaft=max(length(key.yz)-0.014,abs(key.x-0.022)-0.154);
    let band=length(vec2f(abs(left-0.071)-0.019,length(key.yz)-0.022))-0.006;
    let spine=max(length(key.yz)-0.026,abs(left-0.006)-0.033);
    let ward=max(abs(key.z)-0.012,abs(key.y+0.027)-0.029);
    let teeth=min(abs(key.x-0.109)-0.009,abs(key.x-0.139)-0.012);
    let bit=max(ward,teeth);
    let b=vec2f(left+0.083,key.y);
    let ring0=length(vec2f(length(b)-0.067,key.z))-0.012;
    let ring1=length(vec2f(length(vec2f(b.x+0.018,abs(b.y)-0.041))-0.043,key.z))-0.009;
    let seat=length(vec3f(b,key.z))-0.022;
    let gem=abs(key.z)*0.79+abs(b.x)*0.91+abs(b.y)*0.72-0.040;
    let bow=min(min(ring0,ring1),min(seat,spine));
    let metal=min(min(shaft,band),min(bit,bow));
    if metal<m.x {m=vec2f(metal,5);}
    if gem<m.x {m=vec2f(gem,6);}
    return m;
}

fn turnKey(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let age=fract(time*0.274);
    let insert=smoothstep(0.071,0.318,age)*(1.0-smoothstep(0.71,0.936,age));
    let slide=0.139*(1.0-insert);
    let twist=-1.40*smoothstep(0.327,0.48,age)*(1.0-smoothstep(0.63,0.709,age));
    let unlock=smoothstep(0.393,0.53,age)*(1.0-smoothstep(0.904,0.997,age));
    let yaw=fxRotate(0.607+0.127*sin(1.73*time));
    let a=yaw*ro.xz;
    let b=yaw*rd.xz;
    let o=vec3f(a.x,ro.y-0.014*sin(2.25*time),a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let emerald=vec3f(0.048,0.92,0.57);
    let gold=vec3f(1.0,0.65,0.25);
    let steel=vec3f(0.56,0.71,0.77);
    var col=fxFloor(ro,rd,vec3f(0.13,0.14,0.10),0.33);
    let range=boxRange(o,d,vec3f(-0.462,0.094,-0.202),vec3f(0.326,0.724,0.202));
    var t=range.x;
    var last=5.0;
    for(var i=0;i<115 && t<range.y;i++){
        let p=o+d*t;
        let m=safe(p,slide,twist,unlock);
        if m.x<0.00041 {
            let e=vec2f(0.00048,-0.00048);
            let n=normalize(e.xyy*safe(p+e.xyy,slide,twist,unlock).x+e.yyx*safe(p+e.yyx,slide,twist,unlock).x
                         +e.yxy*safe(p+e.yxy,slide,twist,unlock).x+e.xxx*safe(p+e.xxx,slide,twist,unlock).x);
            let body=vec3f(0.084,0.17,0.26);
            let light=max(0.0,dot(n,normalize(vec3f(-0.68,0.71,0.47))));
            var tint=gold;
            if m.y==1 || m.y==3 {tint=body;}
            if m.y==4 {tint=steel;}
            if m.y==6 {tint=emerald;}
            col=fxBrass(n,d,tint)+tint*(0.13+light*0.21);
            let q=p-vec3f(0.187,0.263,0);
            if m.y==1 {
                let mark=abs(abs(q.x)+abs(q.y)-0.061);
                if abs(q.z)>0.152 {col+=gold*fxGlow(mark,0.0021);}
                else if q.x>0.083 {
                    let back=fxFold(q.zy,6.0);
                    let seal=abs(abs(back.x-0.041)*0.45+abs(back.y)-0.011);
                    col+=gold*0.82*fxGlow(min(seal,abs(length(q.zy)-0.078)),0.0019);
                } else if abs(q.z)<0.07 && q.x> -0.083 {col*=0.24;}
            }
            if m.y==3 {
                let uv=fxFold(fxRotate(-twist)*q.yz,18.0);
                let tick=abs(uv.y)+max(0.0,abs(uv.x-0.059)-0.006);
                col+=mix(gold,emerald,unlock)*fxGlow(tick,0.0018);
            }
            if m.y==6 {col+=emerald*(0.14+0.31*light);}
            if m.y==5 {col+=gold*0.24*insert;}
            last=t;
            break;
        }
        t+=max(m.x*0.81,0.00023);
    }
    let trail=fxTrail(o,d,vec3f(-0.184-slide,0.263,0),vec3f(0.084,0.263,0));
    if trail.z<last+0.015 {
        col+=gold*fxGlow(trail.x,0.020)*0.33*insert;
    }
    for(var i=0;i<47;i++){
        let k=f32(i);
        let seed=hash21(vec2f(k,9));
        let life=fract(0.716*time+k*0.618);
        let pos=fxPolar(6.283*life+3.11*k)*(0.041+0.14*seed);
        let point=vec3f(-0.26+0.37*life,0.263+pos.x,pos.y)-o;
        if dot(point,d)<last {
            col+=mix(emerald,gold,seed)*fxStar(point,d,0.0031)*sin(life*3.14159);
        }
    }
    let tip=vec3f(0.187,0.376+0.079*unlock,0.101)-o;
    if dot(tip,d)<last+0.053 {col+=emerald*fxStar(tip,d,0.018)*unlock;}
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(turnKey(ro,normalize(rd+footprint),time) + turnKey(ro,normalize(rd-footprint),time));
}
