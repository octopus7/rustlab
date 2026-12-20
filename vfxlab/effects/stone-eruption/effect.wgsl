// Slanted columns are convex cuts. Intersect the supporting planes
// directly, retaining the face normal so every chipped cap catches light.
struct Column {
    t:f32,
    n:vec3f,
    local:vec3f,
    seed:f32
}

fn pillar(ro:vec3f,rd:vec3f,base:vec3f,lean:vec2f,height:f32,width:f32,seed:f32,h:Column)->Column {
    let up=normalize(vec3f(lean.x,1,lean.y));
    let a=seed*6.177;
    let side=normalize(cross(up,vec3f(cos(a),0,sin(a))));
    let transform=mat3x3f(side,up,cross(side,up));
    let p=(ro-base)*transform;
    let d=rd*transform;
    var begin=0.0;
    var end=h.t;
    var norm=vec3f(0);
    for(var j=0;j<10;j++) {
        let angle=f32(j)*1.04719755;
        var n=vec3f(sin(angle),0.036,cos(angle));
        var b=width;
        if(j==6){ n=vec3f(0,-1,0); b=0.0; }
        if(j==7){ n=vec3f(-0.33,1,0.12); b=height; }
        if(j==8){ n=vec3f(-1.0,0.70,-0.22); b=height*0.70+0.13*width; }
        if(j==9){ n=vec3f(0.61,0.71,0.68); b=height*0.71+0.56*width; }
        let nd=dot(n,d);
        let u=(b-dot(n,p))/select(nd,0.00001,abs(nd)<0.00001);
        if(nd<0.0 && u>begin) {begin=u;norm=n;}
        if(nd>=0.0) {end=min(end,u);}
        if(end<=begin){return h;}
    }
    return Column(begin,transform*normalize(norm),p+begin*d,seed);
}
fn effect(ro:vec3f,rd:vec3f,time:f32) -> vec3f {
    let life=fract((time+0.61)/3.96);
    let kick=smoothstep(0.04,0.27,life)*(1.0-smoothstep(0.76,1.0,life));
    let t=select(50.0, -ro.y/min(-0.0001,rd.y),rd.y<0.0);
    var hit=Column(t,vec3f(0,1,0),vec3f(0),-1.0);
    for(var j=0;j<13;j++){
        let i=f32(j);
        let theta=2.399963*i;
        let radial=vec2f(cos(theta),sin(theta));
        let size=1.0-i*0.061;
        let root=radial*0.059*sqrt(i);
        let rise=smoothstep(0.04+0.009*i,0.31+0.009*i,life)*(1.0-smoothstep(0.77,1.0,life));
        let high=0.043+size*(0.155+rise*(0.47+0.059*sin(i*2.4)));
        let lean=radial*(sqrt(i)*0.142)+vec2f(-0.104,0.04);
        hit=pillar(ro,rd,vec3f(root.x,-0.038,root.y),lean,high,0.052+0.032*size,i,hit);
    }
    // Launched pieces coast on ballistic paths. Each shrinks at landing.
    for(var j=0;j<47;j++){
        let i=f32(j);
        let v=hash21(vec2f(4,i));
        let phase=fract(life-0.119*v+0.99);
        let age=phase*1.48;
        let dir=vec2f(cos(i*2.45),sin(i*2.45));
        let r=dir*(0.08+age*(0.19+0.145*v));
        let y=(0.31+v*0.42)*4.0*age*(1.0-age);
        let size=(0.003+0.018*v)*smoothstep(0.0,0.14,age)*(1.0-smoothstep(0.81,1.0,age));
        let p=vec3f(r.x,y,r.y);
        let offset=p-ro;
        if(age>=1.0 || length(offset-rd*dot(offset,rd))>4.0*size){continue;}
        hit=pillar(ro,rd,p,1.87*vec2f(sin(age*13.7+i),cos(i*4.1)),2.1*size,size,i+16.0,hit);
    }
    let p=ro+hit.t*rd;
    let r=length(p.xz);
    let pulse=0.86+0.16*sin(time*7.7);
    let glow=vec3f(1.42,0.45,0.062)*pulse;
    let grain=fbm3(p*35.0);
    var color=studio(rd);
    if(hit.seed<0.0 && t<8.0){
        let dirt=fbm3(p*12.0);
        let wave=abs(r-0.245-0.063*kick+(dirt-0.5)*0.08);
        let fissure=abs(noise3(p*15.0)-0.54);
        let flare=(exp(-wave*43.0)+1.4*exp(-fissure*29.0))*exp(-16.0*r*r);
        color+=glow*(flare+0.41*grain*exp(-11.0*r*r))*(0.58+kick);
        color+=vec3f(0.27,0.16,0.093)*grain*exp(-1100.0*wave*wave);
    }
    if(hit.seed>=0.0){
        let side=dot(hit.n,normalize(vec3f(-0.45,0.72,0.59)));
        let rim=max(dot(hit.n,normalize(vec3f(0.67,0.35,-0.75))),0.0);
        let stone=fbm3(hit.local*vec3f(32,10,32));
        let shade=0.18+0.66*stone+0.33*grain;
        let veins=abs(noise3(hit.local*vec3f(27.0,6.0,27.0)+vec3f(0,hit.seed,0))-0.53);
        let layers=sin(65.0*hit.local.y+grain*3.4)*0.03;
        color=(vec3f(0.045,0.066,0.123)+max(0.0,side)*vec3f(0.50,0.54,0.58)
            +rim*vec3f(0.28,0.46,0.66)+layers)*shade;
        let low=exp(-5.5*max(0.0,p.y));
        let light=low*(0.13+max(0.0,-hit.n.y)+1.22*exp(-veins*33.0));
        color+=glow*light*(0.42+0.83*kick);
        if(hit.seed>=16.0){color+=glow*(0.053+0.65*max(0.0,-hit.n.y));}
    }
    let fog=boxRange(ro,rd,vec3f(-0.5,0.0,-0.5),vec3f(0.5,0.3,0.5));
    let ds=(min(fog.y,hit.t)-fog.x)/23.0;
    if(ds>0.0){
        for(var j=0;j<23;j++){
            let q=ro+(fog.x+(22.5-f32(j))*ds)*rd;
            let f=fbm3(q*17.0-vec3f(0,time*1.6,0));
            let layer=length(vec2f(length(q.xz)-0.26-0.074*life,1.38*q.y));
            let density=smoothstep(0.32,0.76,f)*exp(-106.0*layer*layer)*(0.25+kick);
            color=mix(color,vec3f(0.79,0.393,0.17)*f,density*ds*20.0);
        }
    }
    // Tiny incandescent fragments erupt on shorter arcs between the slabs.
    for(var i=0;i<59;i++) {
        let a=f32(i)*2.39996;
        let b=hash21(vec2f(5.4,f32(i)));
        let u=fract(time*0.6+b);
        let radial=vec2f(cos(a),sin(a));
        let v=radial*(0.156+0.25*u+0.049*b);
        let y=u*(1.0-u)*(1.11+0.72*b);
        let delta=vec3f(v.x,y,v.y)-ro;
        let z=dot(delta,rd);
        let d=delta-rd*z;
        if(z<hit.t && dot(d,d)<0.0005) {
            let radius2=dot(d,d);
            color+=glow*kick*(0.12*exp(-radius2*13000.0)+1.94*exp(-radius2*170000.0))*sin(3.14159*u);
        }
    }
    return color;
}
