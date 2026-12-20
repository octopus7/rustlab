fn sq(x: f32) -> f32 {
    return x*x;
}

fn radial(a: f32, radius: f32, y: f32) -> vec3f {
    let v = fxPolar(a)*radius;
    return vec3f(v.x,y,v.y);
}


const blood = vec3f(0.95,0.029,0.113);
const scarlet = vec3f(1.0,0.19,0.084);
const amber = vec3f(1.0,0.68,0.17);
const pearl = vec3f(1.0,0.59,0.61);

fn pulse(u: f32,t: f32) -> f32 {
    let phase=fract(t*0.63-u*0.81);
    return exp(-sq((phase-0.18)/0.067))+0.49*exp(-sq((phase-0.37)/0.14));
}

fn vessel(o: vec3f,d: vec3f,a: vec3f,b: vec3f,u: f32,v: f32,t: f32) -> vec3f {
    let axis=b-a;
    let bend=normalize(cross(axis,vec3f(0.18,1,0.32)))*length(axis)*(0.12+0.06*cos(3.1*t+5.72*v));
    var line=vec3f(1e3,0,0);
    var prev=a;
    for (var k=1;k<=5;k++) {
        let age=f32(k)/5.0;
        let p=mix(a,b,age)+bend*(4.0*age*(1.0-age));
        let piece=fxTrail(o,d,prev,p);
        if (piece.x<line.x) {line=vec3f(piece.x,age+(piece.y-1.0)/5.0,piece.z);}
        prev=p;
    }
    let h=mix(u,v,line.y);
    let wave=pulse(h,t);
    let width=0.022+0.103*sq(1.0-h)+0.016*wave;
    let wall=fxGlow(line.x,width);
    let inner=fxGlow(line.x,width*0.35);
    let hue=mix(vec3f(0.84,0.014,0.204),scarlet,h);
    return (hue*wall*(0.51+0.33*wave)+mix(blood,amber,wave)*inner*0.92)*(1.19-0.14*(line.z-length(o)));
}

fn drop(o: vec3f,d: vec3f,p: vec3f,size: f32,phase: f32) -> vec3f {
    let r=fxRay(p-o,d)/max(0.002,size);
    let core=1.0-smoothstep(0.81,1.08,r);
    let edge=exp(-sq((r-0.81)/0.24));
    let hue=mix(blood,amber,phase);
    let aura=hue*fxGlow(r,1.46)*(0.23+0.21*phase);
    let hit=fxBall(o-p,d,size);
    var shine=0.0;
    if (hit.x<hit.y) {
        let n=normalize(o+d*hit.x-p);
        let key=normalize(vec3f(-0.41,0.75,0.53)-0.6*d);
        shine=pow(max(0.0,dot(n,key)),12.0);
    }
    return hue*(0.71*core+0.57*edge)+pearl*shine+aura;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let eye=(ro-fxCenter)*11.69;
    let angle=fxRotate(0.39*sin(time*1.18));
    let o=vec3f(angle*eye.xy,eye.z);
    let d=vec3f(angle*rd.xy,rd.z);
    let beat=pulse(0.0,time);
    let radius=0.63+0.17*beat;
    var rgb=fxFloor(ro,rd,blood*0.16,0.28);
    var arteries=vec3f(0);
    var glints=vec3f(0);
    var capillaries=vec3f(0);
    for (var side=-1;side<=1;side+=2) {
        let s=f32(side);
        for (var j=0;j<5;j++) {
            let f=f32(j);
            let a=f*fxTau/5.0+0.29*time+0.42*s;
            let bend=0.16*sin(1.47*time+2.17*f);
            let start=radial(a,0.13,0.44*s);
            let base=radial(a+0.22,0.41+0.12*beat,0.93*s);
            let fork=radial(a+bend,1.18+0.16*cos(f+time),1.31*s);
            arteries=max(arteries,vessel(o,d,start,base,0.0,0.13,time));
            arteries=max(arteries,vessel(o,d,base,fork,0.13,0.34,time));
            for (var k=-1;k<=1;k+=2) {
                let dir=f32(k);
                let h=1.97+0.21*dir+0.29*cos(6.41*f+dir);
                let theta=a+dir*0.29+bend;
                let joint=radial(theta,1.63+0.24*dir,h*s);
                let second=radial(theta-0.09*dir,2.12+0.27*dir,s*(h+0.19));
                arteries=max(arteries,vessel(o,d,fork,joint,0.34,0.54,time));
                arteries=max(arteries,vessel(o,d,joint,second,0.54,0.66,time));
                for (var i=-1;i<=1;i+=2) {
                    let tail=f32(i);
                    let phase=1.72*f+2.11*dir+tail;
                    let wave=sin(2.41*time+phase);
                    let tip=radial(theta+tail*0.16,2.51+0.34*dir+0.16*wave,s*(h+0.67+0.41*tail));
                    let end=tip+radial(theta+tail*1.61,0.21+0.11*wave,s*(0.31+0.17*tail));
                    capillaries=max(capillaries,vessel(o,d,second,tip,0.66,0.85,time));
                    capillaries=max(capillaries,vessel(o,d,tip,end,0.85,0.98,time));
                    let bloom=pulse(0.97,time);
                    glints+=drop(o,d,end,0.071+0.051*bloom,bloom);
                    let age=fract(0.43*time+phase*0.37+s*0.19);
                    let fall=1.0-sq(1.0-age);
                    let spiral=radial(theta+age*2.61,(0.74+0.21*wave)*sin(3.14159*age),0.0);
                    let bead=mix(end,vec3f(0),fall)+spiral;
                    let w=0.023+0.056*sq(sin(phase));
                    glints+=mix(amber,blood,age)*fxGlow(fxRay(bead-o,d),w)*sin(3.14159*age);
                }
            }
        }
    }
    rgb+=max(arteries,capillaries)+glints;
    let body=fxBall(o,d,radius);
    if (body.x<body.y) {
        let n=normalize(o+d*body.x);
        let texture=fbm3(n*3.14+vec3f(0,time,0));
        let rim=sq(1.0-abs(dot(n,d)));
        rgb=blood*(0.57+0.52*texture+0.33*beat)+amber*rim;
        rgb+=pearl*pow(max(0.0,dot(reflect(d,n),normalize(vec3f(-0.61,0.77,0.34)))),21.0);
    }
    rgb+=blood*0.17*exp(-sq(fxRay(o,d)/2.13));
    rgb+=amber*beat*fxStar(-o,d,0.174);
    return rgb;
}
