const crimson=vec3f(0.83,0.035,0.021);
const gold=vec3f(1.0,0.59,0.106);
const umber=vec3f(0.16,0.035,0.028);
const pearl=vec3f(0.96,0.78,0.56);

fn path(u:f32)->vec3f {
    return vec3f(-0.277+0.491*u,0.051+0.339*u,-0.096*sin(fxTau*u));
}
fn transverse(u:f32)->vec2f {
    return normalize(vec2f(0.603*cos(fxTau*u),0.491));
}
fn cloak(p:vec3f,walk:f32)->vec2f {
    let theta=atan2(p.z,p.x);
    let radius=length(vec2f(p.x,p.z+0.009));
    let fold=0.061-0.315*p.y+0.004*sin(7.0*theta+0.52*sin(walk));
    let coat=max(radius-fold,max(0.015+0.003*cos(theta*5.0)-p.y,p.y-0.108));
    let hood=length(vec3f(p.x,(p.y-0.131)*0.89,p.z-0.002))-0.04;
    let face=length(vec3f(p.x,p.y-0.128,p.z-0.022))-0.029;
    let band=length(vec2f(radius-0.039,p.y-0.098))-0.006;
    let scarf=fxRod(p,vec3f(0.011,0.101,-0.024),vec3f(0.023*sin(0.51*walk),0.088,-0.107))-0.007;
    let sleeve=fxRod(p,vec3f(0.018,0.094,0),vec3f(0.036,0.082,0.053))-0.012;
    var hit=vec2f(min(min(coat,hood),sleeve),1);
    if face<hit.x {hit=vec2f(face,2);}
    if min(band,scarf)<hit.x {hit=vec2f(min(band,scarf),3);}
    let toe=length(vec3f(abs(p.x)-0.019,p.y-0.008,p.z-0.008-0.023*sign(p.x)*cos(walk)))-0.012;
    if toe<hit.x {hit=vec2f(toe,2);}
    return vec2f(0.62*hit.x,hit.y);
}
fn shrine(p:vec3f)->vec2f {
    let x=abs(p.x);
    let post=length(vec2f(x-0.094,p.z))-0.011;
    let column=max(post,abs(p.y-0.105)-0.121);
    let sandal=max(post-0.005,abs(p.y-0.021)-0.024);
    let beam=fxBox(p-vec3f(0,0.173,0),vec3f(0.121,0.007,0.013));
    let roof=fxBox(p-vec3f(0,0.215+1.4*x*x,0),vec3f(0.135,0.012,0.023));
    let cap=fxBox(p-vec3f(0,0.227+1.4*x*x,0),vec3f(0.14,0.005,0.028));
    let bell=length(vec3f(p.x,(p.y-0.186)*0.73,p.z))-0.021;
    let body=min(min(column,beam),roof);
    let trim=min(min(sandal,cap),bell);
    return vec2f(min(body,trim)*0.81,select(1.0,3.0,trim<body));
}
fn local(p:vec3f,n:vec2f)->vec3f {
    return vec3f(dot(p.xz,n),p.y,dot(p.xz,vec2f(n.y,-n.x)));
}

fn road(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let spin=fxRotate(0.089*cos(0.81*t));
    let a=spin*ro.xz;
    let b=spin*rd.xz;
    let o=vec3f(a.x,ro.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let phase=fract(t/5.91);
    let run=clamp((phase-0.027)/0.851,0.0,1.0);
    let walk=run*14.0*3.14159;
    let reveal=smoothstep(0.0,0.059,phase)*(1.0-smoothstep(0.907,0.999,phase));
    let finish=smoothstep(0.72,0.866,phase)*(1.0-smoothstep(0.931,1.0,phase));
    var col=fxFloor(ro,rd,crimson*0.143,0.364);
    var depth=7.0;
    for(var j=0;j<15;j++){
        let u=f32(j)/14.0;
        let offset=run-u;
        let turn=transverse(u);
        let lift=1.0-smoothstep(-0.39,-0.079,offset)*reveal;
        let wobble=sin(3.4*t+7.1*u);
        let mid=path(u)+vec3f(0,0.009*lift*wobble*select(1.0,0.0,j==14),0);
        let size=select(vec3f(0.079,0.010,0.02)*(1.0-lift*0.1),vec3f(0.123,0.014,0.052),j==14);
        let q=local(o-mid,turn);
        let v=local(d,turn);
        let h=boxRange(q,v,-size,size);
        if h.y<h.x || h.x>=depth {continue;}
        depth=h.x;
        let p=q+v*h.x;
        let f=abs(p)/size;
        let marble=fbm3(p*37.0+vec3f(u));
        let seam=1.0-max(min(f.x,f.y),max(min(f.y,f.z),min(f.x,f.z)));
        let trim=abs(abs(f.x-0.73)-0.067);
        let pulse=exp(-24.0*abs(offset))*reveal;
        col=mix(umber,pearl,smoothstep(-0.14,0.03,offset)*reveal)*(0.29+0.37*marble);
        if f.y>0.99 {
            if f.x<0.66 {col=crimson*(0.35+0.46*marble);}
            col+=gold*fxGlow(trim,0.045);
        }
        if f.x>0.99 {col+=gold*fxGlow(f.z+f.y-0.63,0.093);}
        col+=gold*(0.39*fxGlow(seam,0.083)+0.33*pulse);
    }
    let gate=path(1.0)+vec3f(0.017,0.014,-0.023);
    let n=transverse(1.0);
    let u=local(o-gate,n);
    let v=local(d,n);
    let box=boxRange(u,v,vec3f(-0.146,-0.024,-0.035),vec3f(0.146,0.269,0.035));
    var k=box.x;
    for(var j=0;j<65 && k<min(box.y,depth);j++){
        let p=u+v*k;
        let h=shrine(p);
        if h.x<0.00041 {
            depth=k;
            let e=vec2f(0.00057,-0.00057);
            let normal=normalize(e.xyy*shrine(p+e.xyy).x+e.yyx*shrine(p+e.yyx).x
                                +e.yxy*shrine(p+e.yxy).x+e.xxx*shrine(p+e.xxx).x);
            let shade=select(crimson,gold,h.y>1.5);
            col=fxBrass(normal,v,shade)+shade*0.18+gold*finish*0.21;
            break;
        }
        k+=0.84*h.x;
    }
    let pos=path(run)+vec3f(0,0.016+0.012*abs(sin(walk)),0);
    let direction=transverse(run);
    let body=local(o-pos,direction);
    let ray=local(d,direction);
    let scale=max(0.008,0.84*reveal);
    let area=boxRange(body,ray,vec3f(-0.069,-0.01,-0.126)*scale,vec3f(0.069,0.189,0.071)*scale);
    k=area.x;
    for(var j=0;j<84 && k<min(area.y,depth);j++){
        let p=(body+ray*k)/scale;
        let h=cloak(p,walk);
        if h.x<0.00038 {
            depth=k;
            let e=vec2f(0.00053,-0.00053);
            let normal=normalize(e.xyy*cloak(p+e.xyy,walk).x+e.yyx*cloak(p+e.yyx,walk).x
                                +e.yxy*cloak(p+e.yxy,walk).x+e.xxx*cloak(p+e.xxx,walk).x);
            col=crimson*(0.53+0.32*normal.y-0.19*normal.x);
            if p.y<0.035 && abs(p.y-0.029)<0.003 {col=gold;}
            if h.y>1.5 {
                col=umber*0.32;
                if abs(p.y-0.13)<0.004 && abs(abs(p.x)-0.012)<0.003 {col=gold*2.3;}
            }
            if h.y>2.5 {col=fxBrass(normal,ray,gold)+0.23*gold;}
            break;
        }
        k+=h.x*0.83*scale;
    }
    let lantern=vec3f(0.036,0.064+0.006*cos(walk),0.062)*scale;
    if dot(lantern-body,ray)<depth+0.013 {col+=gold*fxStar(lantern-body,ray,0.0084)*reveal;}
    let bell=gate+vec3f(0,0.186,0);
    for(var m=-1;m<=1;m+=2){
        let branch=bell+vec3f(n.x*0.118*f32(m),0.044,n.y*0.118*f32(m));
        if dot(branch-o,d)<depth+0.039 {col+=gold*fxStar(branch-o,d,0.0033);}
    }
    col+=gold*fxStar(bell-o,d,0.003+0.012*finish)*(0.29+finish);
    for(var j=0;j<50;j++){
        let f=f32(j);
        let h=fract(t*0.514+f*0.628173);
        let near=clamp(run-0.32*h,0.0,1.0);
        let p=path(near)+vec3f(0.069*sin(f*2.14),h*0.159,0.071*cos(f*2.14));
        let q=mix(p,bell+vec3f(0.132*sin(f*2.12),-0.239*h,0.151*cos(f*2.12)),finish);
        if dot(q-o,d)<depth {col+=gold*fxGlow(fxRay(q-o,d),0.0027)*sin(3.14159*h)*(0.61+finish)*reveal;}
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let v=(dpdx(rd)-dpdy(rd))*0.25;
    return 0.5*(road(ro,normalize(rd+v),time)+road(ro,normalize(rd-v),time));
}
