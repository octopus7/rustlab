fn funnyTip(i:i32,t:f32)->vec3f{
    let f=f32(i-1);
    return vec3f(f*(0.321+0.029*sin(t*3.32+f)),0.029+0.112*(1.0-abs(f))+0.044*sin(t*4.1+f*2.2),0.073+0.142*(1.0-abs(f))+0.035*cos(t*3.2+f*2.2));
}
fn funnyCap(p:vec3f,t:f32)->vec3f{
    let radius=length(p.xz);
    let rim=length(vec2f(radius-0.196,p.y+0.099))-0.022;
    let band=max(abs(radius-0.191)-0.012,abs(p.y+0.14)-0.042);
    let piping=length(vec2f(radius-0.195,p.y+0.181))-0.013;
    let crown=max(abs(length((p+vec3f(0,0.084,0))*vec3f(1,0.86,1))-0.184)-0.016,-p.y-0.089);
    var body=vec3f(min(piping,rim),1.0,0.0);
    if band<body.x{body=vec3f(band,2.0,0.0);}
    if crown<body.x{body=vec3f(crown,0.0,0.0);}
    for(var j=0;j<3;j++){
        let f=f32(j-1);
        let tip=funnyTip(j,t);
        let root=vec3f(0.123*f,0.009,0);
        let h=vec3f(f*0.293+0.065*(1.0-abs(f)),0.494-0.204*abs(f),-0.062+0.034*cos(t*2.2+f));
        var a=root;
        for(var i=1;i<=7;i++){
            let k=f32(i)/7.0;
            let b=mix(mix(root,h,k),mix(h,tip,k),k);
            let seg=b-a;
            let z=clamp(dot(seg,p-a)/dot(seg,seg),0.0,1.0);
            let u=k-(1.0-z)/7.0;
            let d=length(p-a-seg*z)-mix(0.112,0.007,u);
            if d<body.x{body=vec3f(d,3.0+f,u);}
            a=b;
        }
        let knob=length(p-tip+vec3f(0,0.034,0))-0.041;
        if knob<body.x{body=vec3f(knob,5.0,p.y-tip.y+0.034);}
    }
    return body;
}
fn foolRay(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let brass=vec3f(1.0,0.576,0.199);
    let red=vec3f(0.884,0.044,0.156);
    let grape=vec3f(0.311,0.09,0.574);
    let ocean=vec3f(0.024,0.489,0.521);
    let diamond=vec3f(0.99,0.754,0.464);
    let yaw=fxRotate(0.71*sin(t*1.42)+0.19*t);
    let roll=fxRotate(0.131*sin(t*3.16));
    let rel=ro-fxCenter-vec3f(0,0.034*sin(t*3.1)-0.036,0);
    let offset=vec3f(yaw*rel.xz,rel.y).xzy;
    let view=vec3f(yaw*rd.xz,rd.y).xzy;
    let o=vec3f(roll*offset.xy,offset.z);
    let d=vec3f(roll*view.xy,view.z);
    var c=fxFloor(ro,rd,grape*0.344,0.327);
    var depth=4.0;
    let range=boxRange(o,d,vec3f(-0.413,-0.22,-0.234),vec3f(0.413,0.391,0.311));
    var s=range.x;
    for(var i=0;i<86;i++){
        if s>range.y{break;}
        let q=o+d*s;
        let h=funnyCap(q,t);
        if h.x<0.00031{
            let e=vec2f(0.00032,0.0);
            let n=normalize(vec3f(funnyCap(q+e.xyy,t).x,funnyCap(q+e.yxy,t).x,funnyCap(q+e.yyx,t).x)-h.x);
            let a=atan2(q.z,q.x);
            let weave=0.84+0.26*noise3(q*314.0);
            let v=select(a*12.0,q.x*47.0+q.z*27.0,h.z>0.0);
            let pattern=cos(v)+cos(58.0*q.y);
            var base=select(grape,red,h.y==2.0);
            if h.y==4.0{base=ocean;}
            base=mix(base,diamond*0.894,smoothstep(0.027,0.091,pattern));
            let light=0.57+0.48*dot(n,normalize(vec3f(-0.4,1.0,0.66)));
            let fres=pow(1.0-clamp(-dot(n,d),0.0,1.0),3.0);
            c=base*(light*weave)+brass*fxGlow(pattern,0.056)*0.157+vec3f(0.6,0.23,0.63)*fres*0.64;
            if h.y==1.0||h.y==5.0{
                c=fxBrass(n,d,brass);
                if h.y==5.0{
                    c*=smoothstep(0.0004,0.0027,abs(h.z+0.012))*0.93+0.07;
                    c+=diamond*fxGlow(h.z,0.00136)*0.52;
                }
            }
            depth=s;
            break;
        }
        s+=h.x*0.845;
    }
    for(var j=0;j<3;j++){
        let tip=funnyTip(j,t)-vec3f(0,0.035,0);
        let tint=select(select(grape,red,j==0),ocean,j==2);
        for(var i=0;i<17;i++){
            let k=f32(i);
            let f=fract(t*0.79+0.701*k);
            let a=k*3.711+t*1.053;
            let p=tip+vec3f(fxPolar(a)*f*0.092,-0.33*f).xzy-o;
            if dot(p,d)<depth{
                c+=mix(tint,brass,hash21(vec2f(k,5)))*fxStar(p,d,0.0041)*(1.0-f)*0.92;
            }
        }
        c+=brass*fxGlow(fxRay(tip-o,d),0.044)*0.154;
    }
    return c;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(foolRay(ro, normalize(rd+offset), time) + foolRay(ro, normalize(rd-offset), time));
}
