// A moon cradle, a sleeping kitten and a handful of wandering stars.
// The cradle rocks around its suspension point. Breathing is local to the cat.
fn sleeper(q: vec3f, t: f32) -> vec3f {
    return q-vec3f(-0.066,-0.039+0.006*sin(t*2.8),0.072);
}

fn cradle(p: vec3f, t: f32) -> vec2f {
    let outer=length(p.xy)-0.291;
    let bite=length(p.xy-vec2f(0.128,0.142))-0.304;
    let crescent=max(outer,-bite);
    let moon=length(max(vec2f(crescent,abs(p.z)-0.026),vec2f(0)))-0.021;
    let cord=fxRod(p,vec3f(-0.178,0.244,0),vec3f(-0.176,0.385,0))-0.0023;
    let bead=length(p-vec3f(-0.177,0.319,0))-0.014;
    var shape=vec2f(min(moon,min(cord,bead)),1);
    let u=sleeper(p,t);
    let head=length(u*vec3f(0.93,1.01,1.19))-0.096;
    let body=length((p-vec3f(0.019,-0.105,0.024))*vec3f(0.75,1.14,0.96))-0.101;
    let ear=max(abs(u.x)-0.089,abs(abs(u.x)-0.064)+0.54*u.y-0.066);
    let ears=max(max(ear,abs(u.z)-0.051+u.y*0.286),-u.y+0.032);
    let tail=length(vec2f(length((p.xy-vec2f(0.067,-0.112))*vec2f(0.89,1.05))-0.081,p.z-0.078))-0.029;
    let end=length(p-vec3f(0.154,-0.118,0.078))-0.029;
    let curl=min(end,max(tail,min(p.y+0.124,p.x-0.046)));
    let paws=length(vec3f(abs(u.x)-0.044,u.y+0.081,u.z-0.071))-0.026;
    let fur=min(min(head*0.82,body*0.72),min(ears*0.81,min(curl,paws)));
    if fur<shape.x {shape=vec2f(fur,2.0);}
    return shape;
}

fn lull(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let turn=fxRotate(0.24*sin(0.76*time));
    let rocking=fxRotate(sin(time*1.7)*0.147);
    let origin=ro-fxCenter;
    let xz=turn*origin.xz;
    let side=turn*rd.xz;
    let pivot=vec2f(-0.176,0.385);
    let o=vec3f(rocking*(vec2f(xz.x,origin.y)-pivot)+pivot,xz.y);
    let d=vec3f(rocking*vec2f(side.x,rd.y),side.y);
    var color=fxFloor(ro,rd,vec3f(0.14,0.094,0.026),0.36);
    let gold=vec3f(1.0,0.67,0.20);
    let pearl=vec3f(0.82,0.91,1.0);
    let span=fxBall(o,d,0.611);
    var t=span.x;
    var nearest=9.0;
    var halo=0.0;
    for(var i=0;i<110 && t<span.y;i++){
        let p=o+t*d;
        let hit=cradle(p,time);
        if hit.x<0.00036 {
            let e=vec2f(0.00043,-0.00043);
            let n=normalize(e.xyy*cradle(p+e.xyy,time).x+e.yyx*cradle(p+e.yyx,time).x
                        +e.yxy*cradle(p+e.yxy,time).x+e.xxx*cradle(p+e.xxx,time).x);
            let f=max(0.0,dot(n,normalize(vec3f(-0.37,0.86,0.72))));
            let edge=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            color=fxBrass(n,d,gold)*0.62+gold*(0.32+0.16*f);
            if hit.y<1.5 && length(p.xy)<0.315 {
                let ray=fxFold(p.xy,29.0);
                let diamond=abs(ray.x-0.264)*0.94+abs(ray.y)*1.11;
                let line=abs(ray.x-0.279);
                let mark=abs(diamond-0.012);
                let glyph=(1.0-smoothstep(0.0009,0.0023,min(mark,line)))*(1.0-smoothstep(0.03,0.045,abs(p.z)-0.021));
                color=mix(color,vec3f(0.52,0.17,0.02),glyph*0.75);
                color+=pearl*fxGlow(diamond,0.0031);
            }
            if hit.y>1.5 {
                let q=sleeper(p,time);
                let grain=noise3(p*349.0);
                color=vec3f(0.12,0.15,0.32)*(0.61+f+0.23*grain);
                color+=vec3f(0.24,0.32,0.56)*edge;
                let cushion=length(vec3f(q.x,q.y+0.029,(q.z-0.071)*0.5));
                if cushion<0.032 || (q.y< -0.077 && abs(q.x)<0.08 && q.z>0.064) {color=pearl*(0.54+0.42*f);}
                if abs(q.x)>0.052 && q.y>0.071 && q.z>0.0 {color=mix(color,vec3f(0.78,0.27,0.41),0.77);}
                if q.z>0.047 && q.y> -0.06 && q.y<0.042 {
                    let eye=vec2f(abs(q.x)-0.052,q.y-0.003);
                    let arc=abs(eye.y-26.0*eye.x*eye.x);
                    let lid=1.0-smoothstep(0.002,0.004,max(arc,abs(eye.x)-0.018));
                    let cheek=length(vec2f(eye.x,1.57*(eye.y+0.019)));
                    let nose=length((q.xy+vec2f(0,0.022))*vec2f(0.82,1.06));
                    color=mix(color,vec3f(1,0.45,0.57),0.62*exp(-6900.0*cheek*cheek));
                    color=mix(color,vec3f(0.14,0.024,0.046),1.0-smoothstep(0.006,0.009,nose));
                    color=mix(color,pearl,lid);
                    let smile=abs(length(vec2f(abs(q.x)-0.009,q.y+0.030))-0.009);
                    if q.y< -0.031 {color=mix(color,vec3f(0.051,0.023,0.092),1.0-smoothstep(0.00065,0.0020,smile));}
                }
                color+=gold*0.11*max(0.0,-n.y);
            }
            nearest=t;
            break;
        }
        if hit.y<1.5 {halo+=exp(-hit.x*58.0)*hit.x;}
        t+=hit.x*0.81;
    }
    color+=gold*min(0.32,halo*2.28);
    let face=sleeper(o,time);
    for(var whisker=0;whisker<6;whisker++){
        let side=select(-1.0,1.0,whisker>=3);
        let k=f32(whisker%3)-1.0;
        let segment=fxTrail(face,d,vec3f(0.044*side,-0.031+0.006*k,0.078),vec3f(0.113*side,-0.034+0.019*k,0.076));
        if segment.z<nearest {color+=pearl*(1.0-smoothstep(0.0,0.0017,segment.x))*0.68;}
    }
    for(var j=0;j<54;j++){
        let f=f32(j);
        let h=fract(0.16*time+0.618*f);
        let light=0.5+0.5*sin(2.8*time+f*1.9);
        let radius=0.27+0.14*hash21(vec2f(f,4.1));
        let plane=fxPolar(2.41*f+time*0.19)*radius;
        let delta=vec3f(plane.x,plane.y*0.87,0.14*sin(6.0*h+0.5*f))-o;
        if dot(delta,d)<nearest {
            let size=0.0017+0.0039*pow(hash21(vec2f(3.1,f)),3.0);
            color+=mix(pearl,gold,h)*fxStar(delta,d,size)*light*sin(h*3.14159);
        }
    }
    // A trail of dream bubbles rises from the breathing kitten.
    for(var i=0;i<3;i++) {
        let age=fract(0.28*time+f32(i)/3.0);
        let u=vec3f(0.007+age*0.165+0.018*sin(11.0*age),0.043+0.23*age,0.085+0.058*sin(age*5.0));
        let rr=0.013+0.030*age;
        let z=fxBall(o-u,d,rr);
        if z.x<z.y && z.x<nearest {
            let n=normalize(o+d*z.x-u);
            let rim=pow(max(0.0,1.0+dot(n,d)),1.3);
            let glint=pow(max(0.0,dot(n,normalize(vec3f(-0.42,0.61,0.72)))),36.0);
            color+=pearl*(0.116+0.91*rim+0.87*glint)*sin(3.14159*age);
        }
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(lull(ro,normalize(rd+0.23*(du+dv)),time)
             + lull(ro,normalize(rd-0.23*(du+dv)),time));
}
