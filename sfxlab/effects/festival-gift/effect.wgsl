fn parcel(p: vec3f, free: f32, bob: f32) -> vec2f {
    let u=abs(p.xz);
    let h=p.y-0.125;
    let shell=fxBox(vec3f(p.x,h,p.z),vec3f(0.16,0.112,0.16))-0.007;
    let interior=fxBox(p-vec3f(0,0.17,0),vec3f(0.147,0.126,0.147))-0.004;
    let box=max(shell,-interior);
    let band=max(shell-0.004,min(u.x,u.y)-0.031);
    let knot=max(band,-interior);
    var hit=vec2f(box,1);
    if knot<hit.x {hit=vec2f(knot,2);}
    let y=0.244+free*(0.266+0.028*bob);
    let offset=p-vec3f(-0.051*free,y,-0.026*free);
    let turn=fxRotate(0.24*free*bob);
    let spin=fxRotate(-0.39*free);
    let v=turn*offset.xz;
    let q=vec3f(spin*vec2f(v.x,offset.y),v.y);
    let lid=fxBox(q,vec3f(0.175,0.029,0.175))-0.007;
    let trim=max(lid-0.002,abs(q.y+0.022)-0.005);
    let wrap=max(lid-0.005,min(abs(q.x),abs(q.z))-0.032);
    if lid<hit.x {hit=vec2f(lid,3);}
    if min(trim,wrap)<hit.x {hit=vec2f(min(trim,wrap),4);}
    let clip=fxRotate(-0.51)*(vec2f(abs(q.x),q.y)-vec2f(0.065,0.093));
    let bow=max(abs(length(clip*vec2f(0.52,1))-0.041)-0.0043,abs(q.z)-0.036);
    let tie=fxBox(q-vec3f(0,0.070,0),vec3f(0.019,0.026,0.031))-0.010;
    let velvet=min(tie,bow);
    if velvet<hit.x {hit=vec2f(velvet,5);}
    // A folded five-point reward rises through the silk and turns in depth.
    let rise=0.104+free*(0.237+0.013*bob);
    let prize=fxRotate(0.31*bob+0.26)*p.xz;
    let lobes=fxFold(fxRotate(-0.314159)*vec2f(prize.x,p.y-rise),5.0);
    let star=lobes.x*0.442+abs(lobes.y)-0.041;
    let gem=max(star,abs(prize.y)+0.73*star-0.006)*0.78;
    if free>0.31 && gem<hit.x {hit=vec2f(gem,6.0);}
    return hit;
}

fn unpack(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let yaw=fxRotate(-0.43+0.055*sin(time*2.0));
    let u=yaw*ro.xz;
    let v=yaw*rd.xz;
    let o=vec3f(u.x,ro.y,u.y);
    let d=vec3f(v.x,rd.y,v.y);
    let phase=fract(0.24*time);
    let free=smoothstep(0.16,0.33,phase)*(1.0-smoothstep(0.74,0.949,phase));
    let bob=sin(time*4.5);
    let gold=vec3f(1.0,0.66,0.17);
    let pink=vec3f(0.79,0.043,0.19);
    let cyan=vec3f(0.04,0.93,0.91);
    var color=fxFloor(o,d,pink*0.31,0.34);
    let floorT=fxPlane(o,d,vec3f(0,1,0),0);
    if floorT>0 {
        let p=(o+d*floorT).xz;
        color*=1.0-0.81*exp(-27.0*length(max(abs(p)-0.153,vec2f(0))));
    }
    let box=boxRange(o,d,vec3f(-0.348,0.0,-0.29),vec3f(0.29,0.787,0.29));
    var t=box.x;
    var limit=6.0;
    for(var i=0;i<81 && t<box.y;i++) {
        let p=o+d*t;
        let h=parcel(p,free,bob);
        if h.x<0.00041 {
            limit=t;
            let e=vec2f(0.00059,-0.00059);
            let n=normalize(e.xyy*parcel(p+e.xyy,free,bob).x+e.yxy*parcel(p+e.yxy,free,bob).x+
                            e.yyx*parcel(p+e.yyx,free,bob).x+e.xxx*parcel(p+e.xxx,free,bob).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.81,0.69,0.65))));
            let edge=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.4);
            let k=i32(h.y);
            let fill=free*max(0.0,dot(n,normalize(vec3f(0.0,0.32,0)-p)));
            color=pink*(0.55+0.50*light+0.15*noise3(p*122.0))+vec3f(0.78,0.22,0.34)*edge;
            if k==1 {
                let st=vec2f(select(p.z,p.x,abs(n.z)>0.5),p.y);
                let tile=fract(st*22.4)-0.5;
                let star=abs(abs(tile.x)+abs(tile.y)-0.231);
                color+=gold*(0.27*fxGlow(star,0.039)+0.17*fxGlow(length(tile),0.103));
            }
            if k==2 || k>=4 {
                color=fxBrass(n,d,gold)*0.83+gold*(0.28+0.32*light);
                if k==2 {
                    let stitch=abs(min(abs(p.x),abs(p.z))-0.022);
                    color+=vec3f(0.91,0.76,0.46)*0.47*fxGlow(stitch,0.0011);
                }
                if k==5 {color*=0.92+0.13*sin(p.z*372.0);}
            }
            color+=gold*fill*0.74;
            if k==6 {
                color=fxBrass(n,d,vec3f(1.0,0.71,0.14))+gold*(0.48+0.31*light);
                color+=vec3f(1.0,0.55,0.08)*edge*0.26;
            }
            break;
        }
        t+=h.x*0.88;
    }
    let burst=smoothstep(0.12,0.261,phase)*(1.0-smoothstep(0.681,0.91,phase));
    if burst<0.001 {return color;}
    let source=vec3f(0,0.263,0)-o;
    if dot(source,d)<limit+0.039 {color+=gold*fxGlow(fxRay(source,d),0.059)*burst*0.81;}
    // Toss folded confetti in local tangent frames instead of camera-facing
    // quads. The back and front of every piece catch different light.
    var sparkle=vec3f(0);
    for(var j=0;j<96;j++){
        let k=f32(j);
        let seed=hash21(vec2f(k,4));
        let life=clamp((phase-0.161-0.246*seed)*2.16,0.0,1.0);
        if life<0.002 || life>0.998 {continue;}
        let a=k*2.4;
        let dir=fxPolar(a);
        let s=dir*(0.121+(0.218+0.040*seed)*(1.0-(1.0-life)*(1.0-life)));
        let height=0.219+(0.91+0.84*hash21(dir))*life*(1.0-life)-0.23*life;
        let center=vec3f(s.x,height,s.y);
        let delta=center-o;
        let z=dot(delta,d);
        if z>limit || z<0.0 || height<0.01 {continue;}
        let proximity=length(delta-z*d);
        if proximity>0.093 {continue;}
        let tint=select(select(cyan,pink,j%3==1),gold,j%3==0);
        let energy=sin(3.14159*life)*smoothstep(0.061,0.175,height);
        if j%4==0 {
            sparkle+=gold*fxStar(delta,d,0.0052)*energy;
            continue;
        }
        let beta=life*(12.0+16.0*seed);
        let across=normalize(vec3f(dir.x,0.26*cos(beta),dir.y));
        let n=normalize(cross(across,vec3f(-dir.y*sin(beta),cos(beta),dir.x*sin(beta))));
        let tangent=cross(across,n);
        let plane=fxPlane(-delta,d,n,0.0);
        if plane<0 || plane>=limit {continue;}
        let point=d*plane-delta;
        let uv=vec2f(dot(point,across),dot(point,tangent));
        let local=fxFold(uv,5.0);
        let paper=max(abs(uv.y)-0.015,abs(uv.x)-0.006);
        let star=local.x*0.47+abs(local.y)-0.013;
        if select(paper,star,j%5==0)<0.0 {
            let sun=max(0.0,dot(n,normalize(vec3f(0.2,0.82,0.48))));
            let foil=tint*(0.58+sun)+vec3f(0.65,0.52,0.32)*pow(sun,4.0);
            color=mix(color,foil,smoothstep(0.0,0.26,energy));
            limit=plane;
        }
    }
    return color+sparkle;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(unpack(ro,normalize(rd+footprint),time) + unpack(ro,normalize(rd-footprint),time));
}
