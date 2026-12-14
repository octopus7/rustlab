const steel=vec3f(0.54,0.72,0.87);
const gild=vec3f(0.99,0.52,0.102);
const aura=vec3f(0.21,0.77,1.0);

fn helm(p:vec3f,open:f32)->vec3f {
    let v=vec3f(abs(p.x),p.y,p.z);
    let dome=length(vec3f(p.x,0.91*max(p.y,0.0),p.z*0.95))-0.161;
    let crown=max(dome,-p.y-0.017);
    let ridge=max(abs(dome-0.004)-0.007,max(v.x-0.014,-p.y));
    let jaw=length(vec2f(v.x*1.05,p.z+0.016))-0.153-0.085*p.y;
    let mask=max(max(jaw,p.y-0.005),-0.183-p.y+v.x*0.29);
    let visor=abs(p.y+0.036-0.15*v.x)-0.012;
    let slit=max(visor,max(v.x-0.132,0.015-v.x));
    let groove=abs(abs(abs(v.x-0.058)-0.024)-0.011)-0.003;
    let grate=max(groove,abs(p.y+0.109)-0.033);
    let cut=max(min(slit,grate),0.04-p.z);
    let face=max(mask,-cut);
    var hit=vec3f(min(face,crown),1,0);
    let shadow=max(mask,jaw+0.022);
    if shadow<hit.x {hit=vec3f(shadow,2,0);}
    let brow=max(abs(dome-0.004)-0.009,abs(p.y-0.006-v.x*0.098)-0.008);
    let nose=max(max(v.x+0.078*abs(p.y)-0.021,abs(p.y+0.067)-0.087),abs(p.z-0.145-0.069*p.y)-0.018);
    let wingRoot=length(vec3f(v.x-0.15,p.y-0.035,p.z))-0.043;
    let trim=min(min(brow,ridge),min(nose,wingRoot));
    if trim<hit.x {hit=vec3f(trim,3,0);}
    let stone=length(vec3f(p.x,p.y-0.048,(p.z-0.167)*1.21))-0.029;
    if stone<hit.x {hit=vec3f(stone,4,0);}
    for(var j=0;j<7;j++){
        let f=f32(j)/6.0;
        let pivot=vec2f(0.163,0.047);
        let angle=1.17-0.53*f-open*(0.145+0.78*f);
        let base=fxRotate(-angle)*(v.xy-pivot);
        let len=0.25-0.114*f;
        let u=clamp(base.x/len,0.0,1.0);
        let sweep=0.052*u*u;
        let q=vec3f(base.x,base.y-sweep,p.z-0.041*f+0.026*u);
        let width=(0.007+0.024*sin(2.73*u+0.28))*(1.0-u*0.66);
        let feather=max(max(-q.x,q.x-len),max(abs(q.y)-width,abs(q.z)+0.134*abs(q.y)-0.006));
        if feather<hit.x {hit=vec3f(feather,5.0+f,abs(q.y));}
    }
    return vec3f(hit.x*0.66,hit.yz);
}

fn vigil(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let angle=fxRotate(0.46*sin(t*1.7));
    let a=angle*ro.xz;
    let b=angle*rd.xz;
    let o=vec3f(a.x,ro.y-0.292-0.024*cos(2.26*t),a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let u=0.5-0.5*cos(1.6*t);
    let open=smoothstep(0.17,0.89,u);
    let spark=0.17+0.83*open;
    var col=fxFloor(ro,rd,aura*0.13*spark,0.32);
    var depth=7.0;
    let bounds=boxRange(o,d,vec3f(-0.36,-0.195,-0.192),vec3f(0.36,0.347,0.205));
    var k=bounds.x;
    var halo=vec3f(0);
    for(var i=0;i<142 && k<bounds.y;i++){
        let p=o+k*d;
        let hit=helm(p,open);
        if hit.x<0.00035 {
            depth=k;
            let e=vec2f(0.00054,-0.00054);
            let n=normalize(e.xyy*helm(p+e.xyy,open).x+e.yyx*helm(p+e.yyx,open).x
                           +e.yxy*helm(p+e.yxy,open).x+e.xxx*helm(p+e.xxx,open).x);
            let grain=0.94+0.081*noise3(vec3f(p.x*150.0,p.y*490.0,p.z*31.0));
            col=fxBrass(n,d,steel)*grain;
            if hit.y<1.5 {
                let seam=abs(abs(p.y+0.036-0.15*abs(p.x))-0.018);
                if p.z>0.074 && p.y<0.0 {col+=gild*fxGlow(seam,0.0023);}
                if p.y>0.029 {
                    let arc=abs(length(vec2f(abs(p.x)-0.131,p.y-0.016))-0.098);
                    let knot=abs(0.54*abs(p.y-0.086)+abs(p.x)-0.062);
                    col+=gild*0.66*fxGlow(min(knot,arc),0.0015);
                }
            }else if hit.y<2.5 {
                let flame=0.5+noise3(37.0*p+vec3f(0,-2.9*t,0));
                col=aura*spark*flame*select(0.66,3.0,p.y> -0.065);
            }else if hit.y<3.5 {col=fxBrass(n,d,gild)+gild*0.09;}
            else if hit.y<4.5 {col=aura*spark+fxBrass(n,d,aura)*0.51;}
            else {
                let ray=fxGlow(length(p.xy)-0.157-0.266*u,0.027);
                col=mix(steel,aura,hit.y-5.0)*(0.52+0.25*n.y)+fxBrass(n,d,steel)*0.36;
                if hit.z<0.002 {col=fxBrass(n,d,gild)+gild*0.17;}
                col+=aura*ray*0.71;
            }
            break;
        }
        let ds=hit.x*0.81;
        if hit.y>=4.0 {halo+=aura*ds*exp(-238.0*hit.x)*spark*6.1;}
        k+=ds;
    }
    for(var i=0;i<2;i++){
        let signX=select(-1.0,1.0,i>0);
        let eye=vec3f(signX*0.081,-0.023,0.12);
        if dot(eye-o,d)<depth+0.016 {col+=aura*fxStar(eye-o,d,0.0062)*spark;}
    }
    for(var i=0;i<35;i++){
        let f=f32(i);
        let a=f*2.39+t;
        let q=fract(0.44*t+f*0.618);
        let v=fxPolar(a)*(0.23+0.12*q);
        let p=vec3f(v.x,-0.24+0.49*q,v.y);
        if dot(p-o,d)<depth {col+=gild*fxGlow(fxRay(p-o,d),0.0028)*sin(q*3.14159);}
    }
    let gem=vec3f(0,0.048,0.197);
    if dot(gem-o,d)<depth+0.012 {col+=aura*fxStar(gem-o,d,0.0051)*spark;}
    let ringY=0.271+0.011*cos(2.8*t);
    let ring=vec2f(0.144,0.165);
    for(var i=0;i<2;i++){
        var a=vec3f(ring[i],ringY,0);
        var nearest=1.0;
        for(var j=1;j<=40;j++){
            let v=fxPolar(f32(j)*fxTau/40.0)*ring[i];
            let b=vec3f(v.x,ringY,v.y);
            let strand=fxTrail(o,d,a,b);
            if strand.z<depth {nearest=min(nearest,strand.x);}
            a=b;
        }
        col+=gild*fxGlow(nearest,0.0019)*(0.34+0.47*spark);
    }
    return col+halo;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.25;
    return 0.5*(vigil(ro,normalize(rd+delta),time)+vigil(ro,normalize(rd-delta),time));
}
