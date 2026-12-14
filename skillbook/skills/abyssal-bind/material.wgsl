fn sea()->f32 {return window(g.eye_time.w,0.35,0.66,3.45,3.97);}
fn charge()->f32 {return window(g.eye_time.w,0.,0.24,3.12,3.48);}
fn skill_ambient()->f32 {return 1.-sea()*0.23;}
fn skill_light(j:i32)->Light {
    if j==0{return Light(vec4f(pearl(),0.18),vec4f(vec3f(0.003,0.039,0.088)*charge()*(1.+snap()),0.));}
    if j==1{return Light(vec4f(enemy(0)+UP*0.16,0.62),vec4f(vec3f(0.04,0.16,0.32)*sea(),0.));}
    if j==2{return Light(vec4f(enemy(1)+vec3f(-0.13,0.18,0.19),0.42),vec4f(vec3f(0.151,0.056,0.022)*snap()+vec3f(0.006,0.019,0.046)*grip(0.),0.));}
    return Light(vec4f(0.,0.,0.,1.),vec4f(0.));
}
fn skill_color(i:Vary,n0:vec3f,v:vec3f)->vec3f{
    let p=i.p;
    let t=g.eye_time.w;
    let a=i.local.y*TAU;
    let u=saturate(i.local.x);
    let fleck=noise(114.*p);
    let cells=fbm(vec3f(u*34.,cos(a)*3.8,sin(a)*3.8)+4.*i.local.z);
    let stomach=smoothstep(0.49,0.72,cos(a)+0.21*(cells-0.5));
    let gloss=vec3f(0.32,0.57,0.71);
    let n=normalize(n0+0.055*(vec3f(noise(p*63.),fleck,noise(p*87.))-0.5));
    let fresnel=pow(saturate(1.-abs(dot(n,v))),2.7);
    let key=normalize(vec3f(-0.6,1.,0.36));
    let back=normalize(vec3f(0.47,0.72,-0.76));
    let ao=ambient_visibility(p,n);
    let visibility=sun_visibility(p,n);
    let bounce=pow(1.-saturate(p.y),2.);
    let facing=saturate(dot(n,key));
    let edge=saturate(dot(n,back));
    let shade=vec3f(0.197,0.18,0.36)+vec3f(1.18,0.961,1.01)*facing*visibility
       +vec3f(0.3,0.87,1.31)*edge+vec3f(0.026,0.56,1.06)*bounce;
    var skin=mix(vec3f(0.029,0.007,0.077),vec3f(0.185,0.038,0.455),smoothstep(0.25,0.85,cells));
    let belly=mix(vec3f(0.03,0.008,0.061),vec3f(0.21,0.036,0.186),cells);
    skin=mix(skin,belly,stomach);
    let pole=abs(acos(clamp(cos(a),-1.,1.)));
    let stripe=pole-1.04-0.048*sin(u*56.)-0.14*(cells-0.5);
    let mark=0.37+0.63*pow(0.5+0.5*cos(31.*u-4.*t),2.);
    let wave=exp(-sqr(5.4*(u-(t-0.65)*2.3)));
    let trace=exp(-sqr(stripe*16.0))+0.37*exp(-sqr((stripe-0.237)*26.));
    let dotfield=smoothstep(0.663,0.778,cells)*(0.42+0.58*fleck);
    var glow=vec3f(0.024,1.02,1.48)*(trace*mark+dotfield+wave*trace);
    if i.paint.w>10.5 {
        let lip=saturate(i.local.x);
        let inside=smoothstep(0.67,0.92,i.local.y);
        skin=mix(vec3f(0.19,0.027,0.156),vec3f(0.016,0.003,0.062),inside);
        skin=mix(skin,vec3f(0.15,0.42,0.53),lip*lip);
        glow=vec3f(0.008,0.43,0.66)*pow(lip,5.)*(0.69+0.32*cos(i.local.z*28.-t*4.));
    }
    var col=skin*shade*(0.46+0.54*ao)+glow;
    let reflect_dir=reflect(-v,n);
    let streak=exp(-sqr((reflect_dir.y-0.53)*8.));
    col+=vec3f(0.043,0.116,0.23)*streak*(0.38+0.62*fleck);
    col+=vec3f(0.07,0.39,0.59)*fresnel*(edge+0.36+0.66*bounce);
    col+=gloss*(0.85*blinn(n,v,key,96.)*visibility+1.56*blinn(n,v,back,74.));
    col+=vec3f(0.005,0.052,0.135)*bounce*saturate(0.8-n.y);
    return col*(0.64+0.36*smoothstep(0.,0.13,p.y));
}
fn undercurrent(p:vec2f,t:f32)->vec2f{
    let r=length(p);
    let a=2.6*r-1.63*t+0.52*sin(3.*r-1.6*t);
    let q=vec2f(p.x*cos(a)-p.y*sin(a),p.x*sin(a)+p.y*cos(a));
    let choppy=fbm(vec3f(5.5*q,1.44*t));
    let grains=noise(vec3f(23.*q,2.1*t));
    return vec2f(choppy,grains);
}
fn ring(x:f32,w:f32)->f32{return 1.-smoothstep(0.,max(w,0.001),abs(x));}
fn water(p:vec3f,lit:vec3f,v:vec3f)->vec3f{
    let k=sea();
    let t=g.eye_time.w;
    let q=p.xz-enemy(0).xz-vec2f(-0.17,0.03)*(1.-k)*(1.-smoothstep(0.52,0.66,t));
    let r=length(q);
    if k<0.0001 || r>1.72{return lit;}
    let rim=1.147*k;
    let surf=undercurrent(q,t);
    let swirl=surf.x-0.51;
    let detail=surf.y-0.49;
    let a=atan2(q.y,q.x+0.00001);
    let wave=0.012*sin(11.*a+t*3.)+0.02*sin(5.*a-t*4.);
    let edge=r-rim-(0.126*swirl+wave+0.024*detail)*k;
    let fall=smoothstep(0.79,1.09,r);
    let crest=0.5+0.5*cos(26.*r+6.*a-7.*t+4.*swirl);
    let foam=smoothstep(0.48,0.83,surf.x+0.19*detail+0.13*crest);
    var wake=0.;
    var foam_ring=0.;
    for(var i=0;i<3;i++){
        let source=bound(1,f32(i)).xz;
        let d=length(q-source)+swirl*0.038;
        let k0=window(t,0.58,0.76,3.52,3.9);
        wake+=k0*ring(d-0.15,0.117)*(0.28+foam);
        let travel=fract(d*2.85-1.73*t+0.14*f32(i));
        foam_ring+=k0*exp(-d*4.1)*ring(travel-0.4,0.13);
    }
    let deep=vec3f(0.002,0.004,0.017);
    let violet=vec3f(0.023,0.011,0.115);
    let cyan=vec3f(0.013,0.77,0.97);
    let aqua=vec3f(0.015,0.26,0.54);
    let pale=vec3f(0.177,1.13,1.28);
    let fres=pow(1.-saturate(v.y),2.);
    let shadow=ambient_visibility(p,UP);
    let streak=smoothstep(0.42,0.87,swirl+crest*0.71+detail*0.24);
    let shine=reflection(p+vec3f(0.09*swirl,0.,0.05*detail),surf.y);
    var c=mix(deep,violet,0.17+0.66*surf.x);
    c+=aqua*(0.05*surf.y+0.11*crest+0.21*streak+0.09*foam)*fall;
    c+=aqua*(0.105*streak+0.017*foam)+shine*(0.18+0.49*fres+0.13*swirl);
    c*=0.13+0.87*shadow;
    c+=cyan*(wake*0.29+foam_ring*0.47)*(0.49+0.51*surf.y);
    let wall=ring(edge+0.014,0.137);
    c+=aqua*wall*(0.063+0.45*foam);
    let lip=ring(edge,0.029)*mix(0.05,1.24,foam);
    let shore=ring(edge+0.068+0.025*swirl,0.006);
    let flash=exp(-sqr((t-0.684)*16.))+0.51*exp(-sqr((t-1.09)*23.));
    let pulse=1.+flash;
    c+=cyan*shore*(0.08+streak*0.32);
    let fade=smoothstep(0.,0.19,k);
    let shade=1.-0.41*fade*(1.-smoothstep(0.,0.45,edge));
    let pool=mix(lit*shade,c,fade*(1.-smoothstep(-0.012,0.009,edge)));
    let wet=pale*(lip+0.11*wall*wall+0.23*ring(edge-0.016,0.007)*streak);
    let swell=ring(edge-0.074,0.006)*saturate(0.58+cos(5.*a+2.*t+7.*swirl));
    let echo=ring(r-1.29,0.004)*smoothstep(0.87,1.,k);
    let runes=ring(r-1.255,0.027)*soft_line(wrap((a-t*0.116)/TAU,56.),0.048)*step(0.32,cos(a*7.-0.81*t));
    let outer=(swell*0.45+0.36*echo+0.48*runes*smoothstep(0.94,1.,k))*aqua;
    return pool+fade*pulse*(wet+outer);
}
fn skill_tint(i:Vary,lit:vec3f,n:vec3f,v:vec3f)->vec3f {
    if i.paint.w==5. && n.y>0.9{return water(i.p,lit,v);}
    // The trapped figure picks up scattered cyan light from the moving water.
    if i.paint.w<3. && i.p.x>0. && sea()>0. {
        let p=i.p;
        let t=g.eye_time.w;
        let v1=noise(7.4*p+vec3f(1.24*t,0.96*t,-1.47*t));
        let v2=fbm(8.3*p.zxy+vec3f(-t,0.51*t,0.67*t));
        let caustic=exp(-sqr((v1-0.5)*12.))*exp(-sqr((v2-0.51)*6.));
        let gleam=(0.041+0.142*caustic)*(1.-smoothstep(0.35,1.6,p.y));
        let reflected=vec3f(0.006,0.60,0.96)*gleam*saturate(0.84-n.y)*sea();
        return lit*(1.-0.13*sea()*(1.-smoothstep(0.,0.26,p.y)))+reflected;
    }
    return lit;
}
