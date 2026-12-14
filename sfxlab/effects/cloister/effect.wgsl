// A portico assembled in orbit. The shafts rise first, with each light
// arch growing between completed neighbours and a lantern circling inside.
const moon=vec3f(0.57,0.68,1.00);
const aurum=vec3f(1.0,0.61,0.20);
const ice=vec3f(0.33,0.89,1.0);

fn height(f:f32,t:f32)->f32 {
    let wave=cos(f*fxTau/6.0-1.6*t);
    return 0.31+0.114*smoothstep(-1.0,0.81,wave);
}

fn colonnade(p:vec3f,t:f32)->vec2f {
    let q=fxFold(p.xz,6.0);
    let h=height(q.z,t);
    let v=q.xy-vec2f(0.268,0);
    let x=length(v);
    let segment=fxFold(v,12.0);
    let striation=length(segment.xy-vec2f(0.035,0))-0.008;
    let shaft=max(max(x-0.030,abs(p.y-h*0.5-0.020)-h*0.5+0.046),-striation);
    let foot=fxBox(vec3f(v,p.y-0.043),vec3f(0.053,0.053,0.027))-0.004;
    let cushion=fxBox(vec3f(v,p.y-h),vec3f(0.049,0.049,0.013))-0.003;
    let rim=length(vec2f(x-0.036,min(abs(p.y-0.079),abs(p.y-h+0.026))))-0.009;
    let capital=max(abs(p.y-h+0.040)-0.016,x-0.036);
    let rail=max(abs(p.y-0.017)-0.013,q.x-0.298);
    let base=max(abs(p.y-0.036)-0.007,length(p.xz)-0.198);
    let disc=max(abs(p.y-0.055)-0.012,length(p.xz)-0.106);
    var hit=vec2f(min(min(shaft,cushion),min(foot,base)),1.0);
    let trim=min(min(rim,capital),disc);
    if trim<hit.x {hit=vec2f(trim,2);}
    if rail<hit.x {hit=vec2f(rail,3);}
    return hit;
}

fn shrine(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let spin=fxRotate(0.32*t-0.66);
    let u=spin*ro.xz;
    let v=spin*rd.xz;
    let o=vec3f(u.x,ro.y,u.y);
    let d=vec3f(v.x,rd.y,v.y);
    let box=boxRange(o,d,vec3f(-0.381,0,-0.381),vec3f(0.381,0.488,0.381));
    var k=box.x;
    var depth=10.0;
    var color=fxFloor(ro,rd,vec3f(0.045,0.062,0.25),0.39);
    for(var i=0;i<105 && k<box.y;i++){
        let p=o+d*k;
        let hit=colonnade(p,t);
        if hit.x<0.00043 {
            depth=k;
            let e=vec2f(0.00051,-0.00051);
            let n=normalize(e.xyy*colonnade(p+e.xyy,t).x+e.yyx*colonnade(p+e.yyx,t).x
                           +e.yxy*colonnade(p+e.yxy,t).x+e.xxx*colonnade(p+e.xxx,t).x);
            let l=normalize(vec3f(-0.44,0.81,0.96));
            let diff=clamp(dot(n,l),0,1);
            let vein=abs(fbm3(p*33.0)-0.47);
            let marble=0.73+0.24*smoothstep(0.0,0.033,vein);
            let tint=max(dot(normalize(vec3f(0,0.262,0)-p),n),0.0);
            color=moon*(0.28+0.61*diff)*marble;
            if hit.y>1.5 {color=fxBrass(n,d,aurum)*0.82;}
            if hit.y>2.5 {color=fxBrass(n,d,vec3f(0.084,0.12,0.33))+vec3f(0.053,0.08,0.14);}
            color+=ice*tint*0.22;
            let r=length(p.xz);
            if p.y<0.111 {
                let seal=fxFold(p.xz,12.0);
                let line=abs(abs(seal.x-0.11)*0.27+abs(seal.y)-0.019);
                color+=ice*fxGlow(min(line,abs(r-0.175)),0.0021)*0.53;
                color*=1.0-0.22*smoothstep(0.184,0.245,r);
            }
            break;
        }
        k+=hit.x*0.79;
    }
    let top=vec3f(0,0.615+0.013*cos(t*2.6),0);
    for(var j=0;j<6;j++){
        let f=f32(j);
        let axis=fxPolar(f*fxTau/6.0);
        let origin=vec3f(axis.x*0.268,height(f,t)+0.021,axis.y*0.268);
        let next=fxPolar((f+1.0)*fxTau/6.0);
        let other=vec3f(next.x*0.268,height(f+1.0,t)+0.021,next.y*0.268);
        var prev=origin;
        var roof=origin;
        for(var i=1;i<=13;i++){
            let u=f32(i)/13.0;
            let p=mix(origin,other,u)+vec3f(0.0,0.47*u*(1.0-u),0.0);
            let s=fxTrail(o,d,prev,p);
            if s.z<depth {
                let gain=(0.43+0.49*pow(0.5+0.5*cos(9.0*u-5.0*t+f),2.0))*(1.0-0.41*abs(2.0*s.y-1.0));
                color+=aurum*gain*fxGlow(s.x,0.0029);
            }
            let w=fxPolar(u*1.5707963);
            let arc=vec3f(origin.x*w.x,mix(origin.y,top.y,w.y),origin.z*w.x);
            let b=fxTrail(o,d,roof,arc);
            if b.z<depth {
                color+=ice*fxGlow(b.x,0.0028)*(0.48+0.36*cos(t*3.7-u*6.0+f*2.09));
            }
            prev=p;
            roof=arc;
        }
        if dot(origin-o,d)<depth {
            color+=aurum*fxStar(origin-o,d,0.0068);
        }
    }
    let axis=fxTrail(o,d,vec3f(0,0.064,0),top);
    if axis.z<depth {
        let amp=0.23+0.23*sin(t*4.0-axis.y*9.0);
        color+=ice*(amp+0.23)*fxGlow(axis.x,0.014);
    }
    let lamp=vec3f(0.07*cos(t*2.5),0.25+0.11*cos(t*1.3),0.07*sin(t*2.5));
    if dot(lamp-o,d)<depth {
        color+=vec3f(0.88,0.73,1.00)*fxStar(lamp-o,d,0.014);
        color+=moon*fxGlow(fxRay(lamp-o,d)-0.029,0.004);
    }
    for(var j=0;j<42;j++){
        let f=f32(j);
        let age=fract(f*0.618+t*0.42);
        let u=fxPolar(f*2.4+0.84*t)*0.205*sqrt(1.0-age);
        let tip=vec3f(u.x,0.076+0.52*age,u.y);
        let s=fxTrail(o,d,tip,tip-vec3f(0,0.019,0));
        if s.z<depth {
            color+=mix(aurum,moon,age)*sin(3.14159*age)*fxGlow(s.x,0.0019)*(1.0-0.79*s.y);
        }
    }
    return color+aurum*fxStar(top-o,d,0.009);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let x=(dpdx(rd)-dpdy(rd))*0.23;
    return 0.5*(shrine(ro,normalize(rd+x),time)+shrine(ro,normalize(rd-x),time));
}
