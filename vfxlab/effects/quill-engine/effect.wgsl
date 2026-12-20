const violet = vec3f(.41,.065,1.25);
const vermeil = vec3f(1.38,.58,.18);

fn rose(a:f32)->vec2f {
    return (.211+.084*cos(6.*a))*fxPolar(a);
}

fn quill(p:vec3f, a:f32)->vec2f {
    let ink = rose(a);
    let u = fxRotate(-a)*p.xz;
    let hand = vec3f(u.x,p.y,u.y);
    let arm = .5*length(ink);
    let h = sqrt(.246*.246-arm*arm);
    let shaft = length(p.xz);
    let top = vec3f(0,.052+2.*h,0);
    let elbow = vec3f(arm*1.8,.052+h*1.19,0);
    let pen = vec3f(2.*arm,.052,0);
    let cap = vec3f(0,.195,0);
    var gold = min(fxRod(p,vec3f(0,.04,0),top+vec3f(0,.077,0))-.008,
        fxRod(p,cap,top)-.018);
    let radial = vec2f(shaft,p.y-top.y);
    gold = min(gold,length(radial-vec2f(.045,.084))-.005);
    gold = min(gold,length(radial-vec2f(.041,.024))-.007);
    gold = min(gold,length(radial-vec2f(.035,-.024))-.006);
    gold = min(gold,length(radial-vec2f(.042,-.079))-.005);
    let outer = vec3f(hand.xy,abs(hand.z)-.017);
    gold=min(gold,fxRod(outer,top,elbow)-.009);
    gold=min(gold,fxRod(outer,elbow,pen+vec3f(0,.05,0))-.006);
    let pin = min(length(hand.xy-top.xy)-.044,length(hand.xy-elbow.xy)-.033);
    gold=min(gold,max(pin,abs(hand.z)-.031)-.003);
    let tip = hand-pen;
    gold=min(gold,max(abs(tip.y-.034)-.048, length(tip.xz)-clamp(.012+.34*tip.y,.002,.022)));
    gold=min(gold,length(vec2f(shaft-.022,p.y-.197))-.005);
    gold=min(gold,length(vec2f(shaft-.019,p.y-.104))-.004);
    gold=min(gold,length(vec2f(shaft-.023,p.y-.062))-.005);
    let pivot = min(length(hand.xy-top.xy)-.025,length(hand.xy-elbow.xy)-.017);
    let gem = min(max(pivot,abs(hand.z)-.036),min(length(p-top-vec3f(0,.09,0))-.028,
        min(fxRod(hand,elbow,pen+vec3f(0,.064,0))-.006,fxRod(hand,top,elbow)-.009)));
    let jewel = min(gem,min(length(p-vec3f(0,.064,0))-.020,
        min(length(radial-vec2f(.019,-.13))-.004,length(radial-vec2f(.019,-.143))-.004)));
    return vec2f(min(gold,jewel),select(0.,1.,jewel<gold));
}

fn shade(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let a=t*1.18;
    let pen=rose(a);
    let tip=vec3f(pen.x,.038,pen.y);
    let bounds=boxRange(ro,rd,vec3f(-.35,0,-.35),vec3f(.35,.7,.35));
    var z=bounds.x;
    var c=fxFloor(ro,rd,violet*.077,.34);
    var hit=1e4;
    for(var i=0;i<90;i++){
        if z>bounds.y{break;}
        let p=ro+rd*z;
        let m=quill(p,a);
        if m.x<.00052{
            let e=vec2f(.00064,0);
            let n=normalize(vec3f(quill(p+e.xyy,a).x,quill(p+e.yxy,a).x,quill(p+e.yyx,a).x)-m.x);
            c=fxBrass(n,rd,mix(vermeil,violet,m.y))+violet*(m.y*.93+.56*exp(-32.*distance(p,tip)));
            hit=z;
            break;
        }
        z+=m.x*.86;
    }
    let d=fxPlane(ro,rd,vec3f(0,1,0),.035);
    if d>0. && d<hit{
        let x = ro.xz+rd.xz*d;
        let r=length(x);
        let theta=atan2(x.y,x.x);
        let elapsed=fract((a-theta)/fxTau);
        let s=.47+.53*pow(1.-elapsed,4.);
        let roseDist=abs(r-(.211+.084*cos(6.*theta)))/length(vec2f(1.,.49*sin(6.*theta)/max(.14,r)));
        let gold=vec3f(.94,.36,.063);
        let rings=min(abs(r-.319),abs(r-.111));
        let fold=fxFold(x,72.);
        c+=violet*(.76*fxGlow(rings,.0018)+2.5*fxGlow(roseDist,.0025)*s);
        c+=gold*(fxGlow(abs(r-.338),.0015)+1.2*fxGlow(length(vec2f(fold.y,max(abs(fold.x-.325)-.006,0))),.0018));
        c+=vec3f(.48,.35,.75)*fxGlow(roseDist,.001)*s;
    }
    let cap=vec3f(0,.142+2.*sqrt(.246*.246-.25*dot(pen,pen)),0)-ro;
    c+=violet*.35*fxGlow(fxRay(cap,rd),.032);
    if dot(tip-ro,rd)<hit+.025{c+=vec3f(1.,.65,1.7)*fxStar(tip-ro,rd,.008);}
    for(var k=0;k<15;k++){
        let i=f32(k);
        let life=fract(i*.618+t*1.7);
        let u=rose(a-.69*life)+life*.036*fxPolar(i*2.8);
        let particle=vec3f(u.x,.037+.12*life,u.y)-ro;
        if dot(particle,rd)<hit{c+=mix(vermeil,violet,fract(i*.38))*fxStar(particle,rd,.0019)*(1.-life);}
    }
    return c;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
