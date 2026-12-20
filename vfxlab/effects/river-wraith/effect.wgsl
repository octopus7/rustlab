fn floatHeight(t:f32)->f32 {
    return 4.733+0.227*sin(1.921*t);
}
fn hand(t:f32,side:f32)->vec3f {
    return vec3f(side*(2.14+0.267*sin(t*1.717+side)),3.121+0.369*cos(t*2.71+side),1.041);
}
fn cloak(p:vec3f,t:f32)->vec2f {
    let side=select(-1.0,1.0,p.x>0.0);
    let h=floatHeight(t);
    let v=p-vec3f(0,h,0);
    let q=vec3f(abs(v.x),v.yz);
    let hood=length(v*vec3f(0.917,0.797,0.991))-1.149;
    let mask=length((v-vec3f(0,-0.147,0.594))*vec3f(1.043,0.874,1.0))-0.971;
    let cowl=max(hood,-mask)*0.89;
    let face=length((v-vec3f(0,-0.123,0.267))*vec3f(1.134,1.031,1.0))-0.891;
    let eye=length(vec3f(fxRotate(-0.31)*(q.xy-vec2f(0.341,-0.143)),q.z-1.041)*vec3f(0.514,1.481,0.831))-0.109;
    let a=atan2(p.z,p.x+0.00001);
    let r=length(p.xz);
    let u=clamp(-v.y/4.57,0.0,1.0);
    let wave=sin(9.0*a+u*5.61+t*2.121);
    let fold=0.132*wave+0.091*sin(a*13.0-4.191*t);
    let width=0.921+1.276*u*u+fold*(0.37+u);
    let cloth=max(abs(r-width)-0.114,max(v.y+0.831,0.27-p.y+0.211*wave));
    let sleeve=fxRod(p,vec3f(side*0.761,h-0.931,0),hand(t,side))-0.211-0.187*clamp(abs(p.x)-0.591,0.0,1.784);
    let collar=length(vec2f(r-1.077,v.y+0.918+0.241*(1.0-abs(p.x))))-0.091;
    let jewel=length(v-vec3f(0,-1.221,1.151))-0.227;
    var hit=vec2f(min(cowl,min(cloth*0.467,sleeve)),1.0);
    if(face<hit.x){hit=vec2f(face,2.0);}
    if(eye*0.61<hit.x){hit=vec2f(eye*0.61,3.0);}
    if(min(collar,jewel)<hit.x){hit=vec2f(min(collar,jewel),4.0);}
    return hit;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let yaw=0.561+0.371*cos(1.741*time);
    let xz=fxRotate(yaw)*ro.xz;
    let ray=fxRotate(yaw)*rd.xz;
    let o=vec3f(xz.x,ro.y,xz.y)*10.276;
    let d=vec3f(ray.x,rd.y,ray.y);
    var col=fxFloor(o,d,vec3f(0.014,0.194,0.331),2.916);
    var end=100.0;
    if(d.y< -0.0001){
        end=-o.y/d.y;
        let q=o.xz+end*d.xz;
        let n=fbm(q*3.11+time*0.513);
        let r=length(q);
        let ripple=pow(0.5+0.5*cos(14.172*r+4.17*n-6.141*time),5.0);
        col+=vec3f(0.061,0.621,0.824)*ripple*exp(-0.106*r*r);
    }
    let b=boxRange(o,d,vec3f(-3,0,-2.97),vec3f(3.0,6.61,2.813));
    var s=b.x;
    for(var i=0;i<152 && s<min(end,b.y);i++){
        let p=o+d*s;
        let m=cloak(p,time);
        if(m.x<0.0026){
            end=s;
            let e=vec2f(0.005,-0.005);
            let n=normalize(e.xyy*cloak(p+e.xyy,time).x+e.yxy*cloak(p+e.yxy,time).x+
                e.yyx*cloak(p+e.yyx,time).x+e.xxx*cloak(p+e.xxx,time).x);
            let r=reflect(d,n);
            let rim=pow(clamp(1.0+dot(n,d),0.0,1.0),1.771);
            let grain=fbm3(p*vec3f(4.37,1.417,4.37)+vec3f(0,4.71*time,0));
            let flow=exp(-31.0*abs(grain-0.611));
            let shine=pow(max(0.0,dot(r,normalize(vec3f(0.536,0.779,0.511)))),17.0);
            let cloth=mix(vec3f(0.011,0.093,0.297),vec3f(0.057,0.587,0.681),grain);
            col=cloth*(0.823+0.431*n.y)+vec3f(0.417,0.971,1.0)*(0.623*rim+0.431*flow+0.731*shine);
            if(m.y==2.0){col=vec3f(0.007,0.019,0.071)+vec3f(0.013,0.047,0.114)*rim;}
            if(m.y==3.0){col=vec3f(0.43,1.0,0.713);}
            if(m.y==4.0){col=fxBrass(n,d,vec3f(1.0,0.677,0.244));}
            break;
        }
        s+=0.691*m.x;
    }
    for(var j=0;j<2;j++){
        let side=select(-1.0,1.0,j==0);
        let pos=hand(time,side)+vec3f(0,0.721,0.161);
        let gap=fxRay(pos-o,d);
        if(dot(pos-o,d)<end+0.491){
            col+=vec3f(0.171,1.0,0.561)*(fxGlow(gap,0.367)+fxStar(pos-o,d,0.043));
        }
        let eye=vec3f(side*0.341,floatHeight(time)-0.143,1.041);
        if(dot(eye-o,d)<end+0.31){
            col+=vec3f(0.073,0.871,0.579)*fxGlow(fxRay(eye-o,d),0.137);
        }
        for(var i=0;i<47;i++){
            let k=f32(i);
            let u=fract(time*0.746+0.618034*k);
            let a=k*4.774+2.13*time;
            let delta=pos+vec3f(0.311*cos(a),1.361*u,0.311*sin(a))-o;
            let r=fxRay(delta,d);
            if(r<0.41 && dot(delta,d)<end){col+=vec3f(0.211,0.941,0.591)*fxGlow(r,0.029)*(1.0-u);}
        }
    }
    for(var j=0;j<73;j++){
        let k=f32(j);
        let u=fract(time*0.561+0.618034*k);
        let xzDrop=fxPolar(5.17*k+time*0.417)*(2.011+1.231*u);
        let delta=vec3f(xzDrop.x,2.041*4.0*u*(1.0-u)*hash21(vec2f(k,43.1)),xzDrop.y)-o;
        let r=fxRay(delta,d);
        if(r<0.471 && dot(delta,d)<end){
            col+=vec3f(0.177,0.749,1.0)*fxGlow(r,0.031)*sin(u*3.14159);
        }
    }
    return col;
}
