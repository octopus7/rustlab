// The nested web is a set of winding chord loops. Each inner loop starts
// midway along the preceding chords, making an actual radial net.
fn weave(ro: vec3f, rd: vec3f, t: f32) -> vec3f {
    let rotation=fxRotate(0.61*cos(t*0.93)-0.16);
    let u=rotation*ro.xz;
    let v=rotation*rd.xz;
    let pendulum=fxRotate(0.14*sin(t*1.96));
    let o=vec3f(pendulum*vec2f(u.x,ro.y-0.415),u.y);
    let d=vec3f(pendulum*vec2f(v.x,rd.y),v.y);
    let brass=vec3f(1.0,0.66,0.23);
    let blue=vec3f(0.073,0.78,0.86);
    let coral=vec3f(0.91,0.21,0.18);
    var col=fxFloor(ro,rd,vec3f(0.06,0.18,0.21),0.26);
    var depth=6.0;
    let bounds=boxRange(o,d,vec3f(-0.28,-0.28,-0.053),vec3f(0.28,0.28,0.053));
    var trail=bounds.x;
    for(var i=0;i<62 && trail<bounds.y;i++){
        let p=o+d*trail;
        let radius=length(p.xy);
        let ring=length(vec2f(radius-0.233,p.z))-0.015;
        let fold=fxFold(p.xy,12.0);
        let gem=length(vec3f(fold.x-0.231,fold.y,p.z))-0.023;
        if min(ring,gem)<0.00036 {
            depth=trail;
            let normal=normalize(p-vec3f(normalize(p.xy)*0.233,0));
            let angle=atan2(p.y,p.x);
            let wrap=fract(angle*22.91831+atan2(p.z,radius-0.233)/fxTau);
            let tint=mix(vec3f(0.25,0.093,0.038),brass,smoothstep(0.68,0.81,wrap));
            col=fxBrass(normal,d,tint)+0.13*tint;
            if gem<ring {
                let dir=fxPolar(fold.z*fxTau/12.0);
                let n=normalize(p-vec3f(dir*0.231,0));
                let hue=select(blue,coral,i32(fold.z)%3==0);
                col=fxBrass(n,d,hue)+0.23*hue;
            }
            break;
        }
        trail+=min(gem,ring)*0.93;
    }
    for(var j=0;j<8;j++) {
        let ring=f32(j);
        let r=0.227*pow(0.815,ring);
        let offset=ring*0.262;
        for(var k=0;k<12;k++) {
            let angle=fxTau*f32(k)/12.0+offset;
            let start=vec3f(fxPolar(angle)*r,0.0);
            let mid=vec3f(fxPolar(angle+0.261799)*r*0.815,0.004*sin(angle*2.0+t*2.3));
            let end=vec3f(fxPolar(angle+0.523599)*r,0.0);
            let a=fxTrail(o,d,start,mid);
            let b=fxTrail(o,d,mid,end);
            let s=select(a,b,b.x<a.x);
            if s.z>depth || s.x>0.024 {continue;}
            let c=mix(brass,blue,smoothstep(1.0,7.0,ring));
            let pulse=pow(0.50+0.50*cos(2.0*angle+ring*0.68-t*2.9),5.0);
            col+=c*fxGlow(s.x,0.0014)*(0.46+0.46*pulse);
            if (j+k)%5==0 {
                col+=blue*fxGlow(fxRay(mid-o,d),0.0044)*(0.91+pulse);
            }
        }
    }
    for(var i=0;i<5;i++){
        let f=f32(i)-2.0;
        let top=vec3f(fxPolar(-1.570796+f*0.519)*0.232,0.0);
        let length=0.185+0.019*cos(f*3.14);
        let swing=fxRotate(0.18*cos(1.8*t+0.75*f)+f*0.18);
        let line=swing*vec2f(0,-1);
        let a=top+vec3f(line*0.041,0);
        let b=top+vec3f(line*length,0.054*sin(t*1.5+f));
        let strand=fxTrail(o,d,top,a);
        if strand.z<depth {
            col+=brass*fxGlow(strand.x,0.0017);
            col+=blue*fxGlow(fxRay(a-o,d),0.0057);
        }
        let nib=fxTrail(o,d,a,b);
        if nib.z>depth || nib.x>0.052 {continue;}
        let forward=normalize(b-a);
        let along=normalize(cross(forward,vec3f(0.5*sin(f+t),0.0,1.0)));
        let normal=normalize(cross(along,forward));
        let plane=fxPlane(o-a,d,normal,0.0);
        if plane<0.0 || plane>depth {continue;}
        let p=o+d*plane-a;
        let v=dot(p,forward)/distance(b,a);
        if v<0.0 || v>1.0 {continue;}
        let uv=dot(p,along)+0.007*sin(v*3.14159);
        let width=0.026*pow(sin(3.141592*v),0.74)*(1.2-0.46*v);
        let barb=0.5+0.5*sin((v-4.2*abs(uv))*129.0);
        let fringe=1.0-smoothstep(width-0.001,width+0.001,abs(uv)+0.002*barb);
        let pigment=select(blue,coral,i%2==0);
        let color=mix(pigment,vec3f(0.97,0.83,0.62),smoothstep(0.67,0.72,v));
        let filling=color*(0.57+0.29*barb+0.13*sign(uv));
        col=mix(col,filling,fringe)+brass*fxGlow(uv,0.0012)*0.56;
    }
    // Motes approach from both faces of the woven surface and become
    // points of light caught in the central opening.
    for(var i=0;i<42;i++) {
        let f=f32(i);
        let age=fract(0.204*t+0.618034*f);
        let theta=f*2.71+age*1.8;
        let radius=0.011+(1.0-age)*(0.19+0.114*hash21(vec2f(f,2.5)));
        let mote=vec3f(fxPolar(theta)*radius,(1.0-age)*0.291*select(-1.0,1.0,i%2==0))-o;
        if dot(mote,d)>depth {continue;}
        let width=0.0019+0.0024*hash21(vec2f(f,1.8));
        let hue=select(blue,brass,i%3==0);
        col+=hue*fxStar(mote,d,width)*smoothstep(0.0,0.17,age)*(1.0-age);
    }
    let pulse=0.67+0.28*cos(t*3.91);
    col+=vec3f(0.85,0.93,1.0)*pulse*fxStar(-o,d,0.011)*select(0.0,1.0,dot(-o,d)<depth);
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(weave(ro, normalize(rd+offset), time) + weave(ro, normalize(rd-offset), time));
}
