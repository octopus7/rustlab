// A struck bell inside a lacquer binding. Its shear angle is damped as
// the crimson band tightens; expanding sound ripples stop at the band.
fn chimeDistance(p: vec3f, swing: f32) -> vec2f {
    let q=vec3f(fxRotate(-swing)*(p.xy-vec2f(0,0.197)),p.z);
    let r=length(q.xz);
    let t=clamp((-q.y-0.073)/0.253,0.0,1.0);
    let radius=0.125+0.089*pow(t,3.4);
    let rim=length(vec2f(r-0.215,q.y+0.325))-0.014;
    let lip=length(vec2f(r-0.182,q.y+0.289))-0.008;
    let collar=length(vec2f(r-0.129,q.y+0.084))-0.009;
    let dome=length(vec2f(r,max(0.0,(q.y+0.103)*1.51)));
    let shell=max(abs(dome-radius)-0.008,-q.y-0.326)*0.59;
    let hoop=length(vec2f(length(q.xy)-0.040,q.z))-0.009;
    let head=min(hoop,max(r-0.036,abs(q.y+0.042)-0.019));
    var h=vec2f(shell,1);
    let gold=min(min(rim,lip),min(head,collar));
    if gold<h.x {h=vec2f(gold,2);}
    let striker=vec3f(fxRotate(swing*0.91)*q.xy,q.z);
    let rod=max(abs(striker.y+0.182)-0.165,length(striker.xz)-0.008);
    let ball=length(striker+vec3f(0,0.356,0))-0.037;
    if min(rod,ball)<h.x {h=vec2f(min(rod,ball),2);}
    return h;
}

fn hush(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let age=fract(time*0.49);
    let damp=0.5-0.5*cos(age*fxTau);
    let swing=0.46*(1.0-damp)*cos(3.0*fxTau*age);
    let yaw=fxRotate(0.27*sin(time*1.7)+0.11);
    let u=yaw*ro.xz;
    let v=yaw*rd.xz;
    let o=vec3f(u.x,ro.y-0.30,u.y);
    let d=vec3f(v.x,rd.y,v.y);
    let red=vec3f(0.99,0.025,0.09);
    let brass=vec3f(1.0,0.64,0.21);
    let silver=vec3f(0.62,0.73,0.88);
    let ac=fxRotate(0.80);
    let tilt=vec3f(ac*o.xy,o.z);
    let axis=vec3f(ac*d.xy,d.z);
    let radius=0.341+0.035*(1.0-damp);
    var color=fxFloor(ro,rd,red*0.13,0.29);
    var stop=10.0;
    let range=fxBall(o,d,0.41);
    var t=range.x;
    for(var i=0;i<110 && t<range.y;i++){
        let p=o+d*t;
        let h=chimeDistance(p,swing);
        if h.x<0.00041 {
            stop=t;
            let e=vec2f(0.00058,-0.00058);
            let n=normalize(e.xyy*chimeDistance(p+e.xyy,swing).x+e.yyx*chimeDistance(p+e.yyx,swing).x
                   +e.yxy*chimeDistance(p+e.yxy,swing).x+e.xxx*chimeDistance(p+e.xxx,swing).x);
            let q=vec3f(fxRotate(-swing)*(p.xy-vec2f(0,0.197)),p.z);
            let arc=fxFold(q.xz,12.0);
            let pattern=abs(abs(arc.y)+abs(q.y+0.194)*0.37-0.028);
            let texture=0.77+0.28*noise3(q*170.0);
            let inlay=pattern<0.0029 && abs(q.y+0.194)<0.087;
            let tint=select(silver,brass,h.y>1.5 || inlay);
            color=fxBrass(n,d,tint)*texture;
            color+=red*0.26*exp(-34.0*abs((ac*p.xy).y));
            break;
        }
        t+=0.91*h.x;
    }
    // The glyph is a cylindrical ribbon, intersected at both depths so it
    // can wind behind and in front of the bell.
    let k=dot(axis.xz,axis.xz);
    let b1=dot(tilt.xz,axis.xz);
    let c1=dot(tilt.xz,tilt.xz)-radius*radius;
    let det=b1*b1-k*c1;
    if k>0.00001 && det>0.0{
        for(var j=0;j<2;j++){
            let depth=(-b1+select(1.0,-1.0,j==1)*sqrt(det))/k;
            if depth<0.0 || depth>stop {continue;}
            let p=tilt+axis*depth;
            let a=atan2(p.z,p.x);
            let h=p.y-0.022*sin(3.0*a+time*1.9);
            let stripe=fxGlow(abs(h)-0.028,0.0022);
            let line=1.0-smoothstep(0.022,0.028,abs(h));
            let rune=abs(abs(fract(a*48.0/fxTau-time*1.6)-0.5)*0.044+abs(h)-0.012);
            let glyph=fxGlow(rune,0.0016);
            color=mix(color,red*0.48+brass*glyph,line*(0.64+0.25*damp));
            color+=red*stripe*(0.69+0.26*damp);
        }
    }
    // A circular outline and slash are anchored to the moving cage.
    let depth=fxPlane(o,d,vec3f(0,0,1),0.0);
    if depth>0.0 && depth<stop{
        let q=(o+d*depth).xy;
        color+=red*fxGlow(length(q)-radius,0.0054);
    }
    for(var j=0;j<3;j++){
        let local=fract(age*3.0+f32(j)/3.0);
        let point=fxPlane(o,d,vec3f(0,1,0),-0.218-0.058*local);
        if point>0 && point<stop {
            let r=length((o+d*point).xz);
            color+=brass*fxGlow(r-(0.151+0.238*local),0.0027)*sin(local*3.14159)*(1.0-damp);
        }
    }
    // Hissing flecks escape at the two junctions of the seal.
    for(var i=0;i<24;i++){
        let f=f32(i);
        let age2=fract(time*1.13+f*0.618034);
        let angle=f*2.8+age2;
        let side=select(1.0,-1.0,i%2==0);
        let point=vec3f(side*radius+cos(angle)*age2*0.074,
                        age2*0.11-0.028,sin(angle)*age2*0.092);
        let v0=point-tilt;
        if dot(v0,axis)<stop {
            color+=brass*fxGlow(fxRay(v0,axis),0.0021)*sin(age2*3.14159);
        }
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (hush(ro, normalize(rd + diagonal), time)
                + hush(ro, normalize(rd - diagonal), time));
}
