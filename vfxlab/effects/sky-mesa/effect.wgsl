fn island(p:vec3f,t:f32)->vec2f{
    let terrain=fbm3(vec3f(p.xz*8.0,1.31));
    let r=length(p.xz);
    let side=r-0.289-0.036*terrain;
    let bottom=0.092+0.61*r+0.061*terrain-0.022*sin(p.x*39.0)*cos(p.z*37.0)-p.y;
    let plateau=p.y-0.378-0.017*terrain;
    let cliff=max(max(side,plateau),0.69*bottom);
    var hit=vec2f(cliff,select(0.0,1.0,plateau>max(bottom,side) && p.y>0.372));
    let q=fxFold(p.xz,8.0);
    let x=q.x-0.149;
    let h=p.y-0.391;
    let column=vec2f(x,q.y);
    let band=max(abs(r-0.151)-0.044,abs(h-0.016)-0.014);
    let height=0.186-0.097*select(0.0,1.0,i32(q.z)%4==1);
    let pillar=max(length(column)-0.015,h-height);
    let foot=max(length(column)-0.024,abs(h-0.043)-0.011);
    let cap=max(length(column)-0.025,abs(h-height+0.009)-0.011);
    let bridge=max(abs(r-0.149)-0.031,abs(h-0.201)-0.014);
    let lintel=max(bridge,0.061-0.7071*abs(p.x-p.z));
    let ruins=max(-h,min(min(band,lintel),min(min(pillar,foot),cap)))-0.002;
    if ruins<hit.x {hit=vec2f(ruins,2);}
    let prism=fxFold(fxRotate(0.77*t)*p.xz,5.0);
    let star=(prism.x+abs(h-0.191-0.037*sin(1.73*t))*0.41-0.034)*0.85;
    if star<hit.x {hit=vec2f(star,3);}
    return hit;
}

fn landscape(p:vec3f,n:vec3f,d:vec3f,id:f32,t:f32)->vec3f{
    let sun=normalize(vec3f(-0.37,0.84,0.36));
    let light=0.41+0.71*max(dot(n,sun),0.0);
    let cream=vec3f(0.86,0.76,0.59);
    let jade=vec3f(0.17,0.91,0.74);
    let layers=fbm3(p*vec3f(47,93,36));
    let grain=noise3(p*283.0);
    let stone=mix(vec3f(0.16,0.136,0.151),vec3f(0.64,0.49,0.37),layers);
    let band=sin(171.0*p.y+2.9*noise3(p*27.0));
    var col=stone*(0.67+0.31*grain+0.13*band)*light;
    if id==1.0 {
        let moss=mix(vec3f(0.123,0.35,0.139),vec3f(0.46,0.68,0.17),layers);
        let path=length(p.xz);
        col=moss*(0.67+0.51*grain)*light;
        let flow=fxFold(fxRotate(-0.94)*p.xz,4.0);
        let stream=1.0-smoothstep(0.015,0.026,abs(flow.y));
        let ripple=sin(136.0*flow.x+6.7*t+1.98*layers);
        let pool=max(1.0-smoothstep(0.074,0.106,path),stream);
        col=mix(col,jade*(0.7+0.23*grain+0.13*ripple),pool);
    }
    if id==2.0 {
        col=cream*light*(0.63+0.57*layers);
        let gold=vec3f(1,0.63,0.21);
        col+=gold*(fxGlow(p.y-0.592,0.003)+fxGlow(p.y-0.433,0.002));
        col+=jade*max(0.0,dot(n,normalize(vec3f(0,0.581,0)-p)))*0.26;
    }
    if id==3.0 {
        col=fxBrass(n,d,jade)+jade*0.8;
    }
    if id==0.0 {
        let seam=abs(layers-0.34);
        let phase=0.5+0.5*cos(39.0*p.y-4.3*t);
        col+=jade*fxGlow(seam,0.014)*phase*0.36;
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let yaw=fxRotate(0.174*time);
    let lift=0.037*sin(time*1.43);
    let o=vec3f(yaw*ro.xz,ro.y-lift).xzy;
    let d=vec3f(yaw*rd.xz,rd.y).xzy;
    let box=boxRange(o,d,vec3f(-0.36,0.023,-0.36),vec3f(0.36,0.753,0.36));
    let teal=vec3f(0.19,0.81,0.81);
    let foam=vec3f(0.69,0.98,1.0);
    var z=box.x;
    var depth=6.0;
    var col=fxFloor(ro,rd,teal*0.21,0.38);
    for(var i=0;i<141 && z<box.y;i++){
        let p=o+z*d;
        let hit=island(p,time);
        if hit.x<0.00029 {
            let e=vec2f(0.00064,-0.00064);
            let n=normalize(e.xyy*island(p+e.xyy,time).x+e.yyx*island(p+e.yyx,time).x
                +e.yxy*island(p+e.yxy,time).x+e.xxx*island(p+e.xxx,time).x);
            col=landscape(p,n,d,hit.y,time);
            depth=z;
            break;
        }
        z+=hit.x*0.61;
    }
    for(var j=0;j<29;j++){
        let k=f32(j);
        let seed=hash21(vec2f(k,77));
        let f=fract(0.21*time+hash21(vec2f(78,k)));
        let pos=fxPolar(k*2.4+f*0.77)*(0.12+0.19*seed);
        let at=vec3f(pos.x,0.035+f*(0.14+0.16*seed),pos.y);
        let size=(0.011+0.021*seed)*sin(f*3.14159);
        let local=o-at;
        let spin=fxRotate(k*2.74+time);
        let u=vec3f(spin*local.xy,local.z);
        let v=vec3f(spin*d.xy,d.z);
        let shape=vec3f(1,0.74,0.93)*size;
        let hit=boxRange(u,v,-shape,shape);
        if hit.x<hit.y && hit.x<depth {
            let q=u+hit.x*v;
            let ore=fbm3(q*97.0);
            col=mix(vec3f(0.16,0.19,0.22),vec3f(0.39,0.36,0.32),ore);
            col+=teal*fxGlow(q.y+0.24*q.x,0.0016)*0.68;
            depth=hit.x;
        }
    }
    let pool=fxPlane(o,d,vec3f(0,1,0),0.014-lift);
    if pool>0.0 && pool<depth {
        let r=length((o+d*pool).xz);
        let pulse=cos(121.0*r+6.4*time);
        col+=teal*(fxGlow(r-0.229,0.006)+0.13*(1.0+pulse)*exp(-7.2*abs(r-0.229)));
    }
    for(var i=0;i<4;i++){
        let origin=f32(i)*1.570796+0.94;
        var prev=vec3f(0);
        var spray=vec3f(0);
        for(var j=0;j<=36;j++){
            let f=f32(j)/36.0;
            let dir=fxPolar(origin-1.61*(1.0-f)*(1.0-f));
            let radius=0.229+0.12*sin(f*3.14159)+0.087*f-0.056*pow(f,12.0);
            let y=mix(0.014-lift,0.397,f)+0.083*pow(f,3.0)*sin(f*3.14159);
            let point=vec3f(dir.x*radius,y,dir.y*radius);
            if j>0 {
                let hit=fxTrail(o,d,prev,point);
                if hit.z<depth && hit.x<0.042 {
                    let p=o+d*hit.z;
                    let phase=f-(1.0-hit.y)/36.0;
                    let pulse=pow(0.5+0.5*cos(27.9*phase-6.7*time),4.0);
                    let ripple=fbm3(vec3f(p.xz*57.0,phase*23.0-time*6.2));
                    let blend=fxGlow(hit.x,0.009+0.0038*pulse)*(1.0-smoothstep(0.022,0.042,hit.x));
                    let veil=mix(teal,foam,ripple)*(0.37+1.14*pulse)*blend*(0.46+ripple);
                    spray=max(spray,veil+teal*fxGlow(hit.x,0.0031)*0.51);
                }
            }
            let f0=fract(0.53*time+hash21(vec2f(f,origin)));
            let theta=origin-1.61*(1.0-f0)*(1.0-f0);
            let xz=fxPolar(theta+0.08*sin(137.0*f))*(0.235+0.149*sin(3.14159*f0)+0.085*f0);
            let drop=vec3f(xz.x,mix(0.014-lift,0.402,f0),xz.y);
            if dot(drop-o,d)<depth {col+=foam*fxGlow(fxRay(drop-o,d),0.0027)*sin(f0*3.14159);}
            prev=point;
        }
        col+=spray;
    }
    let star=vec3f(0,0.582+0.037*sin(1.73*time),0);
    if dot(star-o,d)<depth+0.034 {col+=teal*fxStar(star-o,d,0.015);}
    return col;
}
