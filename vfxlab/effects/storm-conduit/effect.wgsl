// Mirrored pole pieces and two oppositely wound copper coils.
fn winding(p:vec3f,gap:f32,phase:f32)->vec2f {
    let x=abs(p.x)-gap;
    let r=length(p.yz);
    let stud=length(vec2f(x-0.021,r))-0.021;
    var metal=min(stud,max(r-0.013,abs(x-0.044)-0.036));
    let radial=fxFold(p.yz,8.0);
    metal=min(metal,length(vec2f(abs(x-0.124)-0.064,r-0.104))-0.008);
    metal=min(metal,max(abs(abs(x-0.124)-0.064)-0.008,r-0.103));
    metal=min(metal,length(vec3f(abs(x-0.124)-0.066,radial.x-0.089,radial.y))-0.012);
    metal=min(metal,max(abs(x-0.213)-0.016,r+0.7*(x-0.21)-0.049));
    let segment=abs(x-0.125);
    let dielectric=max(segment-0.092,r-0.043);
    // Unwrap the polar angle to continue the spiral cleanly across its seam.
    let h=(x-0.075)/0.019-atan2(p.z,p.y)/fxTau-phase;
    let coil=max(segment-0.057,length(vec2f(r-0.063,(h-round(h))*0.019))-0.0072);
    var hit=vec2f(metal,1);
    if dielectric<hit.x {hit=vec2f(dielectric,2);}
    if coil<hit.x {hit=vec2f(coil,3);}
    return hit;
}

fn currentFrame(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let gap=0.139+0.021*cos(t*3.7);
    let bias=fxRotate(0.59*sin(t*1.67-1.37));
    let yaw=fxRotate(0.69*sin(t*1.24+1.29));
    let o0=yaw*ro.xz;
    let d0=yaw*rd.xz;
    let o=vec3f(bias*vec2f(o0.x,ro.y-0.34),o0.y);
    let d=vec3f(bias*vec2f(d0.x,rd.y),d0.y);
    let violet=vec3f(0.48,0.14,1.0);
    let amber=vec3f(1.0,0.43,0.037);
    var col=fxFloor(ro,rd,vec3f(0.134,0.047,0.17),0.32);
    let span=boxRange(o,d,vec3f(-0.397,-0.118,-0.118),vec3f(0.397,0.118,0.118));
    var z=span.x;
    var cutoff=12.0;
    for(var j=0;j<112 && z<span.y;j++) {
        let p=o+d*z;
        let item=winding(p,gap,t*1.23);
        if item.x<0.00038 {
            let e=vec2f(0.00049,-0.00049);
            let n=normalize(e.xyy*winding(p+e.xyy,gap,t*1.23).x+e.yyx*winding(p+e.yyx,gap,t*1.23).x
                           +e.yxy*winding(p+e.yxy,gap,t*1.23).x+e.xxx*winding(p+e.xxx,gap,t*1.23).x);
            let power=select(violet,amber,p.x>0);
            let x=abs(p.x)-gap;
            let patina=0.72+noise3(p*122.0)*0.31;
            col=fxBrass(n,d,vec3f(0.65,0.73,0.92))*patina;
            if item.y==2.0 {col=fxBrass(n,d,vec3f(0.11,0.081,0.15))+power*0.16;}
            if item.y==3.0 {
                let wave=0.5+0.5*cos(t*15.4+x*50.0);
                col=fxBrass(n,d,vec3f(0.92,0.34,0.14))+power*(0.34+wave*wave*0.76);
            }
            if x<0.068 {
                col+=power*(0.27+fxGlow(length(p.yz)-0.062,0.0021)+exp(-22.0*x));
            }
            if x>0.127 {
                let g=fxFold(fxRotate(1.8*t)*p.yz,8.0);
                let rune=abs(abs(g.y)+0.72*abs(g.x-0.063)-0.009);
                let r=length(p.yz);
                let signet=min(rune,min(abs(r-0.023),abs(r-0.075)));
                col+=power*(0.064+0.85*fxGlow(signet,0.00175)+fxGlow(r,0.007));
            }
            cutoff=z;
            break;
        }
        z+=item.x*0.81;
    }
    for(var j=0;j<6;j++){
        let f=f32(j);
        let rad=select(0.087+0.018*cos(t*4.71+f),0.0,j==0);
        var prior=vec3f(-gap,0,0);
        var nearest=1.0;
        var progress=0.0;
        for(var k=1;k<=31;k++){
            let h=f32(k)/31.0;
            let weight=sin(h*3.1415927);
            let arc=fxPolar(f*1.257+t*3.41+6.4*h)*rad;
            let twitch=vec2f(noise3(vec3f(t*8.9,f,f32(k))),noise3(vec3f(f32(k),f,t*7.7)))-0.5;
            let p=vec3f(mix(-gap,gap,h),weight*(arc+0.045*twitch));
            let segment=fxTrail(o,d,prior,p);
            if segment.z<cutoff && segment.x<nearest {
                nearest=segment.x;
                progress=h+(segment.y-1.0)/31.0;
            }
            prior=p;
        }
        let light=mix(violet,amber,smoothstep(0.33,0.67,progress));
        let strength=select(0.17+0.4*pow(0.5+0.5*sin(t*5.2+f),2.0),1.1,j==0);
        let width=select(0.0015,0.0037,j==0);
        col+=strength*(light*fxGlow(nearest,width*3.2)+vec3f(1.08,0.93,1.0)*fxGlow(nearest,width));
    }
    for(var i=0;i<2;i++) {
        let k=2.0*f32(i)-1.0;
        let root=vec3f(k*gap,0,0);
        let light=select(violet,amber,i==1);
        if dot(root-o,d)<cutoff+0.021 {
            col+=light*fxStar(root-o,d,0.016)+vec3f(1,0.91,0.72)*fxStar(root-o,d,0.005);
        }
        for(var j=0;j<23;j++) {
            let f=f32(j)+f32(i)*23.0;
            let h=fract(t*1.23+hash21(vec2f(f,0.3)));
            let dir=vec3f(-k*0.083,fxPolar(f*2.419)*(0.134+0.157*hash21(vec2f(2,f))));
            let a=root+dir*h-vec3f(0,0.064*h*h,0);
            let s=fxTrail(o,d,a,a-0.092*dir);
            if s.z<cutoff {
                col+=light*1.6*(1.0-h)*fxGlow(s.x,0.0022)*(1.0-s.y);
            }
        }
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let r=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(currentFrame(ro,normalize(rd+r),time)+currentFrame(ro,normalize(rd-r),time));
}
