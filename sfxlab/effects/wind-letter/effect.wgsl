// A bowed rectangular kite with radial struts and a perforated sail.
// The same parametric deformation locates the streamer attachment points.
fn bow(q:vec2f,t:f32)->f32 {
    return -0.96*q.x*q.x+0.012*cos(q.y*9.0-t*3.2)+0.006*sin(q.x*28.0+q.y*13.0-t*4.0);
}

fn kiteRay(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let center=vec3f(0.041*sin(t*1.75),0.418+0.025*sin(t*2.29),0.024*cos(t*1.24));
    let tilt=fxRotate(0.16+0.19*sin(t*1.47));
    let yaw=fxRotate(0.54*cos(t*1.24));
    let q=ro-center;
    // Measure streamer reach from the orbit pivot, not the moving kite.
    // Curl long ribbons inward when a gust would carry a tip out of frame.
    let off=yaw*(center-fxCenter).xz;
    let pivot=vec3f(tilt*vec2f(off.x,center.y-fxCenter.y),off.y);
    let u=yaw*q.xz;
    let v=yaw*rd.xz;
    let o=vec3f(tilt*vec2f(u.x,q.y),u.y);
    let d=vec3f(tilt*vec2f(v.x,rd.y),v.y);
    let cream=vec3f(1.0,0.90,0.67);
    let red=vec3f(0.82,0.074,0.09);
    let ink=vec3f(0.088,0.24,0.53);
    let gold=vec3f(1.0,0.61,0.14);
    var col=fxFloor(ro,rd,vec3f(0.059,0.071,0.134),0.32);
    var depth=10.0;
    let bounds=boxRange(o,d,vec3f(-0.189,-0.223,-0.071),vec3f(0.189,0.223,0.041));
    var tRay=bounds.x;
    for(var i=0;i<88 && tRay<bounds.y;i++){
        let p=o+d*tRay;
        let border=max(abs(p.x)-0.186,abs(p.y)-0.22);
        let r=length(p.xy);
        let cutout=0.057-r;
        let z=p.z-bow(p.xy,t);
        let paper=max(max(border,cutout),abs(z)-0.0016);
        let ribs=min(min(abs(p.x),abs(abs(p.x)-abs(p.y)*0.84)),abs(p.y));
        let sticks=length(vec2f(ribs,z+0.004))-0.0026;
        let brace=max(sticks,border);
        let dist=min(paper,brace);
        if dist<0.00038 {
            depth=tRay;
            let signZ=select(-1.0,1.0,z>0.0);
            let normal=normalize(vec3f(1.92*p.x-0.168*cos(p.x*28.0+p.y*13.0-t*4.0),
                   0.108*sin(p.y*9.0-t*3.2),1.0))*signZ;
            let stripe=abs(p.x)+0.84*abs(p.y);
            var tint=select(cream,ink,p.y>0.154 || p.y< -0.164);
            if stripe>0.217 && abs(p.y)<0.151 {tint=red;}
            if p.y< -0.06 && stripe>0.159 && stripe<0.21 {tint=ink;}
            if p.y>0.06 && stripe>0.159 && stripe<0.21 {tint=red;}
            let compass=fxFold(p.xy,12.0);
            let tooth=abs(compass.y)*1.88+compass.x;
            if tooth<0.128 {tint=select(red,ink,p.y<0.0);}
            if abs(tooth-0.126)<0.003 || abs(r-0.062)<0.003 || abs(border+0.008)<0.0028 {tint=gold;}
            let mark=fxFold(vec2f(p.x,abs(p.y)-0.188),6.0);
            if abs(mark.x-0.016)<0.003 {tint=gold;}
            let grain=0.85+0.12*noise3(p*324.0);
            let rim=0.37*pow(max(0.0,1.0+dot(normal,d)),2.0);
            col=tint*grain*(0.72+0.49*abs(dot(normal,normalize(vec3f(-0.56,0.22,1)))));
            col+=cream*rim+vec3f(0.36,0.13,0.016)*exp(-224.0*abs(cutout));
            if brace<paper {col=vec3f(0.32,0.17,0.057);}
            break;
        }
        tRay+=dist*0.68;
    }
    for(var n=0;n<3;n++){
        let lane=f32(n)-1.0;
        let base=vec2f(0.168*lane,-0.219);
        var a=vec3f(base,bow(base,t));
        var best=1.0;
        var hue=cream;
        var along=0.0;
        for(var i=1;i<=39;i++){
            let u0=f32(i)/39.0;
            let h=u0*(1.0-0.17*abs(lane));
            let wave=t*4.86+h*9.0+lane*0.73;
            let wind=(0.183*cos(t*2.1)+0.077*sin(wave))*h;
            let free=vec3f(base.x+wind,-0.219-0.26*h,-0.029+h*(0.17+0.064*cos(wave)));
            let delta=free+pivot;
            let reach=max(0.0,length(delta)-0.364);
            let b=free-normalize(delta)*(reach-0.061*(1.0-exp(-reach/0.061)));
            let line=fxTrail(o,d,a,b);
            let w=0.014*abs(cos(wave*0.83))+0.002;
            if line.z<depth && line.x-w<best {
                best=line.x-w;
                along=h;
                hue=select(red,ink,lane>0.0);
                if lane==0 {hue=cream;}
                hue*=0.71+0.33*sin(wave*1.58);
            }
            a=b;
        }
        if best<0.0 {col=select(hue,gold,best> -0.002 || fract(along*5.2)<0.063);}
        col+=gold*0.23*fxGlow(best,0.0019);
    }
    for(var j=0;j<36;j++){
        let k=f32(j);
        let age=fract(0.64*t+hash21(vec2f(k,0.17)));
        let radius=0.022+0.267*age*age;
        let pos=vec3f(fxPolar(k*2.31+age*3.1)*radius,(age-0.36)*0.66);
        let offset=pos-o;
        if dot(offset,d)>depth {continue;}
        col+=mix(gold,cream,age)*fxStar(offset,d,0.0031)*sin(age*3.14159);
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let offset=0.248*(dpdx(rd)+dpdy(rd));
    return 0.5*(kiteRay(ro,normalize(rd+offset),time)+kiteRay(ro,normalize(rd-offset),time));
}
