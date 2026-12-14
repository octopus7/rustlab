fn spirit(p: vec3f,t: f32,reveal: f32) -> vec2f {
    let r=length(p.xz);
    let base=length(vec2f(max(0.0,r-0.087),p.y-0.042))-0.011;
    let globe=max(length(vec2f(r,(p.y-0.114)*1.36))-0.143,0.047-p.y);
    let neck=length(vec2f(r,max(0.0,abs(p.y-0.206)-0.033)))-0.045;
    let rim=length(vec2f(r-0.051,p.y-0.244))-0.014;
    let bead=length(vec2f(r-0.079,p.y-0.199))-0.009;
    let handle=length(vec2f(length(vec2f(abs(p.x)-0.108,p.y-0.174))-0.049,p.z))-0.012;
    let gold=min(min(rim,bead),min(handle,base));
    let bottle=max(min(globe,neck),p.y-0.244);
    var best=select(vec2f(gold,0),vec2f(bottle,1),bottle<gold);
    let q=p-vec3f(0.071*cos(t*2.1),0.467+0.083*reveal,0.028*sin(t));
    let v=vec3f(abs(q.x)-0.049-0.037*(1.0-reveal),q.y,q.z);
    let cut=length(vec3f(v.x*0.78,v.y,v.z*1.43))-0.073;
    let eye=fxRotate(-0.397)*vec2f(v.x-0.004,v.y-0.005);
    let socket=length(vec2f(eye.x*0.46,eye.y))-0.015;
    let lobe=max(max(max(cut,-socket),-q.y+0.27*abs(q.x)-0.059),0.028*(1.0-reveal)-abs(q.x));
    let fin=fxRod(v,vec3f(0.046,0.029,-0.016),vec3f(0.099,0.102,-0.052))-0.013+0.074*max(0.0,v.y);
    let visor=min(lobe,fin);
    if visor<best.x {best=vec2f(visor,2);}
    return best;
}

fn summon(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let reveal=0.5+0.5*sin(t*2.18-2.71);
    let crown=vec3f(0.071*cos(t*2.1),0.467+0.083*reveal,0.028*sin(t));
    let gold=vec3f(1.0,0.58,0.125);
    let lapis=vec3f(0.051,0.21,0.54);
    let mint=vec3f(0.095,1.0,0.719);
    var c=fxFloor(ro,rd,lapis*0.21,0.31);
    let clip=boxRange(ro,rd,vec3f(-0.266,0.014,-0.174),vec3f(0.266,0.684,0.174));
    var depth=clip.x;
    var cut=7.0;
    for(var i=0;i<104 && depth<clip.y;i++){
        let p=ro+rd*depth;
        let h=spirit(p,t,reveal);
        if h.x<0.00039 {
            cut=depth;
            let e=vec2f(0.00071,-0.00071);
            let n=normalize(e.xyy*spirit(p+e.xyy,t,reveal).x+e.yyx*spirit(p+e.yyx,t,reveal).x
                            +e.yxy*spirit(p+e.yxy,t,reveal).x+e.xxx*spirit(p+e.xxx,t,reveal).x);
            if h.y<0.5 {c=fxBrass(n,rd,gold);}
            else if h.y<1.5 {
                let a=atan2(p.z,p.x);
                let choker=abs(p.y-0.112)+0.043*abs(sin(4.0*a))-0.036;
                let wire=fxGlow(choker,0.0021)+fxGlow(abs(p.y-0.119)-0.059,0.0022);
                let gem=length(vec2f(p.y-0.114,0.043*sin(4.0*a)));
                c=fxBrass(n,rd,lapis)+lapis*0.17+gold*wire*0.72+mint*fxGlow(gem,0.012);
            } else {
                let face=p-crown;
                let pattern=fxGlow(abs(face.x)+0.59*face.y-0.079,0.0019);
                c=fxBrass(n,rd,gold)+gold*0.13+mint*0.44*pattern;
            }
            break;
        }
        depth+=h.x*0.635;
    }
    let range=boxRange(ro,rd,vec3f(-0.301,0.231,-0.241),vec3f(0.301,0.718,0.241));
    let ds=(min(range.y,cut)-range.x)/47.0;
    if ds>0.0 {
        for(var i=0;i<47;i++){
            let p=ro+rd*(range.x+(f32(i)+0.5)*ds);
            let u=(p.y-0.238)/(crown.y-0.238);
            let side=mix(vec2f(0),crown.xz,clamp(u,0.0,1.0));
            let axis=side+fxPolar(u*8.1-2.39*t)*0.074*sin(3.14159*clamp(u,0.0,1.0));
            let offset=fxRotate(u*6.0-1.84*t)*(p.xz-axis);
            let q=vec3f(offset,p.y);
            let density=fbm3(q*18.0+vec3f(0,0,-4.1*t));
            let w=0.019+0.067*u+0.061*(density-0.38);
            let fade=1.0-smoothstep(1.01,1.39,u);
            let light=exp(-dot(offset,offset)/max(0.00001,w*w))*fade;
            c+=mix(lapis,mint,density*1.27)*light*ds*10.7;
        }
    }
    for(var j=0;j<54;j++){
        let f=f32(j);
        let seed=hash21(vec2f(f*15.4,2.2));
        let age=fract(f*0.618+t*(0.42+0.33*seed));
        let side=fxPolar(f*5.16+age*4.69)*(0.041+age*0.215*seed);
        let p=vec3f(side.x,0.213+age*0.441,side.y);
        let delta=p-ro;
        if dot(delta,rd)>cut {continue;}
        c+=mix(gold,mint,seed)*fxStar(delta,rd,0.00157+0.00191*seed)*sin(3.14159*age);
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.235;
    return 0.5*(summon(ro,normalize(rd+delta),time)+summon(ro,normalize(rd-delta),time));
}
