// Spray originates at the three mesh roots. The first eruption, lock and
// retreat use different ballistic arcs. Small bubbles keep the surface alive.
const SEA_BLUE=vec3f(0.007,0.22,0.54);
const FOAM=vec3f(0.34,1.48,1.85);
fn root_at(j:f32)->vec3f {
    let b=bound(1,j);
    return enemy(0)+vec3f(b.x,0.012,b.z);
}
fn spray(a:vec4f)->Fx {
    let t=g.eye_time.w;
    let id=a.z;
    let j=floor(id/37.)%3.;
    let group=floor(id/111.);
    let seed=rand(id+123.);
    let other=rand(id+77.);
    let normal=radial(id*2.399963+1.37*other);
    var start=0.661+0.018*j+0.095*seed;
    var speed=1.43+other*3.19;
    var drift=0.37+1.1*rand(id+531.);
    if group==1. {start=1.02+0.087*seed;speed*=0.73;drift*=1.35;}
    if group==2. {start=3.29+0.13*seed;speed*=0.62;drift*=0.74;}
    let u=max(t-start,0.);
    let y=u*(speed-u*5.61);
    let p=root_at(j)+normal*(0.10+drift*u)+UP*y;
    let r=(0.005+0.018*pow(rand(id+351.),3.))*smoothstep(0.,0.036,y);
    let c=mix(SEA_BLUE,FOAM,smoothstep(0.3,1.,other));
    let tip=normalize(UP*(speed-11.22*u)+normal*drift);
    var fx=sprite(p,a.xy,r,vec4f(c,0.3),4.);
    let axis=vec2f(dot(tip,g.right.xyz),dot(tip,g.up.xyz));
    fx.pos+=tip*dot(axis,a.xy*2.-1.)*r*0.91;
    return fx;
}
fn bubble(a:vec4f)->Fx {
    let t=g.eye_time.w;
    let id=a.z;
    let seed=rand(id+39.);
    let k=fract(t*(0.5+0.57*seed)+rand(id+192.));
    let r=0.24+0.85*rand(id+412.);
    let y=(0.21+1.13*rand(id+209.))*k*k*(0.15+0.85*rise(0.));
    let p=enemy(0)+radial(2.4*id+k*0.18)*r+UP*(0.026+y);
    let fade=window(k,0.,0.27,0.73,1.)*window(t,0.39+0.18*r,0.65,3.45,3.86);
    let c=mix(SEA_BLUE,FOAM,0.25*seed);
    return sprite(p,a.xy,(0.009+0.026*seed*seed)*fade,vec4f(c,0.21),5.);
}
// Jets drawn along their centreline, with a foaming lip that thins at the crest.
fn splash(a:vec4f)->Fx{
    let t=g.eye_time.w;
    let j=a.z%3.;
    let id=a.z;
    let seed=rand(id+31.);
    let other=rand(id+91.);
    let start=0.663+0.017*j+0.066*seed;
    let out=t-3.267-0.103*seed;
    let k=select(t-start,out,out>=0.);
    let fall=select(1.,0.54,out>=0.);
    let energy=window(k,0.,0.126,0.143,0.463)*fall;
    let flow=window(t,0.59,0.74,3.46,3.754);
    let pressure=exp(-sqr((t-1.107)*14.));
    let u=a.x;
    let x=a.y*2.-1.;
    let body=pow(1.-u,1.33);
    let theta=2.39996*floor(id/3.)+0.94*j+1.43*seed;
    let curve=u*(0.15+other*0.42)*sin(3.7*t+theta);
    let dir=radial(theta+curve+0.19*sin(theta*4.+t*3.7));
    let energy_curve=energy*(0.19+0.49*other*other)+0.18*pressure*other;
    let f=0.022+0.039*sin(t*8.+id)*sin(t*8.5+id*0.37);
    let motion=flow*(0.055+f)+energy_curve;
    let spray_height=motion*u*(1.18-0.38*u);
    let curl=0.018*sin(7.*u+4.*t+id);
    let r=0.121+u*(0.086+seed*0.082)+u*u*(0.73*energy_curve*seed+curl);
    let width=0.005+body*0.155+0.045*energy_curve*u;
    let p=root_at(j)+dir*r+cross(dir,UP)*(x*width)+UP*(spray_height-0.006);
    let c=mix(SEA_BLUE,FOAM,smoothstep(0.18,1.,u))*(0.42+0.53*seed)*flow;
    return Fx(p,vec4f(c,0.36*flow),vec2f(u,x),6.);
}
fn ripple(a:vec4f)->Fx{
    let t=g.eye_time.w;
    let id=a.z;
    let finish=id>2.5;
    let z=id%3.;
    let start=select(0.975,3.37,finish)+z*0.058;
    let u=saturate((t-start)/select(0.44,0.56,finish));
    let radius=0.20+(1.-sqr(1.-u))*(1.36-0.11*z);
    let dir=radial(a.x*TAU);
    let energy=window(u,0.,0.10,0.18,1.);
    let r=radius+(a.y*2.-1.)*(0.012+0.024*z);
    let c=mix(FOAM,SEA_BLUE,0.5*z)*energy*(1.-0.73*u);
    return Fx(enemy(0)+dir*r+UP*(0.016+z*0.006),vec4f(c,0.),vec2f(a.x,2.*a.y-1.),1.);
}
const TIDE=vec3f(0.044,1.12,1.62);
const INK=vec3f(0.285,0.046,0.85);
const GOLD=vec3f(2.23,0.887,0.226);

fn snap()->f32 {
    let t=g.eye_time.w;
    return exp(-sqr((t-1.090)*19.))+0.63*exp(-sqr((t-3.183)*21.));
}
fn pearl()->vec3f {
    let t=g.eye_time.w;
    return caster(10)+vec3f(0.168-0.074*grip(0.),0.038+0.025*sin(9.*t),0.053);
}
fn size()->f32 {
    let t=g.eye_time.w;
    return (0.115-0.047*grip(0.)+0.018*cos(t*7.)+snap()*0.044)*charge();
}
fn corona(a:vec4f)->Fx{
    let t=g.eye_time.w;
    let id=a.z;
    let spin=select(1.,-1.,id==1.);
    let angle=TAU*a.x+2.2*t*spin+2.19*id;
    let axis=normalize(vec3f(1.,0.32*sin(t*3.+id),0.37*cos(t*3.+id)));
    let ortho=normalize(cross(axis,vec3f(0.2,0.4+0.51*sin(t*2.+id*2.1),0.59)));
    let d=axis*cos(angle)+ortho*sin(angle);
    let r=size()*(1.36+0.36*id+0.14*sin(angle*3.-1.5*t));
    let w=(0.002+0.016*(1.-a.x)*(1.-a.x))*charge();
    let p=pearl()+d*r;
    let ink=select(TIDE,INK*2.4,id==1.);
    let c=select(ink,GOLD,id==2.)*charge()*(1.-a.x)*(1.+snap());
    let tangent=ortho*cos(angle)-axis*sin(angle);
    return strip(p,tangent,a.xy,w,vec4f(c,0.));
}
fn vapor(a:vec4f)->Fx {
    let t=g.eye_time.w;
    let id=a.z;
    let k=fract(t*(0.68+0.68*rand(id+100.))+rand(id+33.));
    let d=mix(1.-k,k,grip(0.));
    let dir=radial(4.*d+2.3999*id+2.*t);
    let p=pearl()+(dir*(1.+2.2*k)+UP*(k*6.-2.3))*size();
    let c=select(TIDE,GOLD*0.92,id%5.==1.);
    let energy=charge()*window(k,0.,0.25,0.55,1.);
    return sprite(p,a.xy,0.013+0.032*rand(id+13.),vec4f(c*energy,0.),select(0.,2.,id%3.==1.));
}
// Three fine strands braid into a single taut command when the fist closes.
fn vein(u:f32,id:f32)->vec3f {
    let t=g.eye_time.w;
    let k=grip(0.);
    let end=mix(enemy(0)+mix(vec3f(-0.17,0.013,0.03),vec3f(0.,0.037,0.),sea()),enemy(1)+vec3f(-0.12,0.04,0.16),smoothstep(0.66,1.05,t));
    let a=11.*u+id*TAU/3.-6.2*t;
    let broad=sin(u*PI);
    let r=(0.117-0.077*k)*broad*(1.+0.31*sin(2.*a+2.1*t));
    let sag=-0.39+0.27*k+0.11*sin(t*2.9);
    return mix(pearl(),end,u)+vec3f(0.,r*sin(a)+sag*broad,r*cos(a));
}
fn tether(a:vec4f)->Fx{
    let t=g.eye_time.w;
    let core=a.z==0.;
    let reach=smoothstep(0.20,0.367,t);
    let u=a.x*reach;
    let p=vein(u,a.z);
    let k=grip(0.);
    let fade=window(t,0.205,0.315,3.13,3.34);
    let flow=0.5+0.5*cos(u*9.-t*7.);
    let burst=exp(-sqr((u-(t-0.903)*5.32)*7.));
    let head=exp(-sqr((u-(t-0.21)*6.37)*14.));
    let power=0.77*window(t,0.20,0.27,0.41,0.68)+0.42*window(t,0.77,0.99,1.09,1.39);
    let tail=window(u,0.,0.07,0.91,1.);
    let c=select(INK*1.56,TIDE,core);
    let w=(select(0.009,0.018,core)+0.016*power+0.023*burst+0.036*head)*(0.56+0.44*flow);
    let tint=c*(0.11+0.19*flow+power+0.033*k)+TIDE*head*1.55+GOLD*burst;
    return strip(p,vein(u+0.008,a.z)-p,a.xy,w,vec4f(tint*tail*fade,0.));
}
fn shuttle(a:vec4f)->Fx{
    let t=g.eye_time.w;
    let u=fract(t*0.63+rand(a.z+372.));
    let d=rand(a.z+100.);
    let p=vein(u,a.z%3.)+radial(2.39*a.z)*0.055+UP*(d-0.5)*0.091;
    let fade=window(u,0.,0.28,0.76,1.)*window(t,0.42,0.68,3.06,3.25);
    return sprite(p,a.xy,(0.01+d*0.017),vec4f(TIDE*0.86*fade,0.),0.);
}
// The three seals flare exactly once on contact and break on the release.
fn seal(a:vec4f)->Fx{
    let t=g.eye_time.w;
    let j=a.z;
    let p=select(mix(enemy(4+i32(j)),enemy(6+i32(j)),0.69),enemy(1)+UP*0.114,j>1.5);
    let power=window(t,0.974,1.095,1.135,1.377)+window(t,3.09,3.147,3.16,3.253);
    let r=select(0.194,0.317,j>1.5)*(1.02+0.16*sin(28.*t));
    let d=radial(TAU*a.x+3.*t);
    let tangent=cross(UP,d);
    let center=p+d*r+UP*0.087*cos(TAU*a.x+1.12*j);
    return strip(center,tangent,a.xy,0.013+0.017*power,vec4f(GOLD*power*1.3,0.));
}
fn flash(a:vec4f)->Fx{
    let t=g.eye_time.w;
    let j=a.z;
    let p=select(mix(enemy(4+i32(j)),enemy(6+i32(j)),0.69),enemy(1)+UP*0.114,j>1.5);
    let c=GOLD*snap()*0.68;
    return sprite(p+normalize(g.eye_time.xyz-p)*0.243,a.xy,0.297,vec4f(c,0.),2.);
}
// Each broken seal scatters along the tangent of its former binding.
fn release_sparks(a:vec4f)->Fx{
    let id=a.z;
    let j=id%3.;
    let u=max(g.eye_time.w-3.104-0.061*rand(id+83.),0.);
    let start=select(mix(enemy(4+i32(j)),enemy(6+i32(j)),0.73),enemy(1)+UP*0.12,j==2.);
    let dir=radial(2.39996*id);
    let tangent=cross(UP,dir);
    let seed=rand(id+531.);
    let velocity=dir*(0.51+0.86*seed)+tangent*0.72+UP*(0.34+1.15*rand(id+193.));
    let p=start+dir*select(0.15,0.26,j==2.)+velocity*u-UP*(4.91*u*u);
    let fade=window(u,0.,0.047,0.088,0.17+0.21*seed)*smoothstep(0.,0.09,p.y);
    let c=mix(GOLD,TIDE,smoothstep(0.08,0.34,u));
    return sprite(p,a.xy,(0.02+0.047*seed)*fade,vec4f(c*fade,0.),2.);
}
fn skill_fx(a:vec4f)->Fx {
    if a.w==11.{return release_sparks(a);}
    if a.w==1.{return spray(a);}
    if a.w==2.{return bubble(a);}
    if a.w==3.{return splash(a);}
    if a.w==4.{return ripple(a);}
    if a.w==5.{return corona(a);}
    if a.w==6.{return vapor(a);}
    if a.w==7.{return tether(a);}
    if a.w==8.{return shuttle(a);}
    if a.w==9.{return seal(a);}
    if a.w==10.{return flash(a);}
    if a.z==1.{return sprite(pearl(),a.xy,size()*1.22,vec4f(1.),7.);}
    if a.z==2.{return sprite(pearl(),a.xy,size()*4.31,vec4f(TIDE*(0.15+0.64*snap()),0.),2.);}
    return sprite(pearl(),a.xy,size()*3.74,vec4f(vec3f(0.017,0.117,0.45)*charge(),0.),0.);
}
fn skill_blend(v:FlameVary,base:vec4f)->vec4f{
    let p=v.uv;
    let r=length(p);
    if v.style==7.{
        let t=g.eye_time.w;
        let k=1.-smoothstep(0.75,0.83,r);
        let a=atan2(p.y,p.x+0.00001);
        let tide=0.5+0.5*cos(5.*a+12.*r+6.*t);
        let glow=exp(-abs(r-0.76)*19.);
        let eye=1.-smoothstep(0.022,0.087,abs(p.x)+0.18*abs(p.y));
        let iris=exp(-sqr((r-0.39)*14.))*(0.25+tide);
        let light=vec3f(0.02,0.9,1.42)*glow*(1.2+tide)+TIDE*iris*0.45+GOLD*eye*0.46;
        return vec4f(light*charge()+INK*0.38*k*tide*r,k*0.99);
    }
    if v.style==4. || v.style==5.{
        let edge=1.-smoothstep(0.65,1.,r);
        let rim=smoothstep(0.36,0.84,r);
        let highlight=exp(-sqr(length(p-vec2f(-0.27,0.47))*5.2));
        let body=select(0.37,0.043,v.style==5.);
        let c=base.rgb*(body+0.69*rim+saturate(-p.y)*0.45)+vec3f(1.54,2.16,2.33)*highlight;
        return vec4f(c*edge,edge*base.w);
    }
    if v.style==6. {
        let q=p.x;
        let x=p.y;
        let fade=1.-smoothstep(0.22,1.,abs(x));
        let t=g.eye_time.w;
        let rib=cos(7.*x+2.75*sin(12.*q-16.*t)+3.*q);
        let spray=0.5+0.5*cos(q*41.-t*42.+0.97*sin(17.*x+4.*t));
        let holes=smoothstep(0.13,0.48,0.39+0.22*rib+spray*0.6-q*0.22);
        let foam=exp(-sqr((x+0.16*sin(q*4.))*4.6));
        let k=fade*holes*(1.-smoothstep(0.91,1.,q))*(0.61+0.39*smoothstep(0.,0.09,q));
        return vec4f(base.rgb*k*(0.28+0.95*foam+0.23*rib+0.33*spray),base.w*k);
    }
    return base;
}
