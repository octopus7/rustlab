// Each planar facet of the octagon carries lead tracery and a rose window.
// A wave of protection travels along the perimeter, lifting the panes in turn.
const gold = vec3f(1.00, 0.65, 0.19);
const pearl = vec3f(0.48, 0.98, 1.0);

fn pane(q: vec2f, face: f32, t: f32, incidence: f32) -> vec4f {
    let x = abs(q.x);
    let pulse = pow(0.5 + 0.5*cos(face*0.785398 - 2.1*t), 3.0);
    let y = q.y/(0.84 + 0.16*pulse);
    let r = length(vec2f(x+0.063,max(0.0,y-0.342)));
    let outer = max(0.065-y, r-0.173);
    if outer>0.029 {return vec4f(0);}
    let frameD = min(abs(outer), abs(outer+0.010));
    let lancet = vec2f(abs(x-0.048)+0.017,max(0.0,y-0.266));
    let ogive = length(lancet)-0.056;
    let lens = vec2f(q.x,y-0.373);
    let disk = length(lens);
    let petals = fxFold(lens,8.0);
    let whorl = length(petals.xy-vec2f(0.031,0.0))-0.012;
    let centerline = min(abs(disk-0.052), abs(disk-0.013));
    let halo = min(centerline,abs(whorl));
    let arc = abs(ogive);
    let glazing = min(halo,arc);
    let seam = min(abs(y-0.104),abs(y-0.266));
    let lead = min(glazing,seam);
    let accent = max(0.0,1.0 - smoothstep(0.0,0.005,lead));
    let channel = fxGlow(frameD,0.0017)*0.86 + fxGlow(outer,0.004)*0.16;
    var pigment = mix(vec3f(0.03,0.145,0.45),vec3f(0.035,0.65,0.74),pulse);
    let lines = fxRotate(0.785398)*vec2f(q.x,y)*17.0;
    let tile = min(abs(fract(lines.x)-0.5), abs(fract(lines.y)-0.5));
    let grain = hash21(floor(lines+0.5));
    if ogive<0.0 {
        pigment = mix(vec3f(0.09,0.56,0.98),vec3f(0.02,0.21,0.50),grain);
        pigment *= 0.45 + 0.55*smoothstep(0.015,0.049,tile);
    }
    if disk<0.052 {
        pigment = select(vec3f(0.37,0.035,0.29),vec3f(0.94,0.28,0.07),whorl<0.0);
        if disk<0.013 {pigment = pearl*1.65;}
    }
    let front = 0.39 + 0.61*smoothstep(0.0,0.6,incidence);
    let paneMask = (1.0-smoothstep(-0.001,0.001,outer))*front;
    let scan = y-0.57*fract(0.47*t-face/8.0);
    let shine = 0.07+0.86*exp(-900.0*scan*scan);
    let art = mix(pigment*(0.78+shine),vec3f(0.72,0.47,0.23),accent*0.87);
    let outColor = paneMask*art + gold*channel*front + pearl*fxGlow(lead,0.0012)*0.31*paneMask;
    let alpha = clamp(paneMask*0.72 + channel*0.74,0.0,0.98);
    return vec4f(outColor,alpha);
}

fn ward(ro: vec3f, rd: vec3f, t: f32) -> vec3f {
    let rot = 0.315*t-0.441;
    let spin = fxRotate(-rot);
    let floorT = fxPlane(ro,rd,vec3f(0,1,0),0.0);
    var color = fxFloor(ro,rd,vec3f(0.031,0.187,0.24),0.40);
    if floorT>0.0 {
        let base = spin*(ro+rd*floorT).xz;
        let r = length(base);
        let f = fxFold(base,8.0);
        let inset = abs(length(f.xy-vec2f(0.285,0))-0.105);
        let etching = min(abs(f.x-0.307),min(abs(r-0.199),inset));
        color += gold*0.72*fxGlow(etching,0.0015) + pearl*0.57*fxGlow(r-0.358,0.002);
        color += vec3f(0.04,0.31,0.65)*smoothstep(0.0,0.24,r)*(1.0-smoothstep(0.31,0.34,r));
    }
    // Intersections are held apart to blend back glass, inner light and front glass.
    var near = vec4f(0.0);
    var far = vec4f(0.0);
    for(var i=0;i<8;i++){
        let angle = f32(i)*0.78539816 + rot;
        let facing = fxPolar(angle);
        let normal = vec3f(facing.x,0,facing.y);
        let k = fxPlane(ro,rd,normal,0.302);
        if k<=0.0 {continue;}
        let point = ro+rd*k;
        let arc = dot(point.xz,vec2f(-facing.y,facing.x));
        if abs(arc)>0.1252 || point.y<0.023 || point.y>0.545 {continue;}
        let incidence = dot(rd,normal);
        let glass = pane(vec2f(arc,point.y),f32(i),t,abs(incidence));
        if incidence<0.0 {near=glass;} else {far=glass;}
    }
    color = color*(1.0-far.w) + far.rgb*0.57;
    for (var j=0;j<8;j++) {
        let a=f32(j)*0.78539816+rot;
        let p=fxPolar(a+0.392699)*0.3269;
        let u=vec3f(p.x,0.013,p.y);
        let ray=fxTrail(ro,rd,u,u+vec3f(0,0.31+0.075*cos(t*1.8+a),0));
        color+=gold*fxGlow(ray.x,0.0022)*(0.95-0.8*ray.y);
    }
    for(var i=0;i<43;i++){
        let f=f32(i);
        let age=fract(t*0.29+0.618*f);
        let u=fxPolar(2.33*f+1.91*age)*(0.07+0.16*hash21(vec2f(f,2.2)));
        let delta=vec3f(u.x,0.035+0.63*age,u.y)-ro;
        color+=mix(pearl,gold,age)*sin(3.14159*age)*fxStar(delta,rd,0.0028);
    }
    let inner=fxRay(fxCenter-ro,rd);
    color+=vec3f(0.27,0.69,1.0)*0.30*exp(-inner*6.3);
    color=color*(1.0-near.w)+near.rgb;
    // A diamond of white light keeps station above each rising arch.
    for(var i=0;i<8;i++){
        let a=f32(i)*0.78539816 + rot;
        let pulse=pow(0.5+0.5*cos(f32(i)*0.785398-2.1*t),3.0);
        let u=fxPolar(a)*0.302;
        let y=0.502*(0.84+0.16*pulse)+0.053+0.011*sin(a+t*3.0);
        let jewel=vec3f(u.x,y,u.y);
        let delta=jewel-ro;
        let extent=fxRay(delta,rd);
        if extent<0.081 {
            let side=vec3f(-sin(a),0,cos(a))*0.015;
            let up=vec3f(0.0,0.032,0.0);
            let visibility=select(1.0,1.0-near.w,dot(delta,rd)>length(ro-fxCenter));
            let d = min(min(fxTrail(ro,rd,jewel+up,jewel+side).x,fxTrail(ro,rd,jewel-up,jewel+side).x),
                        min(fxTrail(ro,rd,jewel+up,jewel-side).x,fxTrail(ro,rd,jewel-up,jewel-side).x));
            color+=visibility*(gold*fxGlow(d,0.0016)+pearl*fxStar(delta,rd,0.0038));
        }
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let jitter=0.24*(dpdx(rd)+dpdy(rd));
    return 0.5*(ward(ro,normalize(rd+jitter),time)+ward(ro,normalize(rd-jitter),time));
}
