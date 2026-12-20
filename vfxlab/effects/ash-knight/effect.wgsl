fn unite(a: vec2f, b: vec2f) -> vec2f {
    return select(a,b,b.x<a.x);
}



fn idol(p: vec3f) -> vec2f {
    let q=vec3f(abs(p.x),p.y,p.z);
    let c=q-vec3f(0,0.123,0);
    let r=length(c.xz);
    let crown=length(vec2f(r,max(0.0,c.y)*1.06))-0.116;
    let helmet=max(crown,-0.095-c.y-0.29*c.z);
    let eye=max(max(abs(c.y-0.017-0.14*c.x)-0.012,c.x-0.108),0.041-c.z);
    let visor=max(abs(c.x)-0.015,0.079-c.z);
    let mask=max(helmet,-min(eye,visor));
    var h=vec2f(mask*0.77,1);
    let face=length(c)-0.101;
    h=unite(h,vec2f(face,2));
    let ridge=length(vec2f(crown,c.y-0.044-0.23*c.x))-0.007;
    let crest=max(length(vec2f(crown,c.x))-0.014,0.042-c.y);
    h=unite(h,vec2f(min(ridge,crest)*0.76,3));
    let span=clamp((c.y-0.03)/0.177,0,1);
    let horn=length(vec2f(c.x-0.102-0.112*sqrt(span+0.063)+0.021,c.z+0.012+span*0.042))-0.043*(1.0-span);
    h=unite(h,vec2f(max(horn,abs(c.y-0.118)-0.089)*0.49,3));
    let neck=max(length(p.xz)-0.096,abs(p.y+0.01)-0.078);
    let bust=length((p-vec3f(0,-0.159,0))*vec3f(0.66,0.71,1.16))-0.159;
    let armor=max(bust,-0.274-p.y);
    h=unite(h,vec2f(min(neck,armor)*0.79,1));
    let shoulder=q-vec3f(0.212,-0.072,0);
    let pad=max(length(shoulder*vec3f(0.98,0.86,1))-0.102,-0.037-shoulder.y-0.29*shoulder.x);
    h=unite(h,vec2f(pad*0.89,1));
    let rim=max(length(shoulder*vec3f(0.98,0.86,1))-0.108,abs(shoulder.y+0.037+0.29*shoulder.x)-0.012);
    h=unite(h,vec2f(rim*0.81,3));
    let spike=length(vec2f(shoulder.x-0.47*shoulder.y,shoulder.z))-0.048+0.26*shoulder.y;
    h=unite(h,vec2f(max(spike,max(0.041-shoulder.y,shoulder.y-0.182))*0.74,3));
    let gem=length((q-vec3f(0,-0.104,0.136))*vec3f(1,0.83,1.8))-0.043;
    return unite(h,vec2f(gem*0.51,2));
}

fn knight(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let yaw=0.56*sin(time*0.87);
    let a=fxRotate(yaw)*ro.xz;
    let b=fxRotate(yaw)*rd.xz;
    let o=vec3f(a.x,ro.y-0.318,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let orange=vec3f(1.29,0.287,0.057);
    let gold=vec3f(1.18,0.692,0.237);
    let ink=vec3f(0.119,0.059,0.209);
    let plane=-0.144+0.119*cos(time*2.21-0.48);
    var color=fxFloor(ro,rd,orange*0.139,0.293);
    let range=fxBall(o,d,0.438);
    var depth=9.0;
    var t=range.x;
    for(var i=0;i<157 && t<range.y;i++){
        let p=o+t*d;
        let h=idol(p);
        let burn=plane-p.y+0.05*p.x+0.061*(noise3(p*24.0)-0.5);
        let dist=max(h.x,0.37*burn);
        if dist<0.00042 {
            depth=t;
            let e=vec2f(0.00059,-0.00059);
            let n0=e.xyy*idol(p+e.xyy).x+e.yyx*idol(p+e.yyx).x
                +e.yxy*idol(p+e.yxy).x+e.xxx*idol(p+e.xxx).x;
            let n=select(normalize(n0),vec3f(0,-1,0),burn> -0.001);
            let edge=pow(clamp(1.0+dot(d,n),0,1),2.41);
            let grain=fbm3(p*49.0);
            let steel=fxBrass(n,d,vec3f(0.126,0.153,0.201));
            color=steel*(0.63+0.47*grain)+ink*edge;
            if h.y==2 {
                color=orange*(0.68+0.62*grain+0.69*edge);
                if p.y<0.0 {
                    let q=length((p.xy+vec2f(0,0.104))*vec2f(1,0.83));
                    color+=gold*(fxGlow(q-0.029,0.0027)+0.73*fxGlow(q,0.0061));
                }
            }
            if h.y==1 {
                let groove=fxGlow(grain-0.467,0.019);
                color+=orange*groove*(0.077+0.62*exp(-8.6*abs(burn)));
                if p.y>0.0 && p.y<0.109 && p.z>0.07 {
                    let slits=abs(fract(abs(p.x)*67.0)-0.5);
                    color+=orange*fxGlow(slits,0.079)*(1.0-smoothstep(0.022,0.039,abs(p.y-0.071)));
                }
            }
            if h.y==3 {color=fxBrass(n,d,vec3f(0.71,0.356,0.103));}
            let threshold=0.018+0.029*grain;
            color+=orange*fxGlow(burn,threshold*0.51);
            color+=gold*fxGlow(burn+0.008,0.0036);
            break;
        }
        t+=dist*0.76;
    }
    // Fragments detach from the moving burn line before turning to embers.
    for(var j=0;j<155;j++){
        let id=f32(j);
        let u=fract(time*0.58+id*0.618);
        let seed=hash21(vec2f(id,7.39));
        let angle=id*1.82+u*1.39;
        let start=0.106+0.074*seed;
        let radius=start+u*(0.204+0.035*seed);
        let orbit=fxPolar(angle)*radius;
        let point=vec3f(orbit.x,plane+u*(0.31*seed-0.27)+0.056*sin(3.71*id),orbit.y);
        let size=(0.005+0.014*seed)*(1.0-u)*(smoothstep(-0.317,-0.249,point.y));
        if size<0.0008 || point.y< -0.309 {continue;}
        let delta=point-o;
        if fxRay(delta,d)>size*2.1 || dot(delta,d)>depth+0.035 {continue;}
        let axis=normalize(vec3f(cos(angle),sin(id),sin(angle)));
        let side=normalize(cross(axis,vec3f(0,1,0)));
        let basis=mat3x3f(axis,side,cross(axis,side));
        let box=boxRange(-delta*basis,d*basis,vec3f(-size),vec3f(size));
        if box.y>box.x && box.x<depth {
            depth=box.x;
            let p=(-delta+d*box.x)*basis;
            let facing=abs(p)/size;
            let light=select(0.36,0.857,facing.y>0.998);
            let second=max(min(facing.x,facing.y),min(max(facing.x,facing.y),facing.z));
            let bevel=fxGlow(1.0-second,0.087);
            color=mix(ink,orange,u+0.17)*light+gold*0.19*seed+orange*0.31*bevel;
        }
    }
    for(var j=0;j<68;j++){
        let id=f32(j);
        let age=fract(time*0.47+id*0.618);
        let orbit=fxPolar(1.56*id+age*2.74)*(0.223+0.132*hash21(vec2f(id,3.81)));
        let v=vec3f(orbit.x,-0.31+0.557*age,orbit.y)-o;
        if dot(v,d)<depth {color+=mix(orange,gold,age)*fxStar(v,d,0.0021)*sin(age*3.14159);}
    }
    let eye=vec3f(0,0.14,0.11)-o;
    if dot(eye,d)<depth+0.027 {color+=orange*0.61*fxStar(eye,d,0.011);}
    return color;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let e=0.24*(dpdx(rd)+dpdy(rd));
    return 0.5*(knight(ro,normalize(rd+e),time)+knight(ro,normalize(rd-e),time));
}
