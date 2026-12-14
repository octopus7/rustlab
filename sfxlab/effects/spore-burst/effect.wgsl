fn puff(p:vec3f,t:f32)->vec3f {
    var m=vec3f(5,0,0);
    for(var i=0;i<3;i++){
        let f=f32(i)-1.0;
        let press=0.5+0.5*cos(3.21*t+1.71*f);
        let size=0.128-0.047*abs(f);
        let center=vec3f(0.179*f,size*0.78,-0.121+0.177*abs(f));
        let q=(p-center)/size;
        let r=length(q.xz);
        let u=q.y/(1.03+0.21*press);
        let shell=length(vec2f(r*(1.11+0.19*u),u))-0.97;
        let nozzle=0.17+0.13*(1.0-press);
        let d=max(shell*0.69,min(nozzle-r,u-0.47))*size;
        if d<m.x {m=vec3f(d,1.0+press*0.67,u);}
        let rim=length(vec2f(r-nozzle,u-0.892))-0.071;
        if rim*size<m.x {m=vec3f(rim*size,2,press);}
        let foot=fxFold(q.xz,9.0);
        let v=clamp(foot.x/1.46,0.0,1.0);
        let radius=0.173*pow(max(0.0,sin(v*3.14159)),0.72);
        let bend=0.782-0.38*sin(2.74*v)+0.113*v*sin(foot.z*2.34);
        let leg=max(max(abs(foot.y)-radius,abs(q.y+bend)-radius*0.68),foot.x-1.46);
        if leg*size<m.x {m=vec3f(leg*size,3,q.y);}
    }
    return m;
}

// A rising plume spreads as it cools. Rotating the coordinate frame with
// height rolls the noise into eddies instead of scrolling a static cloud.
fn cloud(p:vec3f,t:f32)->vec2f {
    let h=clamp((p.y-0.13)/0.581,0.0,1.0);
    let axis=vec2f(0.087*h*sin(5.33*h-1.96*t),-0.074+0.081*h*cos(6.23*h-2.61*t));
    let local=fxRotate(1.92*h-0.61*t)*(p.xz-axis);
    let q=vec3f(local.x*0.81,p.y-0.251*t,local.y);
    let swirl=fbm3(q*8.21);
    let noise=fbm3(19.8*q+vec3f(swirl*2.49,0.159*t,0.64*t));
    let swell=0.5+0.5*cos(3.21*t-7.85*h);
    let core=0.064+0.091*swell+0.171*h;
    let density=1.0-length(local)/core+0.86*(swirl-0.48)+0.71*(noise-0.52);
    let side=max(0.0,1.0-length(vec2f(abs(p.x)-0.161,p.z-0.061))/0.124);
    let jet=max(0.0,1.0-length(vec2f(abs(p.x)-0.179,p.z-0.056))/0.036);
    let coreJet=max(0.0,1.0-length(p.xz-vec2f(0,-0.121))/0.046);
    let cone=max(jet,coreJet)*(1.0-smoothstep(0.275,0.431,p.y));
    let mass=max(max(density,cone),side*(1.0-smoothstep(0.23,0.45,p.y))+0.61*(noise-0.61));
    let fade=smoothstep(0.0,0.083,h)*(1.0-smoothstep(0.59,1.0,h));
    return vec2f(smoothstep(0.106,0.927,mass)*fade,noise+0.29*swell);
}

fn mist(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let lime=vec3f(0.57,1.0,0.186);
    let teal=vec3f(0.041,0.54,0.311);
    let honey=vec3f(1.0,0.843,0.197);
    var color=fxFloor(ro,rd,vec3f(0.031,0.12,0.078),0.361);
    let base=boxRange(ro,rd,vec3f(-0.312,0,-0.291),vec3f(0.312,0.302,0.21));
    var z=base.x;
    var stop=3.3;
    for(var j=0;j<106 && z<base.y;j++){
        let p=ro+rd*z;
        let hit=puff(p,t);
        if hit.x<0.00052 {
            let e=vec2f(0.00071,-0.00071);
            let n=normalize(e.xyy*puff(p+e.xyy,t).x+e.yyx*puff(p+e.yyx,t).x+
                           e.yxy*puff(p+e.yxy,t).x+e.xxx*puff(p+e.xxx,t).x);
            let light=0.36+0.71*max(0.0,dot(n,normalize(vec3f(-0.44,0.79,0.39))));
            let rim=pow(clamp(dot(n,rd)+1.0,0.0,1.0),2.5);
            let scales=fbm3(p*131.0);
            let skin=mix(vec3f(0.16,0.045,0.29),vec3f(0.71,0.46,0.77),smoothstep(0.18,0.74,scales));
            color=skin*light+teal*0.59*rim;
            if hit.y<2.0 {
                color+=lime*(0.47+0.53*(hit.y-1.0))*smoothstep(0.62,0.77,scales);
                color+=lime*fxGlow(hit.z-0.823,0.076)*0.37;
            } else if hit.y==2.0 {
                color=lime*(1.21-0.51*hit.z)+honey*rim;
            } else {
                color=mix(teal,lime,0.31)*light*scales;
            }
            stop=z;
            break;
        }
        z+=0.674*hit.x;
    }
    let span=boxRange(ro,rd,vec3f(-0.46,0.129,-0.487),vec3f(0.46,0.712,0.389));
    let jitter=hash21(floor(rd.xy*971.0));
    var transmittance=1.0;
    var glow=vec3f(0);
    z=span.x+jitter*0.0081;
    for(var k=0;k<125 && z<min(stop,span.y);k++){
        let p=ro+rd*z;
        let smoke=cloud(p,t);
        let alpha=smoke.x*0.061;
        let ink=mix(teal,lime,smoothstep(0.36,0.947,smoke.y));
        glow+=transmittance*alpha*ink*(0.56+0.67*smoke.y);
        transmittance*=1.0-alpha;
        z+=0.0081;
    }
    color=color*transmittance+glow;
    for(var i=0;i<124;i++){
        let f=f32(i);
        let seed=hash21(vec2f(f,1.384));
        let age=fract(t*(0.294+0.134*seed)+f*0.618034);
        let lane=f32(i%3)-1.0;
        let start=vec3f(0.179*lane,0.248-0.09*abs(lane),-0.121+0.177*abs(lane));
        let wind=fxPolar(f*2.39996+age*4.77);
        let r=(0.066+0.126*seed)*sin(2.57*age);
        let offset=start+vec3f(wind.x*r,age*(0.321+0.109*seed),wind.y*r)-ro;
        if dot(offset,rd)>stop {continue;}
        let power=sin(3.14*age);
        color+=mix(lime,honey,seed)*power*fxGlow(fxRay(offset,rd),0.002+0.0024*seed);
        if i%14==0 {color+=honey*power*fxStar(offset,rd,0.0033);}
    }
    return color;
}
fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(mist(ro,normalize(rd-delta),t)+mist(ro,normalize(rd+delta),t));
}
