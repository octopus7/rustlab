var<private> wave:mat2x2f;
var<private> nod:mat2x2f;

fn porcelainHead(p:vec3f)->vec3f {
    let q=p-vec3f(0,0.428,0.017);
    return vec3f(nod*q.xy,q.z);
}

fn raisedPaw(p:vec3f)->vec3f {
    let q=p-vec3f(0.199,0.298,0.041);
    return vec3f(q.x,wave*q.yz);
}

fn beckonSurface(p:vec3f)->vec2f {
    let q=porcelainHead(p);
    let face=(length(q*vec3f(0.82,1,1.0))-0.147);
    let ear=vec3f(abs(q.x)-0.109-0.31*(q.y-0.133),q.y-0.116,q.z);
    let point=max(-(ear.y+0.036),length(ear.xz*vec2f(1,1.26))+0.72*ear.y-0.055)*0.66-0.012;
    let nose=length(vec3f(q.x,q.y+0.016,q.z-0.148))-0.012;
    let body=length(vec3f(p.x,0.76*(p.y-0.208),p.z)*vec3f(0.91,1,1))-0.151;
    let toe=length(vec3f(abs(p.x)-0.099,p.y-0.099,0.82*(p.z-0.089)))-0.062;
    let left=fxRod(p,vec3f(-0.16,0.249,0.038),vec3f(-0.111,0.199,0.151))-0.051;
    let right=raisedPaw(p);
    let arm=fxRod(right,vec3f(-0.046,-0.032,-0.014),vec3f(0,0.113,0))-0.049;
    let pad=length(right-vec3f(0.0,0.126,0.002))-0.061;
    var hit=vec2f(min(min(face,point),min(body,min(left,min(toe,min(arm,pad))))),1);
    let bend=p-vec3f(-0.022,0.193,-0.13);
    let tail=max(length(vec2f(length(bend.xy)-0.078,bend.z))-0.026,min(bend.x,bend.y));
    let tip=length(bend-vec3f(0.0,0.078,0))-0.026;
    if min(tip,tail)<hit.x {hit=vec2f(min(tip,tail),6);}
    let collar=length(vec2f(length(p.xz)-0.12,p.y-0.302))-0.022;
    let cuff=length(vec2f(length(right.xz)-0.047,right.y-0.072))-0.011;
    let silk=min(collar,cuff);
    if silk<hit.x {hit=vec2f(silk,2);}
    if nose<hit.x {hit=vec2f(nose,3);}
    let bell=length(p-vec3f(0,0.283,0.146))-0.036;
    let medallion=max(length(vec2f(p.x,(p.y-0.172)*0.86))-0.078,abs(p.z-0.16)-0.008)-0.007;
    if min(bell,medallion)<hit.x {hit=vec2f(min(bell,medallion),4);}
    let pillow=fxBox(vec3f(p.x,p.y-0.048,p.z),vec3f(0.229,0.009,0.173))-0.036;
    if pillow<hit.x {hit=vec2f(pillow,5);}
    return hit;
}

fn beckon(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let gold=vec3f(1.0,0.63,0.18);
    let phase=3.07*time+2.94;
    let beat=0.5+0.5*cos(phase);
    wave=fxRotate(-0.12-beat*0.95);
    nod=fxRotate(0.101*sin(phase+0.17));
    let red=vec3f(0.87,0.054,0.105);
    let glaze=vec3f(1.0,0.92,0.783);
    let ink=vec3f(0.037,0.024,0.061);
    let turn=fxRotate(0.29*sin(time*1.21));
    let eye=ro-vec3f(0);
    let xo=turn*eye.xz;
    let xd=turn*rd.xz;
    let o=vec3f(xo.x,eye.y,xo.y);
    let d=vec3f(xd.x,rd.y,xd.y);
    var col=fxFloor(ro,rd,red*0.25,0.341);

    let span=boxRange(o,d,vec3f(-0.295,0,-0.243),vec3f(0.299,0.713,0.26));
    var depth=span.x;
    var last=7.0;
    for(var i=0;i<91 && depth<span.y;i++){
        let p=o+d*depth;
        let hit=beckonSurface(p);
        if hit.x<0.00036 {
            last=depth;
            let e=vec2f(0.00055,-0.00055);
            let n=normalize(e.xyy*beckonSurface(p+e.xyy).x+e.yyx*beckonSurface(p+e.yyx).x+
                            e.yxy*beckonSurface(p+e.yxy).x+e.xxx*beckonSurface(p+e.xxx).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.67,0.78,0.48))));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let mat=i32(hit.y);
            col=fxBrass(n,d,gold)+gold*(0.14+0.23*light);
            let q=porcelainHead(p);
            if mat==1 {
                let eye=vec2f(abs(q.x)-0.075,q.y-0.016);
                let marking=length(vec3f(q.x-0.065,q.y-0.148,q.z-0.095));
                let black=length(vec3f(q.x+0.137,q.y-0.139,q.z-0.048));
                let ochre=vec3f(0.92,0.42,0.043);
                var clay=select(glaze,ochre,marking<0.109 || length(p-vec3f(0.161,0.166,-0.043))<0.089);
                if black<0.102 || length(p-vec3f(-0.148,0.201,-0.072))<0.087 {clay=ink;}
                if q.z>0.0 && q.y>0.092 && abs(q.x)>0.072 && abs(q.x)<0.164 && q.z<0.077 {
                    let ear=abs(abs(q.x)-0.112-0.31*(q.y-0.133));
                    if ear+0.48*(q.y-0.109)<0.042 {clay=mix(red,glaze,0.25);}
                }
                if q.z>0.08 && abs(q.x)<0.16 && q.y> -0.087 && length(q*vec3f(0.82,1,1))<0.148 {
                    let cheek=length((eye+vec2f(-0.018,0.05))*vec2f(1,1.48));
                    clay=mix(clay,red,0.61*exp(-990.0*cheek*cheek));
                    let smile=abs(length(vec2f(abs(q.x)-0.022,q.y+0.027))-0.022);
                    let lid=max(abs(eye.y-0.011+18.0*eye.x*eye.x),abs(eye.x)-0.024);
                    let whisker=max(abs(abs(q.y+0.033)-0.012),abs(abs(q.x)-0.123)-0.023);
                    if lid<0.006 || (smile<0.0037 && q.y< -0.023) || whisker<0.0024 {clay=ink;}
                }
                let paw=raisedPaw(p);
                if length(paw-vec3f(0,0.126,0.002))<0.063 && paw.z>0.0 {
                    let footprint=length(vec2f(paw.x,paw.y-0.116))-0.022;
                    let toes=length(vec2f(paw.x-round(paw.x/0.024)*0.024,paw.y-0.151+0.26*abs(paw.x)))-0.008;
                    if footprint<0 || (toes<0 && abs(paw.x)<0.034) {clay=red;}
                }
                col=clay*(0.623+0.30*light)+fxBrass(n,d,clay)*0.18+glaze*rim*0.14;
            }
            if mat==2 || mat==3 {col=fxBrass(n,d,red)+red*0.29;}
            if mat==4 {
                if p.y<0.256 {
                    let v=vec2f(p.x,(p.y-0.172)*0.86);
                    col+=gold*fxGlow(length(v)-0.071,0.0018);
                    let rect=max(abs(v.x),abs(v.y));
                    col+=gold*fxGlow(rect-0.027,0.001);
                    let spoke=fxFold(v,12.0);
                    col*=1.0-0.49*fxGlow(length(vec2f(spoke.y,spoke.x-0.051))-0.007,0.0016);
                    if rect<0.022 {col=ink;}
                } else {
                    col*=1.0-0.63*exp(-453.0*abs(p.y-0.278));
                }
            }
            if mat==6 {
                let v=p.xy-vec2f(-0.022,0.193);
                let band=cos(10.0*atan2(v.y,v.x));
                let tint=select(vec3f(0.93,0.42,0.051),glaze,band>0.47);
                col=tint*(0.56+0.48*light)+fxBrass(n,d,tint)*0.24;
            }
            if mat==5 {
                col=red*(0.45+0.39*light+0.17*noise3(p*168.0))+red*0.14*rim;
                col+=gold*fxGlow(p.y-0.047,0.003);
            }
            break;
        }
        depth+=hit.x*0.85;
    }
    let glint=vec3f(0,0.283,0.175)-o;
    if dot(glint,d)<last+0.016 {col+=gold*fxStar(glint,d,0.009)*beat;}
    for(var j=0;j<48;j++){
        let k=f32(j);
        let seed=hash21(vec2f(k,8.15));
        let age=fract(0.48*time+seed);
        let dir=fxPolar(k*2.4+age*1.18);
        let xz=dir*(0.258+seed*0.106);
        let delta=vec3f(xz.x,0.084+age*0.59,xz.y)-o;
        if dot(delta,d)<last {col+=gold*fxStar(delta,d,0.0022+seed*0.0037)*sin(3.14159*age)*(0.4+beat);}
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footfootprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(beckon(ro,normalize(rd+footfootprint),time) + beckon(ro,normalize(rd-footfootprint),time));
}
