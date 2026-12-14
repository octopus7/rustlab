const sun=vec3f(1.0,0.71,0.18);
const day=vec3f(0.98,0.88,0.67);
const dusk=vec3f(0.19,0.15,0.46);
const sky=vec3f(0.42,0.66,0.99);

fn heaven(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let shift=fxRotate(-0.33*t);
    let base=vec3f(0.0,0.569,0);
    let zone=boxRange(ro,rd,vec3f(-0.389,0.447,-0.389),vec3f(0.389,0.689,0.389));
    var col=fxFloor(ro,rd,dusk*0.42,0.369);
    var fog=vec3f(0);
    var alpha=1.0;
    let ds=(zone.y-zone.x)/54.0;
    for(var j=0;j<54 && zone.x<zone.y;j++){
        let p=ro+rd*(zone.x+(f32(j)+0.5)*ds)-base;
        let u=shift*p.xz;
        let r=length(u);
        let swell=noise3(vec3f(u.x*16.0,p.y*21.0-0.67*t,u.y*16.0));
        let detail=noise3(31.0*p+vec3f(t,0,0));
        let shape=length(vec2f(0.66*(r-0.228),p.y+0.018*(detail-0.5)));
        let edge=0.052+0.093*(swell-0.5)+0.038*(detail-0.5)-shape;
        let density=smoothstep(-0.013,0.009,edge)*(1.0-smoothstep(0.338,0.381,r));
        let warm=exp(-15.0*abs(r-0.115));
        let light=mix(dusk,sky,swell)*(0.37+1.07*max(-p.y*9.0,0.0));
        let tint=light+sun*warm*(0.72+0.21*cos(t*7.1))+day*max(-p.y*4.7,0.0)*swell;
        let block=1.0-exp(-65.0*ds*density);
        fog+=tint*block*alpha;
        alpha*=1.0-block;
    }
    col=col*alpha+fog;
    let eye=fxPlane(ro,rd,vec3f(0,1,0),0.572);
    if eye>0.0 {
        let q=shift*(ro+rd*eye).xz;
        let f=fxFold(q,12.0);
        let radius=length(q);
        let star=abs(abs(f.x-0.066)*0.34+abs(f.y)-0.015);
        let etch=min(abs(radius-0.121),star);
        col+=sun*fxGlow(etch,0.003)*max(0.39,alpha);
    }
    col+=day*fxStar(base-ro,rd,0.019)*(0.55+0.27*cos(t*6.2));
    let floor=fxPlane(ro,rd,vec3f(0,1,0),0.014);
    let stone=ro+rd*floor;
    if floor>0.0 {
        let f=fxFold(shift*stone.xz,8.0);
        let r=length(f.xy);
        let band=abs(abs(r-0.327)-0.013);
        let curl=abs(length(vec2f(f.x-0.237,abs(f.y)-0.109))-0.085);
        let arrow=abs(abs(f.x-0.137)*0.51+abs(f.y)-0.036);
        col+=sun*fxGlow(min(min(band,curl),arrow),0.0022)*0.51;
    }
    for(var j=0;j<11;j++){
        let f=f32(j);
        let phase=fract((t+0.245*f)/2.695);
        let age=phase*2.695;
        let angle=fxTau*(4.0*f+3.53)/11.0+0.33*t;
        let v=fxPolar(angle);
        let r=0.116+0.141*fract(0.618*f+0.27);
        let targetPos=vec3f(v.x*r,0.023,v.y*r);
        let start=base+vec3f(v.x*0.183,0,v.y*0.183);
        let tip=mix(start,targetPos,smoothstep(0.0,0.23,age));
        let end=mix(start,targetPos,smoothstep(0.26,0.68,age));
        let fade=1.0-smoothstep(0.23,0.72,age);
        let shock=smoothstep(0.14,0.24,age)*(1.0-smoothstep(0.25,0.93,age));
        let u=clamp((age-0.229)*1.53,0.0,1.0);
        if age<0.72 {
            let line=fxTrail(ro,rd,tip,end);
            col+=day*fxGlow(line.x,0.0037)*fade;
            col+=sun*fxGlow(line.x,0.019)*0.51*fade;
            col+=sun*fxStar(tip-ro,rd,0.009)*fade;
        }
        if floor>0.0 {
            let q=stone.xz-targetPos.xz;
            let r=length(q);
            let f=fxFold(q,6.0);
            let star=abs(abs(f.x-0.037)*0.46+abs(f.y)-0.014);
            col+=mix(sky,sun,shock)*fxGlow(r-0.086*u,0.0037)*shock;
            col+=sun*fxGlow(star,0.0017)*0.78*shock;
            col+=sun*exp(-31.0*r)*shock;
        }
        if u>0.0 && u<1.0 {
            for(var i=0;i<15;i++){
                let h=f32(i);
                let z=fxPolar(h*2.4+f);
                let height=0.095+0.113*fract(h*0.618);
                let distance=0.058+0.066*fract(h*0.379);
                let p=targetPos+vec3f(z.x*distance*u,4.0*height*u*(1.0-u),z.y*distance*u);
                let q=p-vec3f(z.x*distance,4.0*height*(1.0-2.0*u),z.y*distance)*0.069;
                let spark=fxTrail(ro,rd,p,q);
                col+=mix(sun,sky,fract(h*0.91))*fxGlow(spark.x,0.0024)*(1.0-u);
            }
        }
    }
    for(var j=0;j<47;j++){
        let f=f32(j);
        let h=fract(f*0.618034+0.713*t);
        let v=fxPolar(f*2.7+t*0.137)*(0.18+0.153*fract(0.47*f));
        let p=vec3f(v.x,0.54-0.496*h,v.y);
        let dust=fxTrail(ro,rd,p,p+vec3f(0,0.014,0));
        col+=mix(sky,sun,fract(f*0.211))*fxGlow(dust.x,0.0018)*sin(h*3.14159)*(1.0-dust.y)*0.52;
    }
    return col;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let v=(dpdx(rd)+dpdy(rd))*0.25;
    return 0.5*(heaven(ro,normalize(rd+v),time)+heaven(ro,normalize(rd-v),time));
}
