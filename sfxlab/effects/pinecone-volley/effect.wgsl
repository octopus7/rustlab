// Each scale has a local tilted basis. It stays attached to a common
// spindle until an upward release wave drives it out into the air.
fn shell(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let gold=vec3f(1.0,0.656,0.191);
    let green=vec3f(0.271,1.0,0.58);
    let wood=vec3f(0.49,0.19,0.067);
    let center=vec3f(0,0.311+0.021*sin(t*2.4),0);
    var col=fxFloor(ro,rd,green*0.082,0.273);
    var stop=4.0;
    let size=vec3f(0.077,0.229,0.077);
    let local=(ro-center)/size;
    let v=rd/size;
    let root=fxBall(local,normalize(v),1.0);
    if root.x<root.y {
        stop=root.x/length(v);
        let p=ro+rd*stop-center;
        let n=normalize(p/(size*size));
        let flutes=pow(abs(cos(8.0*atan2(p.z,p.x)+16.0*p.y)),6.0);
        col=fxBrass(n,rd,wood)+green*(0.29+0.47*flutes);
        col+=gold*fxGlow(p.y+0.23-fract(0.73*t)*0.46,0.012);
    }
    var glows=vec3f(0);
    for(var j=0;j<72;j++){
        let f=f32(j);
        let row=floor(f/8.0);
        let u=(row+0.5)/9.0;
        let density=pow(max(0.0,4.0*u*(1.0-u)),0.56)*(1.073-0.32*u);
        let seed=hash21(vec2f(f,54.1));
        let age=fract(t*0.413-u*0.319+0.087*seed);
        let arc=sin(age*3.14159);
        let flight=smoothstep(0.56,1.0,arc);
        let a=f*fxTau/8.0+row*0.369+t*0.924+flight*0.574;
        let radial=vec3f(cos(a),0,sin(a));
        let across=vec3f(-sin(a),0,cos(a));
        let lift=vec3f(0,1,0);
        let pitch=0.48+0.61*flight+0.18*(1.0-u);
        let rise=lift*cos(pitch)+radial*sin(pitch);
        let front=cross(across,rise);
        let width=0.042*density+0.011;
        let stretch=0.049+0.026*density;
        let r=density*(0.126-0.032*smoothstep(0.74,1.0,u))+0.074*flight+0.083*flight*seed;
        let y=(u-0.5)*0.464+0.062*flight*(seed-0.34);
        let pos=center+radial*r+lift*y;
        let delta=pos-ro;
        if fxRay(delta,rd)<0.094 {
            let basis=mat3x3f(across*width,rise*stretch,front*0.017);
            let invSize=vec3f(1.0/width,1.0/stretch,1.0/0.017);
            let origin=transpose(basis)*(-delta)*invSize*invSize;
            let ray=transpose(basis)*rd*invSize*invSize;
            let span=fxBall(origin,normalize(ray),1.0);
            let z=span.x/length(ray);
            if span.x<span.y && z<stop {
                let point=origin+ray*z;
                let n=normalize(basis*(point*invSize*invSize));
                let light=0.32+0.72*max(0.0,dot(n,normalize(vec3f(-0.68,0.79,0.62))));
                let rim=pow(clamp(1.0+dot(rd,n),0.0,1.0),2.36);
                let grain=noise3(point*vec3f(9,2,5)+vec3f(f));
                let ridge=smoothstep(0.33,0.97,point.y);
                let tint=mix(wood*0.64,gold*0.91,0.72*ridge+0.23*grain);
                col=tint*light+gold*0.27*rim;
                col+=green*0.57*flight*fxGlow(point.y-0.70+0.35*abs(point.x),0.069);
                col+=gold*0.51*fxGlow(point.x,0.049)*ridge;
                stop=z;
            }
        }
        let seedAge=clamp((age-0.19)/0.55,0.0,1.0);
        let radius=0.052+seedAge*(0.224+0.082*seed);
        let p=center+radial*radius+lift*((u-0.5)*0.323+0.132*sin(seedAge*3.14));
        let offset=p-ro;
        if dot(offset,rd)>stop {continue;}
        let pulse=sin(seedAge*3.14159);
        let trail=fxTrail(ro,rd,p,p-radial*0.058+across*0.023);
        let light=mix(gold,green,seed);
        glows+=light*pulse*(0.57*fxGlow(trail.x,0.0024)*(1.0-trail.y)+fxGlow(fxRay(offset,rd),0.0048));
        if j%11==0 {glows+=green*pulse*fxStar(offset,rd,0.0036);}
    }
    for(var i=0;i<27;i++){
        let f=f32(i);
        let power=fract(0.413*t+0.618034*f);
        let r=0.104+0.096*sin(power*3.14);
        let dir=fxPolar(2.3999*f+3.6*power);
        let spark=center+vec3f(dir*r,(power-0.5)*0.621).xzy-ro;
        if dot(spark,rd)<stop {
            glows+=gold*0.57*fxStar(spark,rd,0.0027)*sin(power*3.14159);
        }
    }
    return col+glows;
}
fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let j=0.229*(dpdx(rd)-dpdy(rd));
    return 0.5*(shell(ro,normalize(rd+j),t)+shell(ro,normalize(rd-j),t));
}
