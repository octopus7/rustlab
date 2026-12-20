const patina=vec3f(.055,.45,.38);
const copper=vec3f(1.4,.37,.095);
const foam=vec3f(.079,1.25,1.38);

fn drift(t:f32)->vec3f{
    return vec3f(.067*sin(1.42*t),.215+.011*sin(8.*t),.024*cos(2.84*t));
}

fn crab(p:vec3f,t:f32)->vec2f{
    let side=sign(p.x);
    let q=vec3f(abs(p.x),p.yz);
    let shell=length(q*vec3f(.80,1.23,1.))- .119;
    let belly=max(shell,-.028-p.y);
    let rim=length(vec2f(length(q.xz*vec2f(.80,1.))-.116,q.y+.027))-.009;
    var red=min(belly,rim);
    var bronze=max(length(q.xz*vec2f(.80,1.))-.1,abs(q.y+.047)-.017);
    let eye=vec3f(.052,.118,.12);
    bronze=min(bronze,fxRod(q,vec3f(.04,.034,.061),eye)-.012);
    bronze=min(bronze,length(q-eye)-.032);
    var lit=length(q-eye-vec3f(0,.004,.02))-.022;
    let gaze=eye+vec3f(-.003+side*.005*cos(t*2.),.006,.04);
    bronze=min(bronze,length(q-gaze)-.012);
    lit=min(lit,length(q-gaze-vec3f(-.005,.005,.009))-.0038);
    let arc=fxFold(q.xz*vec2f(.80,1.),14.);
    bronze=min(bronze,length(vec3f(arc.xy-vec2f(.111,0),q.y-.035))-.0075);
    let pipe=vec2f(length(q.xz-vec2f(.058,-.066)),q.y);
    bronze=min(bronze,max(abs(pipe.x-.023)-.005,abs(pipe.y-.1)-.064));
    red=min(red,length(pipe-vec2f(.022,.159))-.007);
    lit=min(lit,length(pipe-vec2f(.023,.12))-.006);
    for(var i=0;i<3;i++){
        let j=f32(i);
        let beat=t*8.+side*1.58+j*3.14;
        let z=(j-1.4)*.086;
        let root=vec3f(.073,-.018,z);
        let ankle=vec3f(.241+side*.027*cos(beat),.019-drift(t).y+.041*max(0.,sin(beat)),z*1.73);
        let knee=vec3f(.195+.01*cos(beat),.011+.018*sin(beat),z*1.4);
        bronze=min(bronze,min(fxRod(q,root,knee)-.014,length(q-knee)-.024));
        red=min(red,fxRod(q,knee,ankle)-.008-.046*max(.0,q.y-ankle.y));
        lit=min(lit,length(q-knee-vec3f(.019,.006,0))-.008);
    }
    let swivel=vec3f(.184,.009,.128);
    let hand=vec3f(.237,.101+.048*sin(4.1*t+side*.94),.206);
    bronze=min(bronze,min(fxRod(q,vec3f(.086,0,.043),swivel)-.024, fxRod(q,swivel,hand)-.016));
    red=min(red,length(q-swivel)-.034);
    red=min(red,length(q-hand)-.053);
    let delta=q-hand;
    let opening=.064+.314*sin(6.*t+side);
    let finger=vec3f(fxRotate(opening)*vec2f(abs(delta.x),delta.y),delta.z);
    red=min(red,fxRod(finger,vec3f(.025,.0,0),vec3f(.062,.078,0))-.016);
    red=min(red,fxRod(finger,vec3f(.062,.078,0),vec3f(.027,.122,.019))-.009);
    lit=min(lit,length(delta-vec3f(0,.0,.045))-.019);
    let d=min(red,min(lit,bronze));
    return vec2f(d,select(select(0.,1.,bronze==d),2.,lit==d));
}
fn shade(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let center=drift(t);
    let span=boxRange(ro-center,rd,vec3f(-.36,-.263,-.256),vec3f(.36,.305,.30));
    var c=fxFloor(ro,rd,patina*.2,.36);
    var z=span.x;
    var hit=1e5;
    for(var i=0;i<89;i++){
        if z>span.y{break;}
        let p=ro+rd*z-center;
        let m=crab(p,t);
        if m.x<.00058{
            let e=vec2f(.00062,0);
            let n=normalize(vec3f(crab(p+e.xyy,t).x,crab(p+e.yxy,t).x,crab(p+e.yyx,t).x)-m.x);
            let base=select(select(copper,patina,m.y>0.),foam,m.y>1.);
            c=fxBrass(n,rd,base)+select(vec3f(0),foam*1.24,m.y>1.);
            hit=z;break;
        }
        z+=.75*m.x;
    }
    let s=fxPlane(ro,rd,vec3f(0,1,0),.022);
    if s>0. && s<hit{
        let q=ro.xz+rd.xz*s;
        let d=length(q-center.xz*.6);
        let turbulence=noise3(vec3f(q*31.,t*.93));
        let waves=pow(.5+.5*sin(d*108.-7.*t+4.7*turbulence),5.);
        c+=foam*(.043+.37*waves)*exp(-79.*(d-.253)*(d-.253))*(1.-smoothstep(.3,.423,d));
    }
    for(var i=0;i<16;i++){
        let j=f32(i);
        let age=fract(j*.4083+t*.774);
        let side=select(-1.,1.,(i%2)==0);
        let bubble=drift(t-age*1.29)+vec3f(side*(.058+.041*age*sin(j+t)),.159+.293*age,-.066+.048*age*cos(j-t));
        let b=bubble-ro;
        if dot(b,rd)<hit{
            let r=.011+.014*hash21(vec2f(2.,j));
            c+=(foam*.66*fxGlow(fxRay(b,rd)-r,.0013)+foam*.73*fxStar(b+vec3f(-.5,.7,.4)*r,rd,.002))*(1.-age*age);
        }
    }
    return c;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
