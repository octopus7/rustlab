// Inked miniature. Three different spirals cut across a submerged moon.
fn miniature(u:f32,j:f32)->vec3f{
    let hand=select(-1.,1.,j==1.);
    let root=select(vec2f(-0.06,-1.21),vec2f(0.32,-1.16),j==1.);
    let center=select(vec2f(-0.33,0.108),vec2f(0.394,-0.131),j==1.);
    let a=-1.34+u*7.93;
    let r=0.76*pow(1.-u,1.55)+0.043;
    var p=center+vec2f(hand*0.80*cos(a),sin(a))*r;
    p=mix(root,p,smoothstep(0.,0.242,u));
    if j==2. {
        let b=7.03*u-1.72;
        p=mix(vec2f(-0.62,-1.14),vec2f(0.109,-0.403)+vec2f(cos(b),sin(b))*(0.388*(1.-u)+0.037),smoothstep(0.,0.34,u));
    }
    return vec3f(p,(0.019+0.179*pow(1.-u,1.47))*select(1.,0.74,j==2.));
}
fn ink_arm(p:vec2f,j:f32,bg:vec3f)->vec3f{
    var d=8.;
    var ridge=0.;
    var shine=0.;
    var cups=0.;
    var old=miniature(0.,j);
    for(var i=1;i<=56;i++){
        let u=f32(i)/56.;
        let q=miniature(u,j);
        let axis=q.xy-old.xy;
        let k=saturate(dot(p-old.xy,axis)/max(dot(axis,axis),0.000001));
        let m=mix(old,q,k);
        let delta=p-m.xy;
        let dist=length(delta)-m.z;
        let n=normalize(vec2f(-axis.y,axis.x))*select(-1.,1.,j==1.);
        if dist<d {
            d=dist;
            ridge=dot(n,delta)/m.z;
            shine=0.55+0.35*cos(u*6.+j*1.24);
        }
        if i%2==0 && i<44 {
            let l=length(p-q.xy-n*q.z*0.49)/q.z;
            cups=max(cups,1.-smoothstep(0.058,0.16,abs(l-0.215)));
        }
        old=q;
    }
    let r=smoothstep(-0.74,0.61,ridge);
    var ink=mix(vec3f(0.026,0.045,0.143),vec3f(0.586,0.288,0.795),r*r);
    ink+=vec3f(0.144,0.78,0.98)*exp(-sqr((ridge+0.72)*9.))*shine;
    ink+=vec3f(0.28,0.92,1.)*(1.-smoothstep(0.001,0.024,abs(d)));
    ink=mix(ink,vec3f(0.79,1.,0.98),cups);
    return mix(bg*(0.31+0.69*smoothstep(0.,0.041,d)),ink,1.-smoothstep(-0.004,0.007,d));
}
fn skill_icon(uv:vec2f)->vec3f{
    let p=uv*2.-1.;
    let r=length(p);
    let a=atan2(p.y,p.x+0.00001);
    let moon=length(p-vec2f(0.13,0.227));
    let dark=vec3f(0.026,0.061,0.139);
    let sea_green=vec3f(0.018,0.72,0.76);
    let light=vec3f(0.73,1.,0.91);
    let mist=cos(a*29.+1.33*sin(8.*a)+r*4.);
    var c=mix(dark,sea_green,0.83*exp(-sqr((moon-0.39)*3.32)));
    c+=light*(0.115+0.085*mist)*exp(-sqr((moon-0.34)*3.));
    c+=light*(0.72*(1.-smoothstep(0.374,0.393,moon)));
    c+=light*0.41*ring(moon-0.443,0.013);
    let star=abs(p-vec2f(0.176,0.23));
    c=mix(c,dark,1.-smoothstep(0.067,0.083,star.x*1.5+star.y*0.42));
    c+=vec3f(1.,0.77,0.39)*exp(-sqr(length(star)*19.));
    c=ink_arm(p,0.,c);
    c=ink_arm(p,1.,c);
    c=ink_arm(p,2.,c);
    for(var i=0;i<20;i++){
        let q=radial(f32(i)*2.4).xz*(0.52+0.39*rand(f32(i)));
        let d=abs(p-q);
        c+=vec3f(0.82,0.96,1.)*exp(-sqrt(d.x*d.y+0.06*dot(d,d))*113.);
    }
    return c*(1.-0.42*smoothstep(0.73,1.,r));
}
