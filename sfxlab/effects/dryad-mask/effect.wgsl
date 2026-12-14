// Convex birch shell carved around the cheekbones, with negative space
// behind the eyes and a swept wood-grain crest.
fn relic(p:vec3f,t:f32)->vec2f {
    let u=vec3f(abs(p.x),p.y,p.z);
    let z=length(vec3f(u.x-0.017,u.y*0.76,u.z*1.15))-0.172;
    let crossSection=(u.y-0.051)*0.042;
    let form=max(z-crossSection,-u.z-0.055);
    let jaw=max(0.78*u.x-0.132-0.41*u.y,-u.y-0.208);
    let mask=max(form,jaw);
    let eye=fxRotate(-0.34)*vec2f(u.x-0.072,u.y+0.009);
    let socket=abs(eye.y)+0.48*abs(eye.x)-0.031;
    let shell=max(max(mask,-0.041-z),-max(socket,0.042-p.z));
    var result=vec2f(shell*0.68,1.0);
    let ridge=fxRod(u,vec3f(0,0.096,0.127),vec3f(0,-0.076,0.170))-0.022;
    let brow=fxRod(u,vec3f(0.029,0.039,0.138),vec3f(0.147,0.097,0.049))-0.019;
    if min(ridge,brow)<result.x {result=vec2f(min(ridge,brow),1.0);}
    let gem=dot(abs(u-vec3f(0,0.108,0.137)),vec3f(0.82,0.52,0.76))-0.034;
    if gem<result.x {result=vec2f(gem,2);}
    let blink=pow(0.5+0.5*sin(2.7*t),41.0);
    let eyeOrb=length((u-vec3f(0.074,-0.008,0.074))*vec3f(0.92,1.43+4.1*blink,1))-0.046;
    if eyeOrb<result.x {result=vec2f(eyeOrb,3);}
    let base=vec3f(0.101,0.095,0);
    let a=vec3f(0.242,0.153,0.012);
    let b=vec3f(0.272,0.282,-0.067);
    let c=vec3f(0.197,0.366,-0.099);
    let horn=min(fxRod(u,base,a)-0.037+0.013*smoothstep(0.10,0.24,u.x),
                 fxRod(u,a,b)-0.027+0.014*smoothstep(0.15,0.28,u.y));
    let tine=min(fxRod(u,b,c)-0.014+0.013*smoothstep(0.28,0.37,u.y),
                 fxRod(u,mix(a,b,0.51),vec3f(0.344,0.244,0.063))-0.019+0.017*smoothstep(0.24,0.35,u.x));
    let twig=fxRod(u,mix(base,a,0.63),vec3f(0.160,0.25,0.094))-0.023+0.021*smoothstep(0.14,0.25,u.y);
    if min(horn,min(tine,twig))<result.x {result=vec2f(min(horn,min(tine,twig)),4.0);}
    let ray=fxRotate(-0.24-0.174*sin(2.14*t))*vec2f(u.x-0.158,u.y-0.099);
    let section=max(-ray.x,ray.x-0.205);
    let profile=abs(ray.y)-0.047*sin(3.14159*clamp(ray.x/0.205,0,1));
    let ear=max(section,max(profile,abs(u.z-0.081+0.29*ray.x-0.48*abs(ray.y))-0.009));
    if ear<result.x {result=vec2f(ear,5);}
    return result;
}

fn visage(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let center=vec3f(0,0.318+0.023*cos(t*1.79),0);
    let spin=fxRotate(0.47*sin(1.35*t));
    let rotate=fxRotate(0.112*sin(t*1.6));
    let a=spin*(ro-center).xz;
    let b=spin*rd.xz;
    let o=vec3f(rotate*vec2f(a.x,ro.y-center.y),a.y);
    let d=vec3f(rotate*vec2f(b.x,rd.y),b.y);
    let bounds=boxRange(o,d,vec3f(-0.401,-0.252,-0.173),vec3f(0.401,0.402,0.223));
    var z=bounds.x;
    var stop=6.0;
    let spirit=vec3f(0.26,1.0,0.61);
    let leaf=vec3f(0.12,0.58,0.35);
    let brass=vec3f(1.0,0.59,0.143);
    var col=fxFloor(ro,rd,leaf*0.19,0.30);
    for(var i=0;i<111 && z<bounds.y;i++) {
        let p=o+d*z;
        let m=relic(p,t);
        if m.x<0.00041 {
            stop=z;
            let e=vec2f(0.00059,-0.00059);
            let n=normalize(e.xyy*relic(p+e.xyy,t).x+e.yyx*relic(p+e.yyx,t).x
                +e.yxy*relic(p+e.yxy,t).x+e.xxx*relic(p+e.xxx,t).x);
            let edge=pow(clamp(1.0+dot(n,d),0.0,1.0),2.0);
            let light=0.29+0.62*max(0.0,dot(n,normalize(vec3f(-0.63,0.88,0.48))));
            let grain=fbm3(vec3f(p.x*27.0,p.y*151.0,p.z*51.0));
            let cheek=vec2f(abs(p.x),p.y);
            let eye=fxRotate(-0.34)*(cheek-vec2f(0.072,-0.009));
            let stamp=abs(abs(eye.y)+0.48*abs(eye.x)-0.041);
            let trace=abs(cheek.x-(0.091+0.1*cheek.y));
            col=mix(vec3f(0.41,0.19,0.053),vec3f(1.0,0.91,0.66),grain)*light;
            if p.z>0.057 {
                let path=min(stamp,max(abs(cheek.y+0.098)-0.055,trace));
                col=mix(col,fxBrass(n,d,brass),1.0-smoothstep(0.002,0.004,path));
                col+=spirit*0.29*fxGlow(path,0.0019)*pow(0.5+0.5*sin(t*4.1+cheek.y*29.0),3.0);
            }
            if m.y==2.0 {col=fxBrass(n,d,spirit)+spirit*0.53;}
            if m.y==3.0 {col=spirit*1.31*(0.27+0.64*pow(0.5+0.5*sin(t*3.7),0.33));}
            if m.y==4.0 {col=mix(vec3f(0.63,0.25,0.071)*light,fxBrass(n,d,brass),grain);}
            if m.y==5.0 {
                let q=fxRotate(-0.24-0.174*sin(2.14*t))*vec2f(abs(p.x)-0.158,p.y-0.099);
                let veins=pow(0.5+0.5*cos(q.x*244.0-abs(q.y)*211.0),8.0);
                col=leaf*light+vec3f(0.36,0.33,0.064)*(grain+0.42*veins)+brass*fxGlow(q.y,0.0015);
            }
            if p.z>0.073 && m.y==1.0 {
                let scroll=abs(cheek.y-0.13+0.46*cheek.x-0.049*sin(cheek.x*19.0));
                let circles=max(abs(scroll-0.013),cheek.x-0.121);
                let mouth=abs(p.y+0.121-0.052*sin(cheek.x*13.0));
                let chin=abs(p.y+0.183-0.66*cheek.x);
                let stripe=min(min(circles,chin),max(mouth,cheek.x-0.044));
                col+=brass*fxGlow(stripe,0.00167)*0.52;
            }
            col+=brass*0.27*edge;
            break;
        }
        z+=0.91*m.x;
    }
    for(var i=0;i<2;i++){
        let side=select(1.0,-1.0,i==0);
        let eye=vec3f(0.072*side,-0.009,0.139)-o;
        let glint=fxRay(eye,d);
        col+=spirit*fxGlow(glint,0.018)*0.32*smoothstep(-0.031,0.0,stop-dot(eye,d));
        let tear=vec3f(0.08*side,-0.106,0.123)-o;
        let age=fract(t*0.61+0.33*side);
        let drop=tear+vec3f(-0.026*side,-0.23,0.038)*age;
        if dot(drop,d)<stop {
            col+=spirit*fxStar(drop,d,0.0071)*sin(3.14159*age);
        }
    }
    for(var side=-1;side<2;side+=2){
        let s=f32(side);
        for(var i=0;i<3;i++){
            let points=array<vec3f,3>(vec3f(0.197,0.366,-0.099),vec3f(0.344,0.244,0.063),vec3f(0.160,0.25,0.094));
            let pos=points[i]*vec3f(s,1,1)-o;
            if dot(pos,d)<stop+0.012 {
                col+=spirit*fxStar(pos,d,0.0057)*(0.71+0.29*sin(t*4.21+f32(i)*2.2));
            }
        }
    }
    for(var j=0;j<39;j++){
        let f=f32(j);
        let age=fract(f*0.618+t*0.28);
        let q=fxPolar(f*2.42+age*1.8)*(0.18+0.17*hash21(vec2f(f,7)));
        let dust=vec3f(q.x,0.68*age-0.289,q.y)-o;
        if dot(dust,d)<stop {col+=brass*fxStar(dust,d,0.0027)*sin(3.14159*age);}
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let j=0.25*(dpdx(rd)-dpdy(rd));
    return 0.5*(visage(ro,normalize(rd+j),time)+visage(ro,normalize(rd-j),time));
}
