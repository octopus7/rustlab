const china=vec3f(1.14,1.08,1.01);
const gilt=vec3f(1.4,.73,.18);
const blue=vec3f(.035,.16,.57);
const tonic=vec3f(.29,1.39,.84);
const spout=vec3f(-.265,.038,0);
const cup=vec3f(-.188,.057,0);

fn tilt(t:f32)->f32{
    return .084+.481*smoothstep(-.67,.76,sin(t*1.3));
}
fn center(t:f32)->vec3f{
    return vec3f(.084,.413+.021*cos(2.6*t),0);
}
fn pour(p:vec3f,t:f32)->vec2f{
    let u=p-center(t);
    let q=vec3f(fxRotate(-tilt(t))*u.xy,u.z);
    let r=length(q.xz);
    let arc=vec2f(r,q.y);
    let bulb=length(q*vec3f(1.,1.23,1.))-.155;
    var porcelain=max(bulb,q.y-.091);
    porcelain=min(porcelain,max(r-.121,abs(q.y-.097)-.012));
    porcelain=min(porcelain,max(length(q-vec3f(0,.052,0))-.096,.095-q.y));
    var gold=min(length(arc-vec2f(.121,.098))-.009,length(arc-vec2f(.073,-.113))-.01);
    gold=min(gold,length(q-vec3f(0,.157,0))-.024);
    let key=fxRotate(1.86*t)*q.xz;
    let bow=length(vec2f(length(vec2f(abs(key.x)-.032,q.y-.213))-.027,key.y))-.006;
    gold=min(gold,min(bow,fxRod(q,vec3f(0,.162,0),vec3f(0,.212,0))-.006));
    let handle=length(vec2f(length(q.xy-vec2f(.147,0))-.081,q.z))-.014;
    gold=min(gold,handle);
    let elbow=vec3f(-.193,-.013,0);
    let neck=vec3f(-.224,.042,0);
    porcelain=min(porcelain,min(fxRod(q,vec3f(-.105,-.051,0),elbow)-.038,fxRod(q,elbow,neck)-.026));
    gold=min(gold,fxRod(q,neck,spout)-.023);
    let c=p-cup;
    let v=vec2f(length(c.xz),c.y);
    porcelain=min(porcelain,max(abs(v.x-.074-.325*v.y)-.006,abs(v.y-.021)-.043));
    porcelain=min(porcelain,max(v.x-.069,abs(c.y+.018)-.008));
    gold=min(gold,length(v-vec2f(.094,.064))-.006);
    gold=min(gold,length(vec2f(length(c.xy-vec2f(.092,.026))-.027,c.z))-.007);
    gold=min(gold,max(v.x-.128,abs(c.y+.039)-.006));
    let drink=max(v.x-.075-.32*v.y,max(-.02-v.y,v.y-.029+.023*cos(1.3*t)));
    let d=min(drink,min(gold,porcelain));
    return vec2f(d,select(select(0.,1.,gold==d),2.,drink==d));
}

fn shade(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let span=boxRange(ro,rd,vec3f(-.43,0,-.43),vec3f(.43,.74,.43));
    var c=fxFloor(ro,rd,tonic*.045,.32);
    var z=span.x;
    var hit=1e5;
    for(var i=0;i<90;i++){
        if z>span.y{break;}
        let p=ro+rd*z;
        let m=pour(p,t);
        if m.x<.00053{
            let h=vec2f(.00053,0);
            let n=normalize(vec3f(pour(p+h.xyy,t).x,pour(p+h.yxy,t).x,pour(p+h.yyx,t).x)-m.x);
            let u=p-center(t);
            let q=vec3f(fxRotate(-tilt(t))*u.xy,u.z);
            let y=select(q.y,p.y-cup.y,p.y<.153);
            let stripe=abs(y)-.047;
            let a=atan2(q.z,q.x);
            let filigree=abs(sin(10.*a)+21.*y);
            let pattern=abs(stripe)<.008 || (filigree<.21 && abs(y)<.032);
            let clay=select(china,blue,pattern);
            let base=select(clay,gilt,m.y==1.);
            c=fxBrass(n,rd,base)+select(.11*base,tonic,m.y==2.);
            let occlusion=clamp(pour(p+n*.026,t).x/.026,.28,1.);
            c*=.48+.52*occlusion;
            hit=z;
            break;
        }
        z+=.78*m.x;
    }
    let lip=center(t)+vec3f(fxRotate(tilt(t))*spout.xy,0);
    let force=smoothstep(.13,.38,tilt(t));
    let vapor=boxRange(ro-cup,rd,vec3f(-.133,.047,-.135),vec3f(.133,.295,.135));
    let dt=(min(vapor.y,hit)-vapor.x)/34.;
    if dt>0.{
        for(var k=0;k<34;k++){
            let q=ro-cup+rd*(vapor.x+dt*(f32(k)+.5));
            let air=q.xz+.028*fxPolar(22.*q.y-t*1.44);
            let plume=fbm3(q*23.-vec3f(0,t*1.3,0));
            c+=tonic*dt*4.*exp(-330.*dot(air,air))*plume*(1.-smoothstep(.078,.291,q.y));
        }
    }
    var a=lip;
    for(var k=1;k<=26;k++){
        let u=f32(k)/26.;
        let b=mix(lip,cup+vec3f(0,.043,0),u*u)+vec3f(-.081*u*(1.-u),0,.004*sin(13.*u-9.*t));
        let jet=fxTrail(ro,rd,a,b);
        if jet.z<hit{
            let pulse=.61+.39*cos(u*22.-t*15.);
            c+=tonic*.72*force*pulse*fxGlow(jet.x,.007);
        }
        a=b;
    }
    for(var i=0;i<25;i++){
        let j=f32(i);
        let age=fract(j*.618+.69*t);
        let p=cup+vec3f(.041*sin(j+t*1.2),.057+.194*age,.066*cos(j));
        let delta=p-ro;
        if dot(delta,rd)<hit{c+=mix(gilt,tonic,age)*fxStar(delta,rd,.0026)*sin(3.14*age);}
    }
    return c;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
