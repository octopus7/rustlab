fn heartCell(p:vec3f,open:f32,beat:f32,gaze:mat2x2f)->vec2f{
    let r=length(p.xz);
    let base=max(r-0.259,abs(p.y+0.228)-0.026)-0.004;
    let bell=length(vec2f(r-0.215,p.y+0.194))-0.009;
    let knob=length(p-vec3f(0,0.301+open*0.13,0))-0.029;
    let bail=length(vec2f(length(p.xy-vec2f(0,0.358+open*0.13))-0.047,p.z))-0.007;
    var dist=min(min(base,bell),min(knob,bail));
    let y=p.y-open*0.13;
    let f=fxFold(p.xz,12.0);
    let u=vec3f(f.xy,y);
    let bars=length(vec3f(f.x-0.222,f.y,max(abs(y+0.053)-0.134,0.0)))-0.0045;
    let roof=length(vec3f(length(vec2f(f.x,max(0.0,y-0.08)))-0.222,f.y,min(0.0,y-0.08)))-0.0058;
    let rib=length(vec2f(r-0.222,y-0.083))-0.008;
    let flake=length(vec3f(f.x-0.222,f.y,(y-0.081)*0.62))-0.015;
    let rim=length(vec2f(r-0.222,y+0.182))-0.0096;
    let gilt=min(min(rib,rim),min(roof,bars));
    dist=min(dist,gilt);
    let inlay=length(vec2f(r-0.259,p.y+0.228))-0.008;
    var obj=vec2f(dist,0);
    if min(flake,inlay)<dist {obj=vec2f(min(flake,inlay),1.0);}
    let h=vec3f(gaze*p.xz,p.y+0.003-open*0.049).xzy/(1.0+beat*0.095);
    let upper=length(vec3f(abs(h.x)-0.069,h.y-0.049,h.z*1.12))-0.083;
    let u2=vec3f(h.x,h.y-0.93*abs(h.x),h.z*1.14);
    let lower=max(h.y-0.051,length(u2)-0.147);
    let hblend=clamp(0.5+0.5*(lower-upper)/0.048,0.0,1.0);
    let gem=(mix(lower,upper,hblend)-0.048*hblend*(1.0-hblend))*0.53;
    if gem<obj.x{obj=vec2f(gem,2.0);}
    return obj;
}
fn rubyRay(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let metal=vec3f(1.0,0.55,0.216);
    let red=vec3f(1.0,0.043,0.12);
    let glow=vec3f(1.0,0.13,0.43);
    let beat=pow(max(0.0,sin(t*7.14)),5.0)+0.54*pow(max(0.0,sin(t*7.14-1.88)),11.0);
    let open=0.80*smoothstep(-0.4,1.0,cos(1.56*t));
    let rot=fxRotate(t*0.22+0.27);
    let gaze=fxRotate(0.45*sin(1.7*t)-t*0.27-0.27);
    let rel=ro-fxCenter-vec3f(0,-0.062-open*0.078+0.018*sin(t*2.0),0);
    let o=vec3f(rot*rel.xz,rel.y).xzy;
    let d=vec3f(rot*rd.xz,rd.y).xzy;
    var c=fxFloor(ro,rd,glow*0.23,0.29);
    var depth=4.0;
    let span=boxRange(o,d,vec3f(-0.274,-0.274,-0.274),vec3f(0.274,0.553,0.274));
    var s=span.x;
    for(var i=0;i<126;i++){
        if s>span.y{break;}
        let q=o+d*s;
        let h=heartCell(q,open,beat,gaze);
        if h.x<0.00032 {
            let e=vec2f(0.00023,0);
            let n=normalize(vec3f(heartCell(q+e.xyy,open,beat,gaze).x,heartCell(q+e.yxy,open,beat,gaze).x,heartCell(q+e.yyx,open,beat,gaze).x)-h.x);
            let r=length(q.xz);
            let a=atan2(q.z,q.x);
            let fres=pow(1.0-abs(dot(n,d)),2.0);
            c=fxBrass(n,d,metal);
            if q.y< -0.194 {
                let motif=abs(r-0.161-0.032*sin(a*9.0));
                c=mix(c*0.79,vec3f(0.166,0.017,0.095),1.0-smoothstep(0.198,0.202,r));
                c+=metal*fxGlow(motif,0.0014);
            }
            if h.y>0.5 {c=fxBrass(n,d,vec3f(0.34,0.062,0.313))+glow*0.38;}
            if h.y>1.5 {
                let veins=fbm3(20.0*q+vec3f(0,0,t*0.37));
                c=fxBrass(n,d,red)*0.85+glow*(0.23+0.41*beat+0.4*fres);
                c+=vec3f(1.0,0.22,0.43)*fxGlow(veins-0.47,0.017)*0.3;
            }
            c+=red*0.12*fxGlow(r,0.174);
            depth=s;
            break;
        }
        s+=h.x*0.94;
    }
    c+=glow*fxGlow(fxRay(o,d),0.135)*(0.084+0.14*beat);
    for(var i=0;i<74;i++){
        let k=f32(i);
        let h=fract(k*0.7127+t*0.24);
        let r=0.155+hash21(vec2f(k,71))*0.191;
        let spark=vec3f(fxPolar(k*32.113+t*0.8)*r,0.582*h-0.231).xzy-o;
        if dot(spark,d)<depth{
            c+=mix(metal,glow,hash21(vec2f(k,3)))*fxStar(spark,d,0.0034)*sin(h*3.141593)*0.61;
        }
    }
    return c;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(rubyRay(ro, normalize(rd+offset), time) + rubyRay(ro, normalize(rd-offset), time));
}
