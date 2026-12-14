// The lens pivots as a whole. Eight beveled iris leaves travel together
// in their own rotating frame, uncovering a second layer of cobalt glass.
fn optics(p:vec3f, iris:f32) -> vec2f {
    let r=length(p.xy);
    let orb=length(p)-0.202;
    let barrel=max(r-0.181,abs(p.z-0.090)-0.057);
    var obj=vec2f(min(max(orb,p.z-0.095),barrel),1);
    let collar=min(length(vec2f(r-0.175,p.z-0.148))-0.014,
                   length(vec2f(r-0.181,p.z-0.104))-0.011);
    let band=length(vec2f(r-0.201,p.z))-0.009;
    let casing=fxFold(p.xy,12.0);
    let rib=max(abs(orb)-0.006,max(abs(casing.y)-0.012,p.z-0.085));
    let trim=min(min(collar,band),rib);
    if trim<obj.x { obj=vec2f(trim,2); }
    let radius=0.025+0.079*iris;
    let irisLeaf=fxFold(fxRotate(iris+0.65*r)*p.xy,8.0);
    let hole=irisLeaf.x-radius+irisLeaf.y*0.12;
    let blade=max(max(max(-hole,r-0.155),abs(p.z-0.153)-0.0045),abs(irisLeaf.y)-0.38*r+0.001);
    if blade<obj.x { obj=vec2f(blade,3); }
    let glass=length(p-vec3f(0,0,-0.029))-0.201;
    let optic=max(max(glass,r-radius),-p.z);
    if optic<obj.x { obj=vec2f(optic,4); }
    let rivet=length(vec3f(casing.xy-vec2f(0.175,0),p.z-0.158))-0.008;
    let vent=length(vec2f(r-0.105,p.z+0.174))-0.006;
    if min(rivet,vent)<obj.x {obj=vec2f(min(rivet,vent),5);}
    let fin=fxFold(p.xy,6.0);
    let u=vec3f(fin.x-0.225,fin.y,p.z+0.038);
    let vane=dot(abs(u),vec3f(0.49,1.0,0.49))-0.046;
    let jewel=length(u-vec3f(0.071,0,0))-0.016;
    if vane<obj.x {obj=vec2f(vane*0.78,2);}
    if jewel<obj.x {obj=vec2f(jewel,5);}
    return obj;
}

fn shade(ro:vec3f, rd:vec3f, time:f32)->vec3f {
    let strobe=0.5+0.5*sin(2.9*time+2.1);
    let iris=smoothstep(0.02,0.93,strobe);
    let pan=fxRotate(-0.58*cos(1.87*time));
    let nod=fxRotate(-0.06+0.27*sin(0.97*time));
    let roll=fxRotate(0.6*sin(time*0.8)+time*0.26);
    let pos=ro-fxCenter-vec3f(0,0.047*sin(time*1.91),-0.022);
    let u=pan*pos.xz;
    let v=pan*rd.xz;
    let eye=vec3f(u.x,nod*vec2f(pos.y,u.y));
    let ray=vec3f(v.x,nod*vec2f(rd.y,v.y));
    let o=vec3f(roll*eye.xy,eye.z);
    let d=vec3f(roll*ray.xy,ray.z);
    let reach=fxBall(o,d,0.332);
    var t=reach.x;
    var limit=10.0;
    let gold=vec3f(0.98,0.54,0.16);
    let blue=vec3f(0.099,0.68,1);
    var col=fxFloor(ro,rd,blue*0.12,0.30);
    for(var i=0;i<100 && t<reach.y;i++){
        let p=o+t*d;
        let h=optics(p,iris);
        if h.x<0.0006 {
            let e=vec2f(0.00092,-0.00092);
            let n=normalize(e.xyy*optics(p+e.xyy,iris).x+e.yxy*optics(p+e.yxy,iris).x
                           +e.yyx*optics(p+e.yyx,iris).x+e.xxx*optics(p+e.xxx,iris).x);
            let r=length(p.xy);
            let uMat=select(vec3f(0.066,0.116,0.24),gold,h.y==2);
            let ao=0.63+0.37*max(0.0,dot(normalize(vec3f(-0.58,0.85,0.44)),n));
            col=fxBrass(n,d,uMat)*ao*(0.82+0.24*noise3(p*136));
            if h.y==1.0 && p.z<0.0 {
                let marks=abs(sin(30.0*atan2(p.y,p.x)+14.0*p.z));
                col+=blue*fxGlow(marks,0.12)*smoothstep(0.06,0.13,r);
            }
            if h.y==3.0 {
                let leaf=fxFold(fxRotate(iris+0.65*r)*p.xy,8.0);
                let groove=abs(0.38*r-abs(leaf.y));
                col+=vec3f(0.39,0.51,0.66)*(0.42+0.34*leaf.y/r)+gold*fxGlow(groove,0.0014)*0.46;
            }
            if h.y==4.0 {
                let a=atan2(p.y,p.x);
                let strip=0.45+0.55*sin(a*67.0+17.0*noise3(54.0*p));
                let pupil=0.014+0.019*iris;
                let glint=pow(max(0.0,dot(reflect(d,n),normalize(vec3f(-0.28,0.46,1)))),164.0);
                col=blue*(strip*0.67+0.38)*smoothstep(pupil,pupil+0.003,r);
                col+=blue*fxGlow(r-pupil,0.0026)+vec3f(1.0,0.96,0.85)*glint;
            }
            if h.y>4.5 {col=blue*(0.68+0.52*abs(dot(n,d)));}
            limit=t;
            break;
        }
        t+=h.x*0.82;
    }
    let scan=boxRange(o,d,vec3f(-0.35,-0.35,0.16),vec3f(0.35,0.35,0.52));
    let span=min(limit,scan.y)-scan.x;
    if span>0 && iris>0.0 {
        let sweep=fxRotate(2.9*time);
        var optical=0.0;
        for(var i=0;i<36;i++){
            let p=o+d*(scan.x+span*(f32(i)+0.5)/36.0);
            let q=sweep*p.xy;
            let radius=0.079*iris+(p.z-0.16)*0.58;
            let cone=1.0-smoothstep(radius*0.86,radius,length(q));
            let fade=1.0-smoothstep(0.23,0.48,p.z);
            optical+=cone*fade*(0.48+4.7*exp(-8500.0*q.x*q.x));
        }
        col+=blue*optical*span/29.0*iris;
        for(var i=0;i<26;i++){
            let k=f32(i);
            let age=fract(0.97*time+0.618*k);
            let offset=fxPolar(k*2.4+time*0.57)*(0.07*iris+0.161*age);
            let point=vec3f(offset,0.17+0.31*age)-o;
            if dot(point,d)<limit {
                col+=blue*0.62*iris*sin(age*3.14159)*fxStar(point,d,0.0017);
            }
        }
    }
    for(var i=0;i<6;i++){
        let point=vec3f(fxPolar(f32(i)*fxTau/6.0)*0.295,-0.038)-o;
        if dot(point,d)<limit+0.018 {
            col+=blue*fxStar(point,d,0.008)*(0.36+0.17*sin(6*time+f32(i)));
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
