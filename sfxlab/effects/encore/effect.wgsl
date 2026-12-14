// The velvet bunches at the tie before the footlights throw the star forward.
fn playhouse(p: vec3f, opening: f32, clock: f32) -> vec2f {
    let r=length(p.xz/vec2f(1,0.70));
    var s=vec2f(0.7*max(r-0.38,abs(p.y-0.030)-0.025),1);
    let rim=0.7*length(vec2f(r-0.38,p.y-0.041))-0.006;
    let rod=fxRod(p,vec3f(-0.389,0.633,-0.075),vec3f(0.389,0.633,-0.075))-0.009;
    let ball=length(vec3f(abs(p.x)-0.389,p.y-0.633,p.z+0.075))-0.026;
    let pole=length(vec2f(abs(p.x)-0.35,p.z+0.092))-0.009;
    let frame=min(min(rod,ball),max(max(0.043-p.y,p.y-0.625),pole));
    if min(rim,frame)<s.x {s=vec2f(min(rim,frame),2);}
    let x=abs(p.x);
    let tuck=exp(-16.0*abs(p.y-0.281));
    let spread=0.345-opening*(0.256-0.99*(p.y-0.281)*(p.y-0.281));
    let u=(0.355-x)/spread;
    let fold=sin(24.3*u+0.4*sin(clock*2.5+9.0*p.y));
    let z=p.z+0.073-0.016*(1.0-tuck)*fold+0.05*opening*u;
    let edge=max(0.067+0.009*fold-p.y,p.y-0.624);
    let side=max(x-0.355,(1.0-u)*-spread);
    let drape=0.47*max(max(abs(z)-0.009,edge),side);
    let hem=0.47*max(max(abs(z)-0.0105,max(edge,side)),min(abs((1.0-u)*spread-0.01)-0.006,abs(p.y-0.086-0.009*fold)-0.005));
    let tie=max(length(vec2f(z,p.y-0.281))-0.023,side-0.005);
    let scallop=p.y-0.558+0.044*cos(23.0*p.x);
    let swag=0.66*max(max(-scallop,max(x-0.356,p.y-0.627)),abs(abs(p.z+0.073)-0.081-0.006*cos(112.0*x))-0.014);
    if min(drape,swag)<s.x {s=vec2f(min(drape,swag),3);}
    if min(tie,hem)<s.x {s=vec2f(min(tie,hem),2);}
    let star=p-vec3f(0,0.286+0.058*sin(clock*2.6),0.049+opening*0.037);
    let yz=fxRotate(0.44*sin(2.36*clock))*star.xz;
    let points=fxFold(fxRotate(0.19*sin(3.2*clock))*vec2f(star.y,yz.x),5.0);
    let jewel=(0.31*points.x+0.94*abs(points.y)+0.82*abs(yz.y)-0.050*opening)*0.72;
    if jewel<s.x {s=vec2f(jewel,4);}
    return s;
}

fn show(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let turn=fxRotate(0.298*sin(1.19*time));
    let o=vec3f(turn*ro.xz,ro.y).xzy;
    let d=vec3f(turn*rd.xz,rd.y).xzy;
    let opening=smoothstep(-0.89,0.31,-cos(1.23*time));
    let gold=vec3f(1.0,0.575,0.125);
    var rgb=fxFloor(ro,rd,vec3f(0.32,0.031,0.076),0.38);
    let box=boxRange(o,d,vec3f(-0.423,-0.01,-0.28),vec3f(0.423,0.665,0.28));
    var depth=10.0;
    var t=box.x;
    for(var step=0;step<150 && t<box.y;step++){
        let p=o+t*d;
        let hit=playhouse(p,opening,time);
        if hit.x<0.0004 {
            let e=vec2f(0.00048,-0.00048);
            let n=normalize(e.xyy*playhouse(p+e.xyy,opening,time).x+e.xxx*playhouse(p+e.xxx,opening,time).x+
                e.yxy*playhouse(p+e.yxy,opening,time).x+e.yyx*playhouse(p+e.yyx,opening,time).x);
            let lit=0.48+0.52*dot(n,normalize(vec3f(-0.37,0.77,0.52)));
            let facing=1.0-abs(dot(n,d));
            rgb=vec3f(0.235,0.052,0.035)*(0.64+lit*0.33+0.24*noise3(p*vec3f(16,23,190)));
            if hit.y==2.0 {rgb=fxBrass(n,d,gold);}
            if hit.y==3.0 {
                let luster=pow(max(0.0,facing),2.4);
                rgb=vec3f(0.63,0.011,0.069)*(lit*lit+0.094+0.36*luster)+vec3f(0.20,0.054,0.066)*luster;
                if abs(p.z+0.073)>0.06 && abs(p.y-0.565+0.044*cos(23.0*p.x))<0.007 {
                    rgb=gold*lit;
                }
            }
            if hit.y==4.0 {rgb=fxBrass(n,d,gold)+gold*0.31;}
            depth=t;
            break;
        }
        t+=hit.x*0.91;
    }
    let spot=vec3f(0,0.286+0.058*sin(2.6*time),0.049+opening*0.037);
    for(var i=0;i<5;i++){
        let a=f32(i)*fxTau/5.0+0.19*sin(3.2*time);
        let off=0.161*opening*fxPolar(a);
        let tip=fxRotate(-0.44*sin(2.36*time))*vec2f(off.y,0);
        let glint=spot+vec3f(tip.x,off.x,tip.y)-o;
        if dot(glint,d)<depth+0.014 {
            let strength=pow(0.5+0.5*sin(5.5*time+2.0*a),5.0);
            rgb+=gold*opening*1.8*strength*fxStar(glint,d,0.0056);
        }
    }
    let r=fxRay(spot-o,d);
    if dot(d,spot-o)<depth+0.09 {rgb+=gold*0.37*opening*exp(-r*r*98.0);}
    for(var i=0;i<13;i++){
        let xy=fxPolar(0.17+f32(i)*0.233);
        let light=vec3f(0.358*xy.x,0.061,0.25*xy.y);
        let pulse=0.48+0.47*cos(2.92*f32(i)+8.0*time);
        if dot(light-o,d)<depth+0.02 {rgb+=gold*(0.79+pulse)*fxGlow(fxRay(light-o,d),0.008);}
    }
    if opening>0.0 {
        for(var i=0;i<96;i++){
            let k=f32(i);
            let fall=fract(time*0.55+hash21(vec2f(k,8)));
            let sweep=k*2.4+fall*2.1;
            let drift=fxPolar(sweep)*(0.365*fall+0.014);
            let a=vec3f(drift.x,0.307+fall*(1.48-1.67*fall)+0.041*sin(k),drift.y+0.036);
            let normal=vec3f(fxPolar(sweep+9.0*time),cos(11.0*time+k));
            let z=fxPlane(o,d,normal,dot(normal,a));
            if z>0.0 && z<depth {
                let u=normalize(cross(normal,vec3f(0,0,1)));
                let v=normalize(cross(u,normal));
                let q=o+z*d-a;
                if abs(dot(q,u))<0.006 && abs(dot(q,v))<0.013 {
                    let tint=0.53+0.46*cos(vec3f(0,2.1,4.2)+k*7.16);
                    rgb=mix(rgb,tint*(0.73+abs(normal.z)),opening);
                    depth=z;
                }
            }
            if i%4==0 && dot(d,a-o)<depth {rgb+=gold*opening*0.84*fxStar(a-o,d,0.003);}
        }
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(show(ro,normalize(rd+0.23*(du+dv)),time)
             + show(ro,normalize(rd-0.23*(du+dv)),time));
}
