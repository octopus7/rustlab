const gold=vec3f(0.95,0.54,0.09);
const red=vec3f(0.78,0.052,0.036);
const vellum=vec3f(0.94,0.72,0.44);

fn crease(p:vec2f,t:f32)->f32 {
    return 0.019*cos(15.0*p.y+t*2.4)+0.007*sin(19.0*p.x+5.0*p.y+1.8*t);
}

fn scroll(p:vec3f,t:f32,w:f32,seal:f32)->vec2f {
    let z=p.z-crease(p.xy,t);
    let page=fxBox(vec3f(p.xy,z),vec3f(0.222,w,0.0024))*0.72;
    var closest=vec2f(page,1);
    let u=abs(p.x);
    let v=vec2f(abs(p.y)-w,p.z-crease(vec2f(p.x,sign(p.y)*w),t)-0.03);
    let r=length(v);
    let roll=max(r-0.034,u-0.229);
    let cap=max(r-0.041,abs(u-0.236)-0.009);
    let shaft=max(r-0.019,u-0.287);
    let pearl=length(vec2f(u-0.293,r))-0.024;
    let stripe=max(r-0.025,abs(u-0.261)-0.005);
    if roll<closest.x {closest=vec2f(roll,2);}
    let trim=min(min(cap,shaft),stripe);
    if trim<closest.x {closest=vec2f(trim,3);}
    if pearl<closest.x {closest=vec2f(pearl,4);}
    if seal>0.001 {
        let q=p.xy+vec2f(-0.121,0.127);
        let scallop=cos(12.0*atan2(q.y,q.x));
        let wax=max(length(q)-(0.049+0.002*scallop)*seal,abs(z-0.006)-0.007);
        if wax<closest.x {closest=vec2f(wax,5);}
    }
    return vec2f(closest.x*0.82,closest.y);
}

fn inscription(p:vec2f)->f32 {
    let uv=(p+vec2f(0.001,0.002))/vec2f(0.0395,0.0475);
    let id=round(uv);
    let x=uv-id;
    let seed=hash21(id);
    let slant=(seed-0.5)*0.66;
    let main=abs(x.x-0.05-slant*x.y);
    let ring=abs(length(x-vec2f(0.0,0.14))-0.177);
    let bar=abs(x.y+0.105+0.18*x.x*sign(seed-0.52));
    let arch=abs(x.x+0.21+0.53*x.y);
    let dash=abs(x.y-0.27);
    var mark=max(main-0.045,abs(x.y)-0.345);
    if seed>0.62 {mark=min(mark,ring-0.032);}
    if seed<0.49 {mark=min(mark,max(arch-0.028,abs(x.y)-0.24));}
    if seed>0.32 {mark=min(mark,max(bar-0.035,abs(x.x)-0.30));}
    if seed<0.36 {mark=min(mark,max(dash-0.024,abs(x.x)-0.25));}
    return 1.0-smoothstep(-0.009,0.033,mark);
}

fn decree(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let theta=fxRotate(0.58*sin(1.41*t));
    let tilt=fxRotate(0.12*cos(1.6*t));
    let a=theta*ro.xz;
    let b=theta*rd.xz;
    let o=vec3f(tilt*vec2f(a.x,ro.y-0.319-0.018*sin(t*2.1)),a.y);
    let d=vec3f(tilt*vec2f(b.x,rd.y),b.y);
    let u=fract(t/5.9);
    let extend=smoothstep(0.02,0.25,u)*(1.0-smoothstep(0.81,1.0,u));
    let w=0.052+0.187*extend;
    let seal=smoothstep(0.59,0.66,u)*(1.0-smoothstep(0.79,0.86,u));
    let sweep=0.21-0.421*smoothstep(0.09,0.594,u);
    let bounds=boxRange(o,d,vec3f(-0.326,-w-0.051,-0.04),vec3f(0.326,w+0.051,0.103));
    var depth=8.0;
    var col=fxFloor(ro,rd,red*0.094,0.3);
    var k=bounds.x;
    for(var j=0;j<112 && k<bounds.y;j++){
        let p=o+d*k;
        let hit=scroll(p,t,w,seal);
        if hit.x<0.00033 {
            depth=k;
            let e=vec2f(0.00051,-0.00051);
            let n=normalize(e.xyy*scroll(p+e.xyy,t,w,seal).x+e.yyx*scroll(p+e.yyx,t,w,seal).x
                           +e.yxy*scroll(p+e.yxy,t,w,seal).x+e.xxx*scroll(p+e.xxx,t,w,seal).x);
            let page=abs(p.xy);
            let paper=fbm3(vec3f(p.xy*39.1,p.z*14.0));
            let bright=0.54+0.33*paper+0.17*n.x;
            col=vellum*bright;
            if hit.y<1.5 {
                let line=abs(abs(page.x-0.199)-0.005);
                if page.x>0.204 || abs(page.y-0.207)<0.003 || line<0.0017 {col=red*bright;}
                if page.x<0.18 && p.y> -0.118 && p.y<0.109 {
                    let stroke=inscription(p.xy)*smoothstep(sweep-0.015,sweep,p.y);
                    col=mix(col,vec3f(0.31,0.04,0.025),stroke);
                    col+=gold*2.1*fxGlow(p.y-sweep,0.012)*stroke;
                }
                if page.x<0.18 {
                    let v=fxFold(p.xy-vec2f(0,0.155),8.0);
                    let r=length(v.xy);
                    let crest=abs(abs(v.x-0.022)*0.37+abs(v.y)-0.007);
                    let lines=abs(abs(p.y-0.154)-0.007);
                    if (r>0.066 && lines<0.0017) || abs(r-0.048)<0.002 || crest<0.0016 {col=red;}
                    if p.x<0.037 && abs(p.y+0.156)<0.018 && sweep< -0.134 {
                        let swirl=abs(p.y+0.159+0.006*sin(p.x*137.0)-0.007*cos(p.x*62.0));
                        if swirl<0.0027 {col=vec3f(0.24,0.035,0.016);}
                    }
                }
                col+=gold*fxGlow(sweep-p.y,0.0032)*extend;
            }else if hit.y<2.5 {
                let weave=0.74+0.19*paper+0.086*cos(8.0*p.x+8.0*w);
                col=vellum*weave*(0.63+0.32*n.z);
                if page.x>0.194 {col=red*weave;}
            }else if hit.y<3.5 {col=fxBrass(n,d,gold)+gold*0.092;}
            else if hit.y<4.5 {col=fxBrass(n,d,red)+red*0.42;}
            else {
                let v=fxFold(p.xy-vec2f(0.121,-0.127),6.0);
                let signet=abs(abs(v.x-0.018*seal)*0.43+abs(v.y)-0.007*seal);
                col=red*(0.71+0.23*n.y);
                if abs(length(v.xy)-0.038*seal)<0.002 || signet<0.0017 {col=gold;}
            }
            break;
        }
        k+=0.82*hit.x;
    }
    for(var i=0;i<4;i++){
        let v=vec2f(select(0.293,-0.293,i%2==0),select(-w,w,i>1));
        let p=vec3f(v,crease(v,t)+0.03)-o;
        if dot(p,d)<depth+0.031 {
            col+=gold*fxStar(p,d,0.0026+0.0018*cos(f32(i)+2.6*t));
        }
    }
    for(var j=0;j<39;j++){
        let f=f32(j);
        let phase=fract(0.84*t+f*0.617);
        let q=vec3f(0.49*sin(f*8.5)*0.5,sweep+0.17*phase,0.024+0.106*phase);
        if dot(q-o,d)<depth {
            col+=gold*fxGlow(fxRay(q-o,d),0.0024)*sin(3.14159*phase)*extend;
        }
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.25;
    return 0.5*(decree(ro,normalize(rd+delta),time)+decree(ro,normalize(rd-delta),time));
}
