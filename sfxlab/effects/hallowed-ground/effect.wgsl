const amber=vec3f(1.0,0.50,0.082);
const amethyst=vec3f(0.39,0.25,0.92);

fn height(r:f32,t:f32)->f32 {
    return 0.048+0.041*pow(0.5+0.5*cos(25.0*r-3.2*t),3.0);
}

fn paving(p:vec3f,t:f32)->vec3f {
    let rad=length(p.xz);
    let j=clamp(floor((rad-0.079)/0.076),0.0,3.0);
    let mid=0.117+j*0.076;
    let split=fxFold(fxRotate(j*0.142)*p.xz,8.0+4.0*j);
    let slab=abs(rad-mid)-0.036;
    let az=split.x*tan(3.14159/(8.0+4.0*j))-abs(split.y)-0.0028;
    let cut=select(0.078-rad,min(az,-slab),rad>0.079);
    let h=height(select(0.02,mid,rad>0.079),t);
    let bevel=(p.y-h-cut+0.006)*0.71;
    let solid=max(bevel,max(abs(p.y-h*0.5)-0.5*h,-cut));
    return vec3f(solid,cut,h);
}

fn consecrate(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    var col=fxFloor(ro,rd,amethyst*0.23,0.39);
    let zone=boxRange(ro,rd,vec3f(-0.39,0,-0.39),vec3f(0.39,0.095,0.39));
    var k=zone.x;
    var depth=8.0;
    for(var i=0;i<80 && k<zone.y;i++){
        let p=ro+rd*k;
        let h=paving(p,t);
        if h.x<0.00051 {
            depth=k;
            let e=vec2f(0.00071,-0.00071);
            let n=normalize(e.xyy*paving(p+e.xyy,t).x+e.yyx*paving(p+e.yyx,t).x
                           +e.yxy*paving(p+e.yxy,t).x+e.xxx*paving(p+e.xxx,t).x);
            let stone=fbm3(vec3f(p.xz*18.0,p.y*2.0));
            let veins=pow(0.5+0.5*sin(29.0*stone+35.0*p.z),8.0);
            let radius=length(p.xz);
            let glyph=fxFold(p.xz,12.0);
            let crossbar=abs(length(glyph.xy-vec2f(0.25,0.07))-0.084);
            let arrow=abs(abs(glyph.x-0.174)*0.38+abs(glyph.y)-0.024);
            let curl=abs(length(glyph.xy-vec2f(0.283,-0.026))-0.042);
            let crest=abs(abs(glyph.x-0.335)*0.58+abs(glyph.y)-0.02);
            let sign=min(min(crossbar,arrow),min(curl,crest));
            let circle=abs(abs(radius-0.198)-0.119);
            let mark=min(min(sign,circle),abs(abs(glyph.x-0.039)*0.33+abs(glyph.y)-0.009));
            let pulse=smoothstep(0.045,0.091,h.z);
            col=mix(vec3f(0.07,0.045,0.14),vec3f(0.29,0.23,0.47),stone);
            col*=0.54+0.46*n.y+0.2*veins;
            if h.y<0.005 {col=fxBrass(n,rd,amber);}
            col+=amber*fxGlow(mark,0.0018)*(0.55+pulse);
            col+=amethyst*(0.04+pulse*0.42);
            if h.z-p.y>0.006 {
                let band=abs(abs(p.y-h.z*0.5)-h.z*0.28);
                let stamp=fxFold(p.xz,48.0);
                let inlay=abs(stamp.y)+0.8*abs(p.y-h.z*0.5);
                col=fxBrass(n,rd,amber)*0.55+amber*0.075;
                col+=amber*fxGlow(band,0.0011)*(0.3+0.42*pulse);
                if inlay<0.0065 {col=amethyst*1.3;}
            }
            break;
        }
        k+=0.78*h.x;
    }
    let spin=fxRotate(-0.92*t);
    let ring0=fxPlane(ro,rd,vec3f(0,1,0),0.11);
    if ring0>0 && ring0<depth {
        let q=spin*(ro+rd*ring0).xz;
        let f=fxFold(q,12.0);
        let line=abs(abs(f.x-0.268)+0.47*abs(f.y)-0.044);
        let disk=abs(length(q)-0.365);
        col+=amber*(fxGlow(line,0.0016)+fxGlow(disk,0.0025))*0.65;
    }
    for(var i=0;i<12;i++){
        let dir=fxPolar(t*0.92+f32(i)*fxTau/12.0);
        let energy=0.51+0.49*cos(f32(i)*1.570796-3.2*t);
        let h=0.12+energy*0.31;
        let base=vec3f(0.365*dir.x,0.11,0.365*dir.y);
        let shade=mix(amethyst,amber,energy*0.8);
        let beam=fxTrail(ro,rd,base,base+vec3f(-0.02*dir.x,h,-0.02*dir.y));
        if beam.z<depth {
            let fade=1.0-smoothstep(0.0,1.0,beam.y);
            col+=shade*(0.37*fxGlow(beam.x,0.014)+0.59*fxGlow(beam.x,0.0031))*fade;
            col+=shade*fxStar(base-ro,rd,0.003);
        }
    }
    let axis=vec3f(0,0.335+0.037*cos(3.2*t),0);
    for(var j=0;j<8;j++){
        let v=fxPolar(1.09*t+fxTau*f32(j)/8.0);
        let mid=axis+vec3f(v.x*0.1,0.0,v.y*0.1);
        let top=axis+vec3f(0,0.166,0);
        let tip=axis-vec3f(0,0.163,0);
        let f=fxTrail(ro,rd,mid,select(top,tip,j%2==1));
        let h=fxTrail(ro,rd,mid,select(tip,top,j%2==1));
        col+=amber*fxGlow(f.x,0.0021)+amethyst*fxGlow(h.x,0.0018);
        col+=amber*fxStar(mid-ro,rd,0.0024);
        for(var m=0;m<6;m++){
            let w=f32(j*6+m);
            let h=fract(0.37*t+w*0.618);
            let z=fxPolar(w*1.99+t*0.31)*(0.12+0.23*fract(w*0.39));
            let dust=vec3f(z.x,0.09+0.52*h,z.y)-ro;
            if dot(dust,rd)<depth {col+=mix(amber,amethyst,fract(w*0.57))*sin(3.14159*h)*fxGlow(fxRay(dust,rd),0.0029);}
        }
    }
    let flame=0.8+0.2*cos(t*5.8);
    col+=amber*fxStar(axis-ro,rd,0.013*flame);
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let stretch=vec3f(1.065,1.0,1.065);
    let direction=normalize(rd*stretch);
    let delta=(dpdx(direction)+dpdy(direction))*0.25;
    return 0.5*(consecrate(ro*stretch,normalize(direction+delta),time)
              +consecrate(ro*stretch,normalize(direction-delta),time));
}
