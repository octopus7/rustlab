fn skull(p:vec3f,t:f32)->vec2f{
    let q=vec3f(abs(p.x),p.y,p.z);
    let jawDrop=0.034+0.029*cos(3.14*t);
    let face=length((q-vec3f(0,0.036,-0.019))*vec3f(0.94,0.92,0.99))-0.181;
    let bone=length((q-vec3f(0.111,-0.049,0.081))*vec3f(0.9,1.13,0.89))-0.052;
    let upper=fxBox(q-vec3f(0,-0.083,0.102),vec3f(0.061,0.028,0.036))-0.022;
    let eye=fxRotate(0.31)*(q.xy-vec2f(0.079,0.021));
    let hollow=length(vec3f(eye*vec2f(0.82,1.17),q.z-0.147))-0.067;
    let nose=0.64*(q.x+0.57*abs(q.y+0.058)+abs(q.z-0.16)-0.031);
    let front=max(min(face,min(bone,upper)),-min(hollow,nose));
    let lower=fxBox(q-vec3f(0,-0.184-jawDrop,0.061),vec3f(0.069,0.003,0.059))-0.021;
    let hinge=fxRod(q,vec3f(0.123,-0.066,-0.019),vec3f(0.072,-0.175-jawDrop,0.044))-0.028;
    var hit=vec2f(min(front,min(lower,hinge)),0);
    let tip=clamp((q.y-0.074)/0.211,0.0,1.0);
    let path=vec3f(q.x-0.081*sin(3.11*tip),q.y,q.z-0.052*sin(5.07*tip));
    let horn=fxRod(path,vec3f(0.127,0.088,0),vec3f(0.223,0.275,-0.021))-0.051*(1.0-tip)-0.004;
    let brow=fxRod(q,vec3f(0.016,0.066,0.141),vec3f(0.154,0.112,0.067))-0.022;
    let ridges=min(horn*0.53,brow);
    if ridges<hit.x {hit=vec2f(ridges,1);}
    let col=clamp(round((q.x-0.012)*41.67),0.0,3.0);
    let toothX=q.x-0.012-0.024*col;
    let fang=fxBox(vec3f(toothX,q.y+0.135,q.z-0.137+0.0018*col*col),
                   vec3f(0.006,0.009+0.004*col,0.008))-0.004;
    let teeth=fxBox(vec3f(toothX,q.y+0.166+jawDrop,q.z-0.119+0.0014*col*col),
                    vec3f(0.006,0.013,0.008))-0.004;
    if min(fang,teeth)<hit.x {hit=vec2f(min(fang,teeth),2);}
    let flame=length(vec3f(eye*vec2f(0.96,1.56),q.z-0.119))-0.027;
    let breath=length((q-vec3f(0,-0.157-jawDrop*0.46,0.041))*vec3f(0.61,1.0,1.0))-0.046;
    if min(breath,flame)<hit.x {hit=vec2f(min(breath,flame),3);}
    return hit;
}

fn trace(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let spin=fxRotate(0.67*sin(time*1.74));
    let center=fxCenter+vec3f(0,0.042+0.034*cos(2.81*time),0);
    let v=spin*ro.xz;
    let w=spin*rd.xz;
    let o=vec3f(v.x,ro.y-center.y,v.y);
    let d=vec3f(w.x,rd.y,w.y);
    let ghost=vec3f(0.117,1.0,0.424);
    let acid=vec3f(0.627,1.0,0.073);
    let hot=vec3f(1.0,0.168,0.021);
    var col=fxFloor(ro,rd,ghost*0.138,0.311);
    let range=boxRange(o,d,vec3f(-0.339,-0.325,-0.239),vec3f(0.339,0.321,0.223));
    var t=range.x;
    var depth=9.0;
    for(var i=0;i<122 && t<range.y;i++){
        let p=o+t*d;
        let g=skull(p,time);
        if g.x<0.00053 {
            depth=t;
            let e=vec2f(0.00067,-0.00067);
            let n=normalize(e.xyy*skull(p+e.xyy,time).x+e.yxy*skull(p+e.yxy,time).x
                           +e.xxx*skull(p+e.xxx,time).x+e.yyx*skull(p+e.yyx,time).x);
            let metal=vec3f(0.23,0.215,0.271);
            let grain=noise3(129.0*p);
            let texture=fbm3(p*16.0);
            let scars=fxGlow(texture-0.542,0.016)*grain;
            let dark=metal*(0.73+0.44*texture);
            col=fxBrass(n,d,dark)+hot*scars*0.79;
            if g.y>0.5 {
                let bands=abs(fract(34.0*p.y)-0.5);
                let ring=1.0-smoothstep(0.027,0.092,bands);
                col=fxBrass(n,d,vec3f(0.791,0.224,0.074))+hot*ring;
            }
            if g.y>1.5 {col=vec3f(0.712,0.68,0.489)*(0.61+0.49*n.z);}
            if g.y>2.5 {
                let slit=1.0-smoothstep(0.003,0.0056,abs(abs(p.x)-0.079));
                col=mix(ghost+vec3f(0.27),vec3f(0.034,0.059,0.071),slit);
                if p.y< -0.051 {col=ghost*(0.39+0.37*cos(p.x*136.0-time*5.1));}
            }
            let q=vec3f(abs(p.x)-0.079,p.y-0.021,p.z-0.124);
            col+=ghost*0.48*exp(-23.0*length(q));
            break;
        }
        t+=g.x*0.84;
    }
    let fire=boxRange(o,d,vec3f(-0.346,-0.292,-0.314),vec3f(0.346,0.412,0.306));
    let len=min(fire.y,depth)-fire.x;
    if len>0.0{
        let ds=len/79.0;
        var trans=1.0;
        var light=vec3f(0);
        for(var i=0;i<79;i++){
            let p=o+d*(fire.x+(f32(i)+0.5)*ds);
            let v0=vec3f(p.x,p.y-time*0.527,p.z);
            let curl=fbm3(v0*vec3f(15.4,7.3,18.1))-0.5;
            let jet=length(vec2f(abs(p.x)-0.185,p.z+0.084))-0.067+0.39*abs(p.y-0.058);
            let aura=length(vec3f(p.x,p.y*0.73,p.z+0.151))-0.17;
            let spit=abs(p.y+0.171+0.093*(p.z-0.116))+0.41*abs(p.x)-0.032;
            let mouth=max(spit,abs(p.z-0.143)-0.116)+0.15*abs(p.z-0.103);
            let jetNoise=noise3(v0*39.1)-0.5;
            let q=min(min(jet,aura)-curl*0.228,mouth-0.053*curl)-0.021*jetNoise;
            let density=(1.0-smoothstep(-0.029,0.021,q))*(1.0-smoothstep(0.25,0.394,p.y));
            let alpha=1.0-exp(-ds*density*14.0);
            light+=trans*alpha*mix(vec3f(0.031,0.329,0.296),ghost,density);
            trans*=1.0-alpha;
        }
        col=col*trans+light;
    }
    for(var side=-1;side<=1;side+=2){
        let point=vec3f(f32(side)*0.079,0.021,0.145)-o;
        if dot(point,d)<depth+0.027 {col+=acid*fxStar(point,d,0.0047);}
    }
    for(var i=0;i<68;i++){
        let f=f32(i);
        let age=fract(f*0.61803+time*0.73);
        let q=fxPolar(f*2.71+age*2.1)*(0.231+0.053*sin(f));
        let rise=vec3f(q.x,age*0.578-0.221,q.y)-o;
        if dot(rise,d)<depth {col+=acid*fxGlow(fxRay(rise,d),0.0024)*sin(age*3.14);}
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (trace(ro, normalize(rd + offset), time)
                + trace(ro, normalize(rd - offset), time));
}
