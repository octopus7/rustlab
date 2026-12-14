const gold=vec3f(0.99,0.58,0.123);
const dusk=vec3f(0.06,0.092,0.26);
const opal=vec3f(0.36,0.79,0.98);
const white=vec3f(0.91,0.91,0.92);

fn sentinel(p:vec3f)->vec2f {
    let height=clamp((-p.y+0.039)/0.286,0.0,1.0);
    let theta=atan2(p.z,p.x);
    let radius=length(p.xz);
    let hem=height*(0.073+0.014*cos(theta*9.0));
    let fold=0.039+hem-0.024*sin(height*3.14159);
    let robe=max((radius-fold)*0.69,max(p.y-0.056,(-0.247-p.y+0.031*sin(theta*6.0)*height)*0.42));
    let veil=length(vec3f(p.x,(p.y-0.107)*0.86,p.z))-0.063;
    let mask=length(vec3f(p.x,(p.y-0.103)*0.77,p.z-0.023))-0.048;
    let collar=length(vec2f(radius-0.061,p.y-0.051))-0.012;
    let waist=length(vec2f(radius-0.052,p.y+0.071))-0.006;
    let head=length(vec2f(radius-0.064,p.y-0.127))-0.005;
    var hit=vec2f(min(robe,veil),1);
    if mask<hit.x {hit=vec2f(mask,2);}
    let trim=min(collar,min(waist,head));
    if trim<hit.x {hit=vec2f(trim,3);}
    let hand=length(vec3f(abs(p.x)-0.021,p.y-0.017,p.z-0.083))-0.018;
    let arm=fxRod(vec3f(abs(p.x),p.y,p.z),vec3f(0.063,0.047,0),vec3f(0.089,-0.021,0.033))-0.022;
    let sleeve=fxRod(vec3f(abs(p.x),p.y,p.z),vec3f(0.087,-0.021,0.033),vec3f(0.031,0.017,0.079))-0.021;
    if min(arm,sleeve)<hit.x {hit=vec2f(min(arm,sleeve),1);}
    if hand<hit.x {hit=vec2f(hand,3);}
    return vec2f(hit.x*0.59,hit.y);
}

fn angel(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let theta=fxRotate(0.26*sin(0.81*t)-0.146);
    let a=theta*ro.xz;
    let b=theta*rd.xz;
    let o=vec3f(a.x,ro.y-0.327-0.017*cos(2.37*t),a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let spread=0.5-0.5*cos(t*2.37);
    var col=fxFloor(ro,rd,opal*0.072,0.284);
    var depth=7.0;
    let zone=boxRange(o,d,vec3f(-0.131,-0.314,-0.144),vec3f(0.131,0.193,0.168));
    var k=zone.x;
    for(var j=0;j<165 && k<zone.y;j++){
        let p=o+d*k;
        let h=sentinel(p);
        if h.x<0.00041 {
            depth=k;
            let e=vec2f(0.00059,-0.00059);
            let n=normalize(e.xyy*sentinel(p+e.xyy).x+e.yyx*sentinel(p+e.yyx).x
                           +e.yxy*sentinel(p+e.yxy).x+e.xxx*sentinel(p+e.xxx).x);
            let angle=atan2(p.z,p.x);
            let trim=abs(p.y+0.178+0.032*sin(6.0*angle));
            let embroidery=abs(sin(4.5*angle+0.67));
            col=mix(dusk,opal,0.23-0.19*n.x+0.16*n.y)+0.31*fxBrass(n,d,white);
            if h.y<1.5 && p.y< -0.073 && (trim<0.004 || embroidery<0.114) {col=gold;}
            if h.y<1.5 && p.y< -0.165 {
                let line=abs(p.y+0.237-0.031*sin(angle*6.0));
                col+=gold*fxGlow(line,0.0022);
            }
            if h.y>1.5 {col=dusk*0.42+gold*fxGlow(abs(p.x)+0.37*abs(p.y-0.102)-0.015,0.0019);}
            if h.y>2.5 {col=fxBrass(n,d,gold)+gold*0.19;}
            break;
        }
        k+=h.x*0.84;
    }
    for(var m=-1;m<=1;m++){
        let f=f32(m);
        let beat=0.5+0.5*cos(2.37*t-0.46*f);
        for(var side=-1;side<=1;side+=2){
            let s=f32(side);
            let root=vec3f(0.031*s,0.035+0.049*f,-0.044-0.029*abs(f));
            let width=select(0.352,0.284,m!=0);
            for(var i=0;i<11;i++){
                let u=f32(i)/10.0;
                let pitch=f*0.82+0.37-0.68*u+0.14*beat;
                let turn=(0.09+0.6*beat+0.12*u)*s;
                let main=vec3f(cos(turn)*s*cos(pitch),sin(pitch),-sin(turn)*s*cos(pitch));
                let crossbar=vec3f(-s*cos(turn)*sin(pitch),cos(pitch),s*sin(turn)*sin(pitch));
                let n=normalize(cross(main,crossbar));
                let origin=root+vec3f(0,-0.019*u,0.047*u);
                let depthHere=fxPlane(o-origin,d,n,0.0);
                if depthHere<0.0 || depthHere>depth {continue;}
                let p=o+d*depthHere-origin;
                let lengthWing=width*(1.0-0.213*u);
                let h=dot(p,main)/lengthWing;
                if h<0.0 || h>1.0 {continue;}
                let y=dot(p,crossbar)-0.049*h*h;
                let halfWidth=(0.009+0.022*sin(h*3.14159))*(1.0-h*h*h);
                let ratio=abs(y)/max(0.0001,halfWidth);
                if ratio>1.0 {continue;}
                let barb=0.5+0.5*cos(174.0*h-19.0*abs(y)/0.03);
                let down=0.33+0.51*h+0.16*barb;
                let sheen=exp(-22.0*abs(h-spread));
                let tint=mix(opal,white,h);
                col=tint*down*(0.57+0.37*abs(dot(n,d)))+opal*sheen*0.52;
                if ratio>0.88 {col=mix(dusk,opal,0.42+0.38*h);}
                if abs(y)<0.0016 {col=gold*(0.67+0.27*sheen);}
                if h>0.917 {col=gold*(0.46+0.54*h);}
                depth=depthHere;
            }
        }
    }
    let star=vec3f(0,0.025,0.109);
    if dot(star-o,d)<depth {col+=gold*fxStar(star-o,d,0.0077+0.003*spread);}
    let halo=vec3f(0,0.123,-0.089);
    let plane=fxPlane(o-halo,d,vec3f(0,0,1),0.0);
    if plane>0.0 && plane<depth {
        let q=(o+d*plane-halo).xy;
        let f=fxFold(fxRotate(0.17*t)*q,16.0);
        let ring=abs(abs(length(q)-0.129)-0.009);
        let ray=abs(abs(f.x-0.157)*0.44+abs(f.y)-0.009);
        col+=gold*(0.57*fxGlow(ring,0.0023)+0.83*fxGlow(ray,0.0017));
    }
    for(var j=0;j<46;j++){
        let f=f32(j);
        let h=fract(f*0.618034+t*0.39);
        let v=fxPolar(f*2.41+h*1.37)*(0.18+0.181*fract(f*0.282));
        let p=vec3f(v.x,0.273-0.532*h,v.y);
        if dot(p-o,d)<depth {
            col+=mix(gold,opal,h)*fxGlow(fxRay(p-o,d),0.0022)*sin(3.14159*h);
        }
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let v=(dpdx(rd)-dpdy(rd))*0.25;
    return 0.5*(angel(ro,normalize(rd+v),time)+angel(ro,normalize(rd-v),time));
}
