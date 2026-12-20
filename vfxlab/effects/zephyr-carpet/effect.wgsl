const silk=vec3f(0.105,0.077,0.43);
const blue=vec3f(0.084,0.73,0.84);
const gold=vec3f(1.0,0.594,0.14);

fn windHeight(xz:vec2f,t:f32)->f32 {
    let phase=xz.x*15.4+4.41*t;
    return 0.051*sin(phase)+0.114*xz.y*cos(phase-0.65)+0.73*xz.x*xz.x
         +0.041*sin(t*2.1)-xz.y*(0.59+0.23*sin(t*1.59))+0.122*xz.x;
}

fn thread(p:vec2f)->vec3f {
    let q=abs(p);
    let border=vec2f(0.277,0.172)-q;
    let edge=min(border.x,border.y);
    let flower=fxFold(p,8.0);
    let rosette=abs(flower.y)+0.49*abs(flower.x-0.077);
    let medallion=abs(flower.y)+0.58*abs(flower.x-0.043);
    let arch=abs(q.x-0.177)+0.69*q.y;
    let cog=abs(fract((border.x-border.y)/0.049)-0.5)*0.049+abs(edge-0.022);
    let f=fxFold(q-vec2f(0.162,0.079),5.0);
    let petal=length(f.xy-vec2f(0.017,0));
    var tint=mix(silk,vec3f(0.51,0.043,0.15),smoothstep(0.016,0.149,length(p)));
    if edge<0.039 {tint=silk;}
    if rosette<0.025 || arch<0.048 || petal<0.011 {tint=blue;}
    if medallion<0.015 || arch<0.028 {tint=silk;}
    let frame=min(abs(edge-0.004),abs(edge-0.039));
    let knot=min(abs(rosette-0.024),abs(medallion-0.016));
    let line=min(min(frame,abs(cog-0.014)),min(knot,min(abs(arch-0.048),abs(arch-0.022))));
    tint=mix(tint,gold,1.0-smoothstep(0.001,0.0033,line));
    if length(p)<0.013 || length(vec2f(q.x-0.177,q.y))<0.009 {tint=gold;}
    return tint;
}

fn ride(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let yaw=fxRotate(0.69+0.37*cos(time*1.24+1.65));
    let a=yaw*ro.xz;
    let b=yaw*rd.xz;
    let o=vec3f(a.x,ro.y-0.299,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    var col=fxFloor(ro,rd,vec3f(0.051,0.088,0.18),0.31);
    let range=boxRange(o,d,vec3f(-0.277,-0.268,-0.172),vec3f(0.277,0.375,0.172));
    var pos=range.x;
    var depth=10.0;
    for(var j=0;j<87 && pos<range.y;j++){
        let p=o+d*pos;
        let height=windHeight(p.xz,time);
        let dist=p.y-height;
        if abs(dist)<0.0037 {
            let slopes=vec2f(windHeight(p.xz+vec2f(0.001,0),time),windHeight(p.xz+vec2f(0,0.001),time))-height;
            var n=normalize(vec3f(-slopes.x,0.001,-slopes.y));
            n*=sign(-dot(n,d));
            let weave=0.92+0.07*sin(p.x*1121.0)*cos(p.z*527.0)+0.125*noise3(p*166.0);
            let diffuse=0.49+0.63*max(0.0,dot(n,normalize(vec3f(-0.84,0.75,1))));
            let dye=thread(p.xz);
            col=dye*weave*diffuse+fxBrass(n,d,dye)*0.28;
            depth=pos;
            break;
        }
        pos+=max((abs(dist)-0.0033)*0.497,0.00031);
    }
    var glow=vec3f(0);
    for(var i=0;i<2;i++){
        let side=2.0*f32(i)-1.0;
        let end=0.277*side;
        for(var j=0;j<21;j++){
            let u=f32(j)/20.0;
            let z=0.337*(u-0.5);
            let root=vec3f(end,windHeight(vec2f(end,z),time),z);
            let tip=root+vec3f(0.036*side,0.019*sin(time*6.3+u*7.43),0.009*cos(time*5.1+u*3.6));
            let hit=fxTrail(o,d,root,tip);
            if hit.z<depth {
                let lit=0.57+0.27*hit.y;
                let tipTone=select(gold,blue,j%3==0);
                col=mix(col,tipTone*lit,1.0-smoothstep(0.0022,0.0041,hit.x));
            }
            if j%5==0 {glow+=gold*fxStar(tip-o,d,0.0036);}
        }
        for(var n=0;n<3;n++) {
            let k=f32(n);
            var last=vec3f(0);
            var near=1.0;
            var u=0.0;
            for(var j=0;j<=32;j++){
                let h=f32(j)/32.0;
                let x=0.318-0.689*h;
                let z=(0.178+k*0.023+0.025*sin(h*4.63+time))*side;
                let p=vec3f(x,windHeight(vec2f(x,z),time)-0.034+k*0.016,z);
                if j>0 {
                    let s=fxTrail(o,d,last,p);
                    if s.z<depth && s.x<near {near=s.x;u=h+(s.y-1.0)/32.0;}
                }
                last=p;
            }
            let charge=0.53+0.47*cos(23.0*u-time*6.93-k*0.82);
            glow+=mix(blue,gold,k*0.5)*fxGlow(near,0.0026)*charge*sin(u*3.14159);
        }
    }
    for(var n=0;n<47;n++) {
        let k=f32(n);
        let h=fract(1.21*time+hash21(vec2f(8,k)));
        let z=0.45*(hash21(vec2f(k,0.73))-0.5);
        let p=vec3f(0.33-h*0.72,-0.158+0.044*sin(k*2.45),z);
        let ray=fxTrail(o,d,p,p-vec3f(0.071,0.013*cos(k+time),0));
        if ray.z<depth {glow+=blue*fxGlow(ray.x,0.0016)*(1.0-ray.y)*sin(h*3.14159)*0.85;}
    }
    for(var n=0;n<42;n++) {
        let k=f32(n);
        let h=fract(0.68*time+hash21(vec2f(4.1,k)));
        let z=0.314*(hash21(vec2f(k,3.15))-0.5);
        let x=0.29-h*0.63;
        let p=vec3f(x,windHeight(vec2f(x,z),time)+0.042+0.106*hash21(vec2f(2.2,k)),z);
        if dot(p-o,d)<depth {glow+=gold*fxStar(p-o,d,0.0021)*sin(h*3.14159);}
    }
    return col+glow;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let r=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(ride(ro,normalize(rd+r),time)+ride(ro,normalize(rd-r),time));
}
