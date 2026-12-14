fn axisBar(p:vec3f,a:vec3f,b:vec3f,ra:f32,rb:f32)->f32 {
    let v=b-a;
    let u=clamp(dot(v,p-a)/dot(v,v),0.0,1.0);
    return length(p-a-v*u)-mix(ra,rb,u);
}

fn choosePart(best:vec2f,d:f32,material:f32)->vec2f{
    return select(best,vec2f(d,material),d<best.x);
}

// Ceremonial bust of a two-horned sentinel. Build the mirrored halves
// in local coordinates; each closest piece keeps its original material.
fn guardian(v:vec3f)->vec2f {
    let p=vec3f(abs(v.x),v.y,v.z);
    let radius=length(p.xz);
    let footing=max(radius-0.214,abs(p.y-0.037)-0.029)-0.008;
    let plinth=max(radius-0.174,abs(p.y-0.091)-0.042)-0.009;
    let bead=length(vec2f(radius-0.19,p.y-0.073))-0.012;
    var m=vec2f(min(min(footing,plinth),bead),3);
    let neck=vec2f(radius,p.y-0.346);
    let mail=max(0.76*(radius+0.42*(p.y-0.32)-0.138),abs(neck.y)-0.105);
    m=choosePart(m,mail,1.0);
    let torso=length((p-vec3f(0,0.244,-0.017))*vec3f(0.77,1.0,1.13))-0.184;
    let armor=max(torso,max(0.124-p.y,p.y-0.381));
    m=choosePart(m,armor*0.865,0.0);
    let collar=length(vec2f(radius-0.145,p.y-0.346-0.32*p.x))-0.016;
    m=choosePart(m,collar,2.0);
    let shoulder=p-vec3f(0.21,0.272,-0.01);
    let shell=length(shoulder*vec3f(0.85,1.0,1.02))-0.128;
    let gap=p.y+0.29*p.x-0.311;
    let edge=max(shell-0.008,abs(gap)-0.013);
    m=choosePart(m,max(shell,-gap)*0.9,0.0);
    m=choosePart(m,edge*0.9,2.0);
    let trim=axisBar(p,vec3f(0,0.189,0.157),vec3f(0.178,0.332,0.091),0.017,0.012);
    m=choosePart(m,trim,2.0);
    let stud=length(shoulder-vec3f(0.058,0.038,0.111))-0.017;
    m=choosePart(m,stud,2.0);
    let badge=p-vec3f(0,0.262,0.156);
    let gem=max(0.71*(abs(badge.x)+0.72*abs(badge.y)-0.041),abs(badge.z)-0.017);
    m=choosePart(m,gem,4.0);
    m=choosePart(m,max(0.71*(abs(badge.x)+0.72*abs(badge.y)-0.053),abs(badge.z+0.004)-0.016),2.0);
    if(p.y<0.237){return vec2f(min(m.x,0.31-p.y),m.y);}
    let q=p-vec3f(0,0.489,0);
    let hood=length(q*vec3f(1,0.89,0.96))-0.145;
    let jaw=max(length(q.xz*vec2f(1.0,0.805))-0.131,abs(q.y+0.048)-0.061+0.25*q.x);
    let face=min(hood,jaw);
    let eyes=max(abs(q.y-0.37*q.x+0.031)-0.011,max(0.022-q.x,max(q.x-0.117,0.044-q.z)));
    m=choosePart(m,max(face,-eyes)*0.89,0.0);
    m=choosePart(m,face+0.014,4.0);
    let crest=axisBar(q,vec3f(0,0.167,-0.018),vec3f(0,0.06,0.15),0.021,0.022);
    let nose=axisBar(q,vec3f(0,0.061,0.149),vec3f(0,-0.102,0.161),0.022,0.012);
    let brow=max(max(abs(face)-0.006,abs(q.y-0.37*q.x)-0.009),0.058-q.z)*0.8;
    m=choosePart(m,min(crest,min(nose,brow)),2.0);
    let boss=length((q-vec3f(0.137,0.018,0))*vec3f(1.32,1,1))-0.059;
    m=choosePart(m,boss*0.75,2.0);
    let p1=vec3f(0.154,0.027,0);
    let p2=vec3f(0.235,0.062,-0.029);
    let p3=vec3f(0.285,0.143,0);
    let p4=vec3f(0.279,0.238,0.057);
    let horn=min(axisBar(q,p1,p2,0.046,0.041),min(axisBar(q,p2,p3,0.041,0.027),axisBar(q,p3,p4,0.027,0.002)));
    return choosePart(m,horn*0.77,5.0);
}

fn effect(origin:vec3f,rd:vec3f,time:f32)->vec3f{
    let ro=origin+vec3f(0,0.043,0);
    let level=0.392+0.391*sin(1.08*time-2.32);
    let span=boxRange(ro,rd,vec3f(-0.38,-0.005,-0.28),vec3f(0.38,0.75,0.28));
    var t=span.x;
    let sun=vec3f(1.66,0.85,0.22);
    let ground=ro-rd*ro.y/min(rd.y,-0.0001);
    var col=studio(rd)+vec3f(0.22,0.161,0.091)*exp(-17.0*dot(ground,ground));
    var depth=8.0;
    for(var i=0;i<93&&t<span.y;i++){
        let p=ro+t*rd;
        let h=guardian(p);
        if(h.x>0.00032){t+=h.x*0.94;continue;}
        depth=t;
        let e=vec2f(0.00086,-0.00086);
        let n=normalize(e.xyy*guardian(p+e.xyy).x+e.yyx*guardian(p+e.yyx).x
            +e.yxy*guardian(p+e.yxy).x+e.xxx*guardian(p+e.xxx).x);
        let wear=fbm3(p*47.0);
        let grit=noise3(p*191.0);
        let y=p.y-level+0.019*(wear-0.5)+0.033*sin(13.7*p.x+2.6*p.z);
        let stone=smoothstep(-0.008,0.007,-y);
        let key=max(0.0,dot(n,normalize(vec3f(-0.44,0.89,0.49))));
        let rim=max(0.0,dot(n,normalize(vec3f(0.625,0.44,-0.76))));
        let shine=pow(max(0.0,dot(reflect(rd,n),normalize(vec3f(-0.85,0.49,0.37)))),11.0);
        let fres=pow(clamp(1.0+dot(n,rd),0,1),3.0);
        let ore=vec3f(0.893,0.53,0.17);
        var base=vec3f(0.13,0.324,0.323);
        if(h.y==1.0){base*=0.34;}
        if(h.y==2.0){base=ore;}
        if(h.y==3.0){base=vec3f(0.25,0.188,0.173);}
        if(h.y==5.0){base=vec3f(0.87,0.75,0.55)*(0.76+0.23*noise3(p*vec3f(12,169,10)));}
        let metal=base*(0.13+0.77*key+0.23*wear+0.88*shine)
            +vec3f(0.27,0.41,0.55)*(rim+0.55*fres+0.72*shine);
        let cracks=abs(noise3(p*15.4)+0.12*wear-0.53);
        let rock=vec3f(0.529,0.48,0.425)*(0.42+0.65*wear+0.32*grit)*(0.26+0.83*key+0.4*rim);
        let hot=exp(-109.0*abs(y))+0.14*exp(-19.0*abs(y));
        let veins=0.72*exp(-81.0*cracks-13.0*abs(y));
        let emissive=select(metal,vec3f(0.127,1.23,0.93),h.y==4.0);
        col=mix(emissive,rock*(0.53+0.47*smoothstep(0.0,0.026,cracks)),stone)+sun*(hot+veins);
        break;
    }
    for(var i=0;i<60;i++){
        let id=f32(i);
        let u=fract(time*0.67+hash21(vec2f(id,0)));
        let a=id*2.39996+0.74*time;
        let pos=vec3f(cos(a)*(0.23+0.136*u),level+0.13*(u-0.5),sin(a)*(0.22+0.113*u));
        let v=pos-ro;
        let z=dot(v,rd);
        if(z<depth){
            let d=v-z*rd;
            col+=sun*exp(-dot(d,d)*135000.0)*sin(u*3.1416);
        }
    }
    return col;
}
