// Head, cuffs and feet are separate rigid coals. The molten gaps between
// pieces feed the gas sheath underneath the figure.
fn imp(p:vec3f,t:f32)->vec3f {
    let side=sign(p.x);
    let bob=sin(t*3.0);
    let q=vec3f(abs(p.x),p.y,p.z);
    let h=vec3f(q.x,q.y-0.132,q.z-0.009);
    let cheeks=fxBox(h,vec3f(0.116,0.071,0.058))-0.065;
    let torso=length((q-vec3f(0,-0.061,0))*vec3f(1.0,0.92,1.0))-0.111;
    var hit=vec3f(min(cheeks,torso),0.0,0.0);
    let eye=fxRotate(0.19)*(h.xy-vec2f(0.072,0.008));
    let blink=0.82*smoothstep(0.983,1.0,cos(2.16*t+0.52));
    let gaze=length(eye*vec2f(1.35*(1.0-blink),0.77))-0.025*(1.0-blink);
    let grin=fxRod(h,vec3f(0,-0.054,0.121),vec3f(0.042,-0.038+0.005*bob,0.121))-0.0058;
    let pupil=max(gaze,abs(h.z-0.121)-0.009);
    let mark=min(grin,pupil);
    if mark<hit.x {hit=vec3f(mark,1.0,gaze);}
    let hornStart=vec3f(0.094,0.241,-0.012);
    let hornTop=vec3f(0.184,0.371+0.009*bob,0.026);
    let u=clamp((p.y-0.225)/0.155,0.0,1.0);
    let taper=0.045*(1.0-u)+0.003;
    let horn=fxRod(q+vec3f(-0.03,0,0.018)*sin(3.14*u),hornStart,hornTop)-taper;
    if horn<hit.x {hit=vec3f(horn*0.74,2.0,u);}
    let flail=sin(3.0*t+side*1.83);
    let wrist=q-vec3f(0.203+0.039*flail,-0.045+0.083*flail,0.04+0.05*cos(4.0*t+side));
    let hand=length(wrist*vec3f(1.09,0.89,1.05))-0.057;
    let foot=length((q-vec3f(0.075,-0.191-0.021*flail,0.038))*vec3f(1.03,1.35,0.83))-0.052;
    let coal=min(hand,foot);
    if coal<hit.x {hit=vec3f(coal,0.0,1.0);}
    let band=length(vec2f(length(wrist.xz)-0.053,wrist.y-0.014))-0.012;
    let collar=length(vec2f(length(q.xz)-0.112,q.y+0.012))-0.018;
    let gem=length((q-vec3f(0,-0.054,0.113))*vec3f(1.0,0.83,1.0))-0.035;
    if min(band,collar)<hit.x {hit=vec3f(min(band,collar),2.0,0.0);}
    if gem<hit.x {hit=vec3f(gem,3.0,0.0);}
    return hit;
}

fn trace(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let bob=sin(3.0*time);
    let center=vec3f(0.028*sin(2.4*time),0.294+0.042*bob,0.015*cos(2.1*time));
    let yaw=fxRotate(0.45*sin(1.9*time));
    let origin=yaw*(ro-center).xz;
    let ray=yaw*rd.xz;
    let o=vec3f(origin.x,ro.y-center.y,origin.y);
    let d=vec3f(ray.x,rd.y,ray.y);
    let bounds=boxRange(o,d,vec3f(-0.325,-0.285,-0.22),vec3f(0.325,0.43,0.237));
    let blaze=vec3f(1.0,0.22,0.019);
    let gold=vec3f(1.0,0.69,0.139);
    let blue=vec3f(0.064,0.463,1.0);
    var col=fxFloor(ro,rd,blue*0.41,0.19);
    var z=8.0;
    var t=bounds.x;
    for(var i=0;i<90 && t<bounds.y;i++){
        let p=o+t*d;
        let g=imp(p,time);
        if g.x<0.00055 {
            z=t;
            let e=vec2f(0.00065,-0.00065);
            let n=normalize(e.xyy*imp(p+e.xyy,time).x+e.yxy*imp(p+e.yxy,time).x
                           +e.xxx*imp(p+e.xxx,time).x+e.yyx*imp(p+e.yyx,time).x);
            let edge=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            if g.y<0.5 {
                let tex=fbm3(p*32.0);
                let grain=noise3(p*97.0);
                let seam=abs(tex-0.461);
                let rim=vec3f(0.8,0.15,0.056)*edge;
                let cracks=(1.0-smoothstep(0.0,0.036,seam))*smoothstep(0.26,0.77,grain);
                let warmth=0.65+0.31*sin(3.0*time+p.y*21.0);
                let mask=1.0-smoothstep(0.01,0.091,p.z)*smoothstep(-0.001,0.056,p.y);
                col=vec3f(0.138,0.107,0.18)*(0.67+0.58*n.y+0.71*tex)+rim;
                col+=blaze*cracks*warmth*mask+blue*0.29*max(0.0,-n.y);
                let face=vec3f(abs(p.x)-0.072,p.y-0.14,p.z-0.128);
                col+=blaze*0.63*exp(-length(face)*26.0)+blaze*0.26*exp(-abs(p.y+0.014)*39.0);
            } else if g.y<1.5 {
                col=mix(vec3f(1.26,1.22,0.71),gold,smoothstep(-0.016,0.0,g.z))+vec3f(0.15);
            } else if g.y<2.5 {
                let tint=mix(vec3f(0.92,0.41,0.094),vec3f(0.26,0.061,0.032),g.z);
                col=fxBrass(n,d,tint)+blaze*0.3;
                col+=gold*0.37*(1.0-smoothstep(0.0,0.096,abs(fract(g.z*6.0)-0.5)));
            } else {
                let spec=pow(max(0.0,dot(n,normalize(vec3f(-0.41,0.55,0.75)))),18.0);
                col=blue*(0.93+0.63*n.y)+vec3f(0.67)*edge+vec3f(0.82)*spec;
            }
            break;
        }
        t+=g.x*0.88;
    }
    let plume=boxRange(o,d,vec3f(-0.27,-center.y,-0.22),vec3f(0.27,0.443,0.21));
    let ds=(min(z,plume.y)-plume.x)/55.0;
    var light=vec3f(0);
    var trans=1.0;
    if ds>0.0 {
        for(var k=0;k<55;k++){
            let p=o+(plume.x+(f32(k)+0.5)*ds)*d;
            let flow=vec3f(p.x,p.y-time*0.47,p.z);
            let noise=fbm3(flow*vec3f(21,11,21))-0.5;
            let r=length(p.xz+vec2f(0.041*sin(34.0*p.y-time*7.9),0.0));
            let heat=0.102-r+0.178*noise;
            let jet=heat-0.44*abs(p.y+0.177);
            let crest=heat-0.51*abs(p.y-0.238);
            let gas=max(jet,crest);
            let density=smoothstep(-0.011,0.052,gas)*smoothstep(0.0,0.067,p.y+center.y)
                    *(1.0-smoothstep(0.371,0.435,p.y));
            let a=1.0-exp(-ds*24.0*density);
            let burn=mix(blue,vec3f(0.59,1.0,1.2),smoothstep(0.011,0.096,gas));
            light+=trans*a*mix(burn,blaze+gold*density,smoothstep(-0.131,0.146,p.y));
            trans*=1.0-a;
        }
    }
    col=light+col*trans;
    for(var i=0;i<62;i++){
        let f=f32(i);
        let age=fract(0.67*time+0.618*f);
        let orbit=fxPolar(f*2.134+age*1.37+hash21(vec2f(f,11.51))*0.68)*(0.257+0.063*cos(f));
        let spark=vec3f(orbit.x,age*0.63-0.25,orbit.y)-o;
        if dot(spark,d)<z{
            col+=mix(blue,gold,age)*fxStar(spark,d,0.0014+0.0011*sin(f*42.0)*sin(f*42.0))*sin(age*3.14);
        }
    }
    let jewel=vec3f(0,-0.054,0.145)-o;
    if dot(jewel,d)<z+0.019 {col+=blue*fxStar(jewel,d,0.0052);}
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (trace(ro, normalize(rd + offset), time)
                + trace(ro, normalize(rd - offset), time));
}
