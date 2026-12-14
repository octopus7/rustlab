// Solid, independently moving sections orbit a compact sapphire core.
// Saddle-shaped pauldron cuts and stamped clay lines follow each piece.
fn clay(vec:vec3f,t:f32)->vec2f{
    let side=select(-1.0,1.0,vec.x>0);
    let p=vec3f(abs(vec.x),vec.y,vec.z);
    let breath=0.5+0.5*sin(2.72*t);
    let expand=0.5+0.5*cos(2.72*t);
    let heart=length(p-vec3f(0,0.385,0.086))-0.057-0.009*breath;
    var shape=vec2f(heart,1.0);

    // Stacked brick ribs with a cutout in front for the luminous core.
    let body=fxBox(p-vec3f(0,0.357,0),vec3f(0.115+(p.y-0.337)*0.38,0.103,0.077))-0.013;
    let armor=max(max(body,0.069-length(vec2f(p.x,p.y-0.385))-0.84*abs(p.z-0.104)),
        0.002-abs(fract((p.y-0.25)*19.0)-0.5)*0.052);
    if armor<shape.x {shape=vec2f(armor,2.0);}
    let socket=length(vec2f(length(vec2f(p.x,p.y-0.385))-0.070,p.z-0.089))-0.007;
    let belt=fxBox(p-vec3f(0,0.244,0),vec3f(0.084,0.015,0.063))-0.009;
    if min(socket,belt)<shape.x {shape=vec2f(min(socket,belt),3);}

    // The head floats just above a visible gap at the collar.
    let face=p-vec3f(0,0.553+0.012*expand,0.0);
    let cranium=fxBox(face,vec3f(0.067+face.y*0.15,0.081,0.052))-0.011;
    let visor=fxBox(face-vec3f(0,-0.004+0.14*face.x,0.046),vec3f(0.098,0.011,0.032));
    let cheek=max(cranium,-visor);
    if cheek<shape.x {shape=vec2f(cheek,2);}
    let eye=fxBox(face-vec3f(0.039,0.14*face.x,0.046),vec3f(0.018,0.004,0.011))-0.0035;
    if eye<shape.x {shape=vec2f(eye,1);}
    let headdress=fxBox(face-vec3f(0,0.05,0),vec3f(0.085,0.013,0.072))-0.004;
    let brow=fxBox(face-vec3f(0,0.026,0.068),vec3f(0.011,0.057,0.012))-0.003;
    let inlay=dot(abs(face-vec3f(0,0.071,0.071)),vec3f(0.71,0.66,0.91))-0.021;
    if min(headdress,brow)<shape.x {shape=vec2f(min(headdress,brow),3);}
    if inlay<shape.x {shape=vec2f(inlay,1);}

    let reach=0.5+0.5*sin(2.72*t+side*1.9);
    let shoulder=p-vec3f(0.223+0.015*expand,0.424+0.027*breath,0.005);
    let ball=length(shoulder*vec3f(0.92,1,1))-0.092;
    let shoulderCap=max(ball,-shoulder.y-0.029);
    if shoulderCap<shape.x {shape=vec2f(shoulderCap,4);}
    let band=length(vec2f(length(shoulder.xz*vec2f(0.92,1))-0.087,shoulder.y+0.024))-0.007;
    if band<shape.x {shape=vec2f(band,3);}
    let palm=p-vec3f(0.263-0.065*reach,0.237+0.041*reach,0.061+0.104*reach);
    let roll=fxRotate(-0.31-0.38*reach);
    let hand=vec3f(roll*palm.xy,palm.z);
    let base=fxBox(hand,vec3f(0.065,0.046,0.063))-0.016;
    let cuff=fxBox(hand-vec3f(0,0.061,0),vec3f(0.072,0.013,0.071))-0.006;
    let thumb=fxBox(hand-vec3f(-0.075,0.0,0.026),vec3f(0.018,0.027,0.036))-0.013;
    let finger=(fract(hand.x/0.038)-0.5)*0.038;
    let knuckle=fxBox(vec3f(finger,hand.y,hand.z-0.078),vec3f(0.0118,0.031,0.017))-0.0062;
    let fingers=max(knuckle,abs(hand.x)-0.076);
    let fist=min(base,min(thumb,fingers));
    if fist<shape.x {shape=vec2f(fist,2);}
    if cuff<shape.x {shape=vec2f(cuff,3);}
    let shard=dot(abs(p-vec3f(0,0.134+0.013*breath,0)),vec3f(0.84,0.62,0.84))-0.044;
    if shard<shape.x {shape=vec2f(shard,1);}
    return shape;
}

fn statue(o:vec3f,d:vec3f,t:f32)->vec3f{
    let angle=fxRotate(-0.24*sin(t*1.36));
    let a=angle*o.xz;
    let b=angle*d.xz;
    let ro=vec3f(a.x,o.y,a.y);
    let rd=vec3f(b.x,d.y,b.y);
    let span=boxRange(ro,rd,vec3f(-0.422,0.01,-0.18),vec3f(0.422,0.726,0.37));
    let blue=vec3f(0.094,0.59,1.0);
    let gold=vec3f(0.97,0.68,0.27);
    var color=fxFloor(ro,rd,blue*0.26,0.29);
    var l=span.x;
    var limit=5.0;
    for(var i=0;i<132 && l<span.y;i++){
        let p=ro+rd*l;
        let hit=clay(p,t);
        if hit.x<0.00031 {
            limit=l;
            let e=vec2f(0.00042,-0.00042);
            let n=normalize(e.xyy*clay(p+e.xyy,t).x+e.yyx*clay(p+e.yyx,t).x
                  + e.yxy*clay(p+e.yxy,t).x+e.xxx*clay(p+e.xxx,t).x);
            let light=dot(n,normalize(vec3f(-0.45,0.78,0.52)));
            let sun=0.26+0.67*max(0.0,light);
            let grain=fbm3(p*66.0);
            let clayColor=mix(vec3f(0.46,0.14,0.084),vec3f(0.98,0.58,0.32),grain);
            let ceramic=clayColor*(0.81+0.28*noise3(p*387.0));
            let edge=pow(1.0-abs(dot(rd,n)),3.0);
            let crack=1.0-smoothstep(0.002,0.016,abs(fbm3(p*26.0)-0.46));
            color=ceramic*sun*(1.0-0.45*crack)+0.24*edge*gold;
            if p.z< -0.088 && p.y>0.265 && p.y<0.454 && abs(p.x)<0.119 && hit.y==2.0 {
                let stair=abs(fract((p.y-0.48*abs(p.x))*20.0)-0.5);
                color+=gold*fxGlow(stair,0.057)*(1.0-smoothstep(0.058,0.092,abs(p.x)));
            }
            if hit.y==4.0 {
                let mark=abs(0.012-abs(fract((p.y-0.012*sin(146.0*p.x))*32.0)-0.5)/32.0);
                color+=0.32*gold*fxGlow(mark,0.0012);
            }
            if hit.y==1.0 {
                color=blue*(0.75+grain*0.41)+0.44*fxBrass(n,rd,blue)+0.41*edge;
                if p.y>0.30 && p.y<0.47 {
                    let face=fxRotate(-t*0.72)*(p.xy-vec2f(0,0.385));
                    let blade=fxFold(face,8.0);
                    let crest=abs(blade.y)+abs(blade.x-0.029)*0.31-0.007;
                    let signet=abs(length(face)-0.049);
                    let pulse=0.58+0.25*sin(2.72*t);
                    color*=0.36;
                    color+=blue*fxGlow(signet,0.0018)*0.71;
                    color+=gold*fxGlow(crest,0.0016)*pulse;
                    color+=blue*fxGlow(length(face),0.011);
                }
            }
            if hit.y==3.0 {color=fxBrass(n,rd,gold)*(0.89+0.11*grain);}
            break;
        }
        l+=0.69*hit.x;
    }
    let power=0.37+0.18*sin(2.72*t);
    let heart=vec3f(0,0.385,0.112)-ro;
    color+=blue*power*fxGlow(fxRay(heart,rd),0.067)*smoothstep(-0.071,0.0,limit-dot(heart,rd));
    let floorT=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    if floorT>0.0 && floorT<limit {
        let p=(ro+rd*floorT).xz;
        let symbol=fxFold(fxRotate(t*0.39)*p,16.0);
        let r=length(p);
        let mark=abs(abs(symbol.x-0.235)*0.73+abs(symbol.y)-0.019);
        let line=min(abs(r-0.196),abs(r-0.273));
        color+=blue*fxGlow(line,0.004)*0.55+gold*fxGlow(mark,0.003)*0.48;
    }
    for(var i=0;i<39;i++){
        let k=f32(i);
        let phase=fract(k*0.6183+t*0.41);
        let angle=fxTau*hash21(vec2f(k,3.711))+phase*2.7;
        let s=fxPolar(angle)*(0.356-0.076*phase+0.029*sin(k));
        let pos=vec3f(s.x,0.029+phase*(0.31+0.18*hash21(vec2f(k,2.0))),s.y);
        let rad=0.022*sin(3.14159*phase)*(0.29+0.71*hash21(vec2f(k,1.0)));
        let bb=fxBall(ro-pos,rd,rad);
        if bb.x>bb.y || bb.x>limit {continue;}
        let turn=fxRotate(2.7*t+k);
        let a=ro-pos;
        let boxSpan=boxRange(vec3f(turn*a.xy,a.z),vec3f(turn*rd.xy,rd.z),-rad*vec3f(0.63,0.89,0.59),rad*vec3f(0.63,0.89,0.59));
        if boxSpan.x>boxSpan.y || boxSpan.x>limit {continue;}
        let local=ro+boxSpan.x*rd-pos;
        let gem=vec3f(turn*local.xy,local.z);
        let facets=normalize(floor(gem*3.0/max(rad,0.0001))+0.5);
        let light=max(0.0,dot(facets,normalize(vec3f(0.52,0.6,0.57))));
        color=mix(vec3f(0.22,0.106,0.076),vec3f(0.85,0.51,0.24),light);
        color+=blue*pow(1.0-abs(dot(rd,normalize(local))),2.0)*0.79;
        limit=boxSpan.x;
    }
    for(var i=0;i<23;i++){
        let k=f32(i);
        let phase=fract(k*0.618034+0.63*t);
        let s=fxPolar(k*2.22+phase*2.3)*(0.17-0.12*phase);
        let pos=vec3f(s.x,0.02+phase*0.205,s.y)-ro;
        if dot(pos,rd)<limit {color+=blue*fxStar(pos,rd,0.0031)*sin(phase*3.14159);}
    }
    return color;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let dv=0.24*(dpdx(rd)+dpdy(rd));
    return 0.5*(statue(ro,normalize(rd+dv),time)+statue(ro,normalize(rd-dv),time));
}
