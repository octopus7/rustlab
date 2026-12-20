const dawn=vec3f(0.99,0.52,0.097);
const opal=vec3f(0.39,0.85,0.99);
const light=vec3f(0.96,0.89,0.69);

fn filament(u:f32,a:f32,t:f32)->vec3f {
    let bloom=0.5+0.5*cos(t*2.26-u*4.19);
    let spread=0.096+0.215*bloom;
    let r=0.039+spread*sin(u*3.14159);
    let v=fxPolar(a+0.84*t+1.69*u)*r;
    let h=0.035+0.564*u+0.039*sin(a*3.0+2.61*t)*u;
    return vec3f(v.x,h,v.y);
}

fn blossom(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    var col=fxFloor(ro,rd,dawn*0.23,0.356);
    let base=fxPlane(ro,rd,vec3f(0,1,0),0.021);
    if base>0.0 {
        let q=(ro+rd*base).xz;
        let f=fxFold(fxRotate(-0.34*t)*q,12.0);
        let r=length(q);
        let leaf=abs(abs(f.x-0.198)*0.36+abs(f.y)-0.043);
        let core=abs(length(f.xy-vec2f(0.223,0.018))-0.018);
        let band=abs(abs(r-0.327)-0.011);
        let glow=0.5+0.5*cos(t*4.3+f.z*1.0472);
        col+=dawn*(fxGlow(leaf,0.0029)+fxGlow(band,0.0021))*(0.49+0.43*glow);
        col+=opal*fxGlow(core,0.0019);
    }
    let axis=fxTrail(ro,rd,vec3f(0,0.037,0),vec3f(0,0.592,0));
    let wave=fract(0.57*t+0.39);
    let strength=sin(3.14159*axis.y);
    col+=light*fxGlow(axis.x,0.0038)*(0.29+0.29*strength);
    col+=dawn*fxGlow(axis.x,0.048)*strength*0.31;
    for(var j=0;j<12;j++){
        let f=f32(j);
        let a=f*0.523599;
        let color=select(dawn,opal,j%2==1);
        var last=filament(0.0,a,t);
        var strongest=0.0;
        for(var i=1;i<=25;i++){
            let u=f32(i)/25.0;
            let p=filament(u,a,t);
            let seg=fxTrail(ro,rd,last,p);
            let h=(f32(i)-1.0+seg.y)/25.0;
            let pulse=exp(-18.0*abs(wave-h))*sin(wave*3.14159);
            let fade=0.26+0.46*sin(h*3.14159);
            let mark=fxGlow(seg.x,0.0018+0.0019*pulse);
            strongest=max(strongest,mark*(0.71+0.63*pulse)*fade);
            last=p;
        }
        col+=color*strongest;
        let petal=filament(wave,a,t);
        col+=color*fxStar(petal-ro,rd,0.0041)*sin(3.14159*wave);
        for(var j=0;j<6;j++){
            let seed=f32(j);
            let u=fract(t*0.51+seed*0.619+0.39*f);
            let p=filament(u,a,t);
            let v=fxPolar(seed*2.391+f)*sin(u*3.14159);
            let q=p+vec3f(v.x,0,v.y)*0.044;
            col+=color*fxGlow(fxRay(q-ro,rd),0.0028)*sin(u*3.14159);
        }
    }
    let tip=vec3f(0,0.592,0);
    col+=light*fxStar(tip-ro,rd,0.011);
    let star=fxPlane(ro,rd,vec3f(0,1,0),0.57);
    if star>0.0 {
        let q=(ro+rd*star).xz;
        let f=fxFold(fxRotate(0.64*t)*q,8.0);
        let crest=abs(abs(f.x-0.097)*0.47+abs(f.y)-0.017);
        col+=dawn*fxGlow(crest,0.0029)*0.73;
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let v=(dpdx(rd)-dpdy(rd))*0.25;
    return 0.5*(blossom(ro,normalize(rd+v),time)+blossom(ro,normalize(rd-v),time));
}
