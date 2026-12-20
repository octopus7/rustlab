// A feather is rendered as a thin, tapered ellipsoid in its own moving
// frame. Track the closest surface so wing coverts occlude the primaries.
struct Bird {
    distance: f32,
    color: vec3f
}

const plumage=vec3f(0.055,0.16,0.45);
const teal=vec3f(0.08,0.68,0.93);
const brass=vec3f(0.96,0.56,0.14);

fn body(bird:ptr<function,Bird>,ro:vec3f,rd:vec3f,center:vec3f,axis:vec3f,coat:vec3f,hot:f32) {
    let ov=(ro-center)/axis;
    let ray=rd/axis;
    let hit=fxBall(ov,normalize(ray),1.0);
    let depth=hit.x/length(ray);
    if hit.x>=hit.y || depth>=(*bird).distance {return;}
    let n=normalize((ov+depth*ray)/axis);
    let light=max(0.0,dot(n,normalize(vec3f(-0.72,1.0,0.81))));
    let edge=pow(1.0-clamp(-dot(rd,n),0.0,1.0),2.5);
    (*bird).color=coat*(0.36+light+0.66*hot)+teal*edge*0.92;
    (*bird).distance=depth;
}

fn vane(bird:ptr<function,Bird>,ro:vec3f,rd:vec3f,root:vec3f,tip:vec3f,up:vec3f,width:f32,coat:vec3f,shine:f32) {
    let axis=tip-root;
    let y=normalize(axis);
    let x=normalize(cross(y,up));
    let z=cross(x,y);
    let frame3=transpose(mat3x3f(x,y,z));
    let radii=vec3f(width,0.5*length(axis),width*0.26);
    let o=frame3*(ro-0.5*(root+tip))/radii;
    let d=frame3*rd/radii;
    let range=fxBall(o,normalize(d),1.0);
    let depth=range.x/length(d);
    if range.x>=range.y || depth>=(*bird).distance {return;}
    let p=o+depth*d;
    let n=normalize(transpose(frame3)*(p/radii));
    let h=p.y*0.5+0.5;
    let trim=smoothstep(0.63,0.67,h)*(1.0-smoothstep(0.74,0.78,h));
    let stem=exp(-23.0*abs(p.x));
    let pearl=0.5+0.5*sin(p.y*61.0-abs(p.x)*9.0);
    let gloss=fxBrass(n,rd,coat);
    let edge=pow(1.0-clamp(-dot(rd,n),0.0,1.0),2.4);
    let accent=max(trim*shine,stem*0.49);
    var color=mix(0.58*coat+0.58*gloss,brass*1.36,accent)*(0.81+0.19*pearl);
    color+=teal*(edge*0.64+shine*smoothstep(0.79,0.99,h)*0.94);
    (*bird).color=color;
    (*bird).distance=depth;
}

fn birdRay(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let beat=3.51*time+0.77;
    let flap=sin(beat);
    let turn=fxRotate(-0.25+0.48*sin(time*1.17));
    let eye=ro-fxCenter-vec3f(0,0.047*cos(beat),0);
    let u=turn*eye.xz;
    let v=turn*rd.xz;
    let o=vec3f(u.x,eye.y,u.y);
    let d=vec3f(v.x,rd.y,v.y);
    var bird=Bird(20.0,fxFloor(ro,rd,vec3f(0.055,0.071,0.19),0.35));
    body(&bird,o,d,vec3f(0,-0.018,0),vec3f(0.072,0.078,0.166),plumage,0);
    body(&bird,o,d,vec3f(0,0.026,0.110),vec3f(0.068,0.062,0.088),teal,0.06);
    body(&bird,o,d,vec3f(0,0.062,0.155),vec3f(0.064,0.056,0.073),plumage,0.0);
    body(&bird,o,d,vec3f(0,0.049,0.224),vec3f(0.028,0.022,0.049),brass,0.45);
    body(&bird,o,d,vec3f(0,0.034,0.256),vec3f(0.014,0.023,0.013),brass,0.31);
    let zenith=vec3f(0,1,0);
    let tail=0.048*sin(beat-1.26);
    // Three overlapping collars blend the breast and tail silhouettes.
    for(var i=0;i<15;i++){
        let phi=f32(i)*fxTau/15.0;
        let fan=vec3f(cos(phi),sin(phi),0);
        let base=vec3f(0,0.026,0.133)+fan*0.047;
        let neck=vec3f(0,0.003,0.061)+fan*0.080;
        let chest=vec3f(0,-0.026,-0.056)+fan*0.086;
        let rump=vec3f(0,-0.025,-0.156)+fan*0.045;
        vane(&bird,o,d,base,neck,fan,0.024,mix(brass,teal,0.22),0.15);
        vane(&bird,o,d,neck-fan*0.01,chest,fan,0.025,mix(teal,plumage,0.56),0.74);
        vane(&bird,o,d,chest-fan*0.017,rump,fan,0.021,plumage,0.13);
    }
    vane(&bird,o,d,vec3f(0,0.064,0.218),vec3f(0,0.162,0.066),zenith,0.022,brass,0.35);
    for(var i=0;i<9;i++){
        let k=f32(i)-4.0;
        let root=vec3f(0.006*k,-0.018,-0.064);
        let tip=vec3f(k*0.033,tail-0.059+0.006*abs(k),-0.36+0.021*abs(k));
        vane(&bird,o,d,root,tip,zenith,0.026,mix(teal,plumage,0.2*abs(k)),0.94);
    }
    var arc=vec3f(0);
    for(var j=0;j<2;j++){
        let signum=2.0*f32(j)-1.0;
        let eyePoint=vec3f(0.042*signum,0.069,0.203);
        body(&bird,o,d,eyePoint,vec3f(0.012,0.011,0.012),brass*1.19,1.3);
        body(&bird,o,d,eyePoint+vec3f(0.003*signum,0,0.008),vec3f(0.0075,0.007,0.007),plumage*0.34,0.0);
        body(&bird,o,d,eyePoint+vec3f(0.005*signum,0.003,0.014),vec3f(0.003),vec3f(1),1.0);
        let crest=vec3f(0.089*signum,0.143,0.081);
        vane(&bird,o,d,eyePoint,crest,vec3f(0,0,1),0.019,brass,0.14);
        let shoulder=vec3f(0.031*signum,0.007,0.065);
        let wrist=vec3f(0.175*signum,0.083+0.10*flap,0.045);
        let tip=vec3f((0.365-0.048*flap*flap)*signum,0.117+0.176*sin(beat-0.54),-0.108);
        let up=normalize(cross(vec3f(0,0,signum),wrist-shoulder));
        body(&bird,o,d,shoulder,vec3f(0.052,0.034,0.043),plumage,0.12);
        for(var k=0;k<16;k++){
            let h=f32(k)/15.0;
            let elbow=mix(shoulder,wrist,pow(h,0.85));
            let point=mix(vec3f(0.066*signum,-0.044,-0.18),tip,h)
                + vec3f(0.085*signum,-0.056,-0.156)*sin(h*3.14159);
            let coat=mix(plumage,teal,0.11+0.41*h);
            vane(&bird,o,d,elbow,point,up,0.023-0.005*h,coat,0.83);
            let ridge=mix(elbow,point,0.59)+up*0.012;
            vane(&bird,o,d,elbow+up*0.008,ridge,up,0.021-0.004*h,mix(teal,plumage,h),0.61);
        }
        vane(&bird,o,d,shoulder,wrist+up*0.01,up,0.033,brass,0.41);
        vane(&bird,o,d,wrist,tip,up,0.024,brass,0.46);
        var start=tip;
        var wire=1.0;
        for(var l=1;l<=19;l++){
            let h=f32(l)/19.0;
            let shock=noise3(vec3f(time*7.6,f32(l),signum*6.1))-0.5;
            let q=tip+vec3f(-0.129*signum*h+shock*0.061,-0.23*h,0.19*h+shock*0.072);
            let sample=fxTrail(o,d,start,q);
            wire=min(wire,sample.x+0.003*h);
            start=q;
        }
        arc+=teal*fxGlow(wire,0.004)+vec3f(1.0)*fxGlow(wire,0.0017);
        arc+=vec3f(0.55,0.93,1)*fxStar(tip-o,d,0.008);
    }
    for(var j=0;j<35;j++) {
        let k=f32(j);
        let phase=fract(0.92*time+hash21(vec2f(k,0.4)));
        let side=select(-1.0,1.0,j%2==0);
        let pos=vec3f((0.14+0.23*hash21(vec2f(6,k)))*side,
           0.035+0.15*sin(beat-2.9*phase)*sin(k*8.4),0.042-0.46*phase);
        let wire=fxTrail(o,d,pos,pos-vec3f(0,0.014*cos(k),0.081));
        if wire.z<bird.distance {
            arc+=teal*fxGlow(wire.x,0.0017)*sin(3.14159*phase)*(1.0-wire.y)*0.71;
        }
    }
    return bird.color+arc;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let delta=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(birdRay(ro,normalize(rd+delta),time)+birdRay(ro,normalize(rd-delta),time));
}
