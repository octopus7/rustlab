fn watcher(o:vec3f,d:vec3f,center:vec3f,axis:vec3f,r:f32,k:f32,t:f32)->vec4f{
    let h=fxBall(o-center,d,r);
    if h.y<h.x{return vec4f(0);}
    let tangent=normalize(cross(vec3f(0,1,0),axis));
    let up=cross(axis,tangent);
    let p=(o-center+h.x*d)/r;
    let q=vec3f(dot(p,tangent),dot(p,up),dot(p,axis));
    let red=vec3f(1.0,0.036,0.051);
    let amber=vec3f(1.0,0.447,0.097);
    let blink=smoothstep(0.0,0.14,abs(sin(t*1.42+1.271*k)));
    let irisOffset=0.163*vec2f(sin(2.9*t+k),cos(3.14*t+0.38*k));
    let uv=q.xy-irisOffset;
    let pupil=length(uv*vec2f(3.03,0.96));
    let lid=abs(q.y)-0.58*blink*(1.0-q.x*q.x*1.28);
    let angle=atan2(uv.y,uv.x);
    let iris=length(uv);
    let rim=0.65*fxGlow(lid,0.037);
    let veins=0.41+0.41*noise2(vec2f(angle*11.2,iris*2.0+t*0.27));
    let color=mix(amber,red,smoothstep(0.104,0.492,iris));
    var eye=color*(veins+0.55*fxGlow(iris-0.378,0.036));
    eye+=red*0.36*fxGlow(lid,0.125);
    eye*=smoothstep(0.251,0.312,pupil);
    let glint=length(uv-vec2f(-0.111,0.168));
    eye+=vec3f(1,0.96,0.73)*fxGlow(glint,0.052);
    eye=mix(eye,vec3f(0.037,0.006,0.083),smoothstep(-0.02,0.019,lid));
    eye+=red*rim;
    let alpha=(1.0-smoothstep(0.04,0.38,lid))*smoothstep(0.01,0.29,q.z);
    return vec4f(eye*alpha,alpha);
}
fn paranoiaRay(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let o=ro-fxCenter;
    let plum=vec3f(0.221,0.029,0.366);
    let red=vec3f(1.0,0.026,0.063);
    var c=fxFloor(ro,rd,plum*0.74,0.341);
    let bounds=fxBall(o,rd,0.445);
    var cloud=vec3f(0);
    var tr=1.0;
    if bounds.y>bounds.x{
        let step=(bounds.y-bounds.x)/46.0;
        for(var i=0;i<46;i++){
            let p=o+rd*(bounds.x+step*(f32(i)+0.5));
            let q=vec3f(fxRotate(p.y*3.14+0.48*t)*p.xz,p.y-t*0.28);
            let mass=fbm3(q*9.0);
            let den=clamp(0.327-length(p)+0.42*(mass-0.5),0.0,0.37);
            let opacity=1.0-exp(-den*step*29.1);
            let outer=smoothstep(0.141,0.32,length(p));
            cloud+=tr*opacity*(plum*outer*mass*2.19+red*outer*pow(mass,6.7)*0.88+vec3f(0.01,0.002,0.019));
            tr*=1.0-opacity;
        }
        c=c*tr+cloud;
    }
    for(var i=0;i<22;i++){
        let k=f32(i);
        let f=k*0.618*fxTau+t*0.41;
        let y=1.64*(k/21.0-0.5);
        let axis=normalize(vec3f(fxPolar(f)*sqrt(1.0-y*y),y).xzy);
        let center=axis*(0.274+0.034*sin(2.0*t+k));
        let visibility=smoothstep(-0.19,0.51,dot(axis,-rd));
        if visibility<0.01{continue;}
        let eye=watcher(o,rd,center,normalize(axis+0.15*vec3f(sin(f+t),0,cos(f+t))),0.077+0.022*sin(k*2.711),k,t);
        c=c*(1.0-eye.a*visibility)+eye.rgb*visibility;
        c+=red*0.086*visibility*fxGlow(fxRay(center-o,rd),0.061);
    }
    for(var i=0;i<61;i++){
        let k=f32(i);
        let f=fract(t*0.27+k*0.613);
        let pos=vec3f(fxPolar(11.7*k+1.29*t)*0.347,0.71*(f-0.49)).xzy;
        let d=fxTrail(o,rd,pos,pos+vec3f(-0.009*sin(k+t),0.016,0));
        c+=red*fxGlow(d.x,0.00166)*sin(3.14159*f)*0.67;
    }
    return c;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(paranoiaRay(ro, normalize(rd+offset), time) + paranoiaRay(ro, normalize(rd-offset), time));
}
