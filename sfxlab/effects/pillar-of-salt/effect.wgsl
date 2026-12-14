const halite=vec3f(1.0,0.49,0.42);
const glow=vec3f(1.0,0.81,0.36);
const curse=vec3f(0.34,0.046,0.57);

fn chamber(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let phase=fract(t/5.14);
    let blast=smoothstep(0.654,0.914,phase);
    let rise=smoothstep(0.04,0.623,phase);
    let cleanse=rise*(1.0-smoothstep(0.82,0.999,phase));
    let brine=0.04+0.58*cleanse;
    let core=vec3f(0,0.263+0.021*cos(4.0*t),0);
    var col=fxFloor(ro,rd,mix(curse,halite,cleanse)*0.22,0.29);
    var depth=7.0;
    var normal=vec3f(0,1,0);
    var surface=vec3f(0);
    var scale=vec3f(1);
    var layer=0.0;
    var base=core;
    let ball=fxBall(ro-core,rd,0.095+0.015*cos(2.9*t));
    if ball.y>ball.x {
        let p=ro+rd*ball.x-core;
        let v=normalize(p);
        let smoke=fbm3(vec3f(p.x,p.y-0.13*t,p.z)*25.0);
        let crack=fxGlow(smoke-0.45,0.021);
        let fresnel=pow(1.0-abs(dot(v,rd)),2.0);
        col=curse*(0.14+1.17*crack+fresnel);
        let light=smoothstep(0.02,0.24,brine-p.y-core.y);
        col=mix(col,(1.0+crack)*glow,light);
        depth=ball.x;
    }
    for(var j=0;j<8;j++){
        let row=f32(j);
        let count=select(select(9,7,j>3),5,j>5);
        let build=smoothstep(row*0.06,row*0.06+0.23,phase);
        let fade=1.0-smoothstep(0.728,0.958,phase);
        if build*fade<0.016 {continue;}
        for(var i=0;i<count;i++){
            let seed=vec2f(f32(i),row);
            let h=hash21(seed+vec2f(0.317,6.42));
            let a=fxTau*f32(i)/f32(count)+0.44*row+0.18*t+(1.0-build)*0.64;
            let v=fxPolar(a);
            let radius=0.156-row*0.011+0.021*h+0.127*(1.0-build);
            let r=radius+(0.13+0.099*h)*blast;
            let y=0.043+row*0.071+0.021*h+0.11*blast*(1.0-row*0.22);
            let position=vec3f(r*v.x,y,r*v.y);
            let side=(0.042+0.021*h)*build*fade;
            let extent=vec3f(side,side*(1.05+0.28*h),side*0.81);
            let angle=fxRotate(-a+0.21*h+blast*3.4);
            let tilt=fxRotate(-0.23+0.49*h+0.33*(build-1.0)+blast*5.1*h);
            let q=angle*(ro.xz-position.xz);
            let s=angle*rd.xz;
            let o=vec3f(tilt*vec2f(q.x,ro.y-y),q.y);
            let d=vec3f(tilt*vec2f(s.x,rd.y),s.y);
            let hit=boxRange(o,d,-extent,extent);
            if hit.y>hit.x && hit.x<depth {
                depth=hit.x;
                surface=o+d*depth;
                scale=extent;
                let f=abs(surface/extent);
                let n=sign(surface)*step(vec3f(max(f.x,max(f.y,f.z))-0.0002),f);
                let u=transpose(tilt)*n.xy;
                let w=transpose(angle)*vec2f(u.x,n.z);
                normal=normalize(vec3f(w.x,u.y,w.y));
                layer=h;
                base=position;
            }
        }
    }
    if scale.x<0.15 {
        let p=ro+rd*depth;
        let coord=abs(surface)/scale;
        let seam=1.0-max(min(coord.x,coord.y),max(min(coord.x,coord.z),min(coord.y,coord.z)));
        let vein=fbm3(surface*94.0+base*13.0);
        let diagonal=sin(37.8*vein+58.0*surface.x);
        let grain=0.65+0.29*vein+0.047*diagonal;
        let edge=fxGlow(seam,0.046);
        let color=mix(halite,vec3f(0.94,0.83,0.89),0.8*layer);
        let back=fxBrass(normal,rd,color);
        let bright=fxGlow(p.y-brine,0.032);
        let etched=fxGlow(seam-0.21-0.081*vein,0.026)+0.44*fxGlow(seam-0.32,0.018);
        let fracture=fxGlow(vein+surface.y*2.4-0.59,0.018);
        let fresnel=pow(1.0-abs(dot(normal,rd)),2.3);
        col=color*grain*(0.29+0.19*normal.y)+back*0.39;
        col+=vec3f(0.59,0.52,0.87)*(0.27*etched+0.19*fracture+0.45*fresnel);
        col+=glow*(0.36*edge+bright*(0.33+0.42*vein)+blast*0.33);
        col+=mix(curse,glow,cleanse)*0.32*exp(-length(p-core)*8.3);
    }
    let ring=fxPlane(ro,rd,vec3f(0,1,0),0.012);
    if ring>0 && ring<depth {
        let q=(ro+rd*ring).xz;
        let r=length(q);
        let f=fxFold(fxRotate(0.55*t)*q,12.0);
        let rune=abs(abs(f.x-0.272)*0.41+abs(f.y)-0.014);
        let lines=abs(abs(r-0.275)-0.042);
        col+=mix(curse,glow,cleanse)*fxGlow(min(rune,lines),0.0023);
    }
    for(var j=0;j<72;j++){
        let f=f32(j);
        let u=fract(0.3*t+0.618*f);
        let v=fxPolar(2.37*f+u*3.47+0.96*t);
        let rad=0.16+0.144*(0.5+0.5*cos(64.0*f))-0.035*u;
        let h=0.031+u*0.596;
        let p=vec3f(v.x*rad,h,v.y*rad);
        if dot(p-ro,rd)<depth {
            let glitter=fxGlow(fxRay(p-ro,rd),0.003);
            let flash=fxGlow(h-brine,0.049);
            col+=mix(curse,glow,smoothstep(h-0.09,h+0.09,brine))*(glitter+flash*fxStar(p-ro,rd,0.0038))*sin(u*3.14159);
        }
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.25;
    return 0.5*(chamber(ro,normalize(rd+delta),time)+chamber(ro,normalize(rd-delta),time));
}
