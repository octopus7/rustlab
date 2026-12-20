const mist=vec3f(0.11,0.74,0.72);
const gleam=vec3f(0.66,0.98,0.92);
const mark=vec3f(1.0,0.71,0.22);

struct Stone {
    depth:f32,
    shade:vec3f
}

fn tile(item:ptr<function,Stone>,o:vec3f,d:vec3f,base:vec3f,tilt:vec2f,size:f32,k:f32) {
    let yaw=fxRotate(tilt.x);
    let spin=fxRotate(tilt.y);
    let a=yaw*(o-base).xz;
    let b=yaw*d.xz;
    let p=vec3f(spin*vec2f(a.x,o.y-base.y),a.y);
    let v=vec3f(spin*vec2f(b.x,d.y),b.y);
    let ext=vec3f(0.062,0.023+0.012*cos(k),0.063)*size;
    let hit=boxRange(p,v,-ext,ext);
    if hit.x>=hit.y || hit.x>=(*item).depth {return;}
    let c=p+hit.x*v;
    let q=abs(c/ext);
    let n=select(vec3f(0),sign(c),q>vec3f(0.998));
    let light=max(0.0,dot(n,normalize(vec3f(-0.41,0.81,0.54))));
    let pores=fbm3(c*57.0+vec3f(k));
    let grit=noise3(c*154.0);
    let border=min(min(length(q.xy-1.0),length(q.yz-1.0)),length(q.xz-1.0));
    let chip=smoothstep(0.08,0.17,border+0.063*grit);
    let mica=mix(vec3f(0.105,0.107,0.134),vec3f(0.48,0.52,0.64),pores);
    var color=mica*(0.41+0.76*light)*(0.79+grit*0.41)+(1.0-chip)*vec3f(0.16);
    let line=abs(q.x+q.z-0.59);
    if n.y!=0.0 {color+=mark*fxGlow(line,0.045);}
    color+=mist*(0.39-0.37*c.y/ext.y);
    (*item).depth=hit.x;
    (*item).shade=color;
}

fn lift(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    var item=Stone(9.0,fxFloor(ro,rd,vec3f(0.038,0.17,0.178),0.37));
    let floor=fxPlane(ro,rd,vec3f(0,1,0),0.031);
    if floor>0 {
        let q=(ro+rd*floor).xz;
        let r=length(q);
        let f=fxFold(fxRotate(t*0.72)*q,6.0);
        let stroke=min(abs(f.x-0.253),abs(f.x-0.239));
        let seal=abs(abs(f.y)+abs(f.x-0.244)-0.057);
        item.shade+=mist*(0.72*fxGlow(stroke,0.0024)+0.31*fxGlow(r-0.319,0.0023));
        item.shade+=mark*0.74*fxGlow(seal,0.0023);
    }
    for(var i=0;i<13;i++){
        let k=f32(i);
        let h=0.5+0.5*sin(t*1.83+4.31*k);
        let y=0.102+0.493*h;
        let angle=k*fxTau/13.0+t*1.071+0.065*sin(k*1.53+t);
        let r=0.129+0.121*hash21(vec2f(k,2.4));
        let center=vec3f(r*cos(angle),y,r*sin(angle));
        let size=0.42+0.49*hash21(vec2f(0.175,k));
        let tilt=vec2f(angle,1.27*sin(k+t*1.54));
        tile(&item,ro,rd,center,tilt,size,k);
        if floor>0 && item.depth>floor {
            let diff=(ro+rd*floor-center).xz;
            item.shade*=1.0-0.72*exp(-dot(diff,diff)*113.0-y*6.2);
        }
    }
    var light=vec3f(0);
    for(var j=0;j<5;j++) {
        let k=f32(j);
        var prev=vec3f(0);
        var bloom=0.0;
        var line=0.0;
        for(var m=0;m<=61;m++){
            let h=f32(m)/61.0;
            let y=0.03+0.614*h;
            let r=0.203+0.043*cos(4.4*h+k)+0.037*sin(h*8.9-t*3.51);
            let q=fxPolar(k*1.2566+11.0*h-3.56*t)*r;
            let p=vec3f(q.x,y,q.y);
            if m>0 {
                let v=fxTrail(ro,rd,prev,p);
                if v.z<item.depth && v.x<0.089 {
                    let travel=h+(v.y-1.0)/61.0;
                    let power=0.54+0.46*cos(27.0*travel-8.49*t+k);
                    let opacity=pow(sin(clamp(travel,0,0.9999)*3.14159),0.67)*power;
                    bloom=max(bloom,opacity*fxGlow(v.x,0.011)*(1.0-smoothstep(0.051,0.088,v.x)));
                    line=max(line,opacity*fxGlow(v.x,0.0028));
                }
            }
            prev=p;
        }
        light+=mist*bloom*0.82+gleam*0.62*line;
    }
    for(var j=0;j<94;j++){
        let k=f32(j);
        let h=fract(t*(0.69+0.38*hash21(vec2f(k,8)))+hash21(vec2f(k,1.05)));
        let r=0.062+0.257*hash21(vec2f(0.55,k));
        let q=fxPolar(k*2.4+t*1.11)*r;
        let p=vec3f(q.x,0.034+0.594*h,q.y);
        let s=fxTrail(ro,rd,p,p-vec3f(-0.072*q.y,0.047,0.072*q.x));
        if s.z<item.depth {
            let dye=mix(mark,gleam,0.5+0.5*cos(k));
            light+=dye*(1.0-s.y)*fxGlow(s.x,0.00192)*sin(h*3.14159);
        }
    }
    return item.shade+light;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let r=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(lift(ro,normalize(rd+r),time)+lift(ro,normalize(rd-r),time));
}
