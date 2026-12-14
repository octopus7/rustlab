fn wheel(q:vec3f)->vec2f{
    let p=vec3f(q.xy,abs(q.z));
    let r=length(p.xy);
    let fold=fxFold(p.xy,13.0);
    let a=fold.xy;
    let tooth=fxBox(vec3f(a,p.z)-vec3f(0.271,0,0),vec3f(0.039,0.051,0.074))-0.009;
    let opening=max(abs(a.y)-0.11*r,abs(r-0.161)-0.048);
    let disk=max(max(r-0.258,p.z-0.059),-opening)-0.0045;
    let shoulder=max(abs(r-0.236)-0.009,p.z-0.081)-0.003;
    let hub=max(r-0.093,p.z-0.085);
    let boss=max(r+0.47*p.z-0.112,p.z-0.127);
    let gemstone=length(vec2f(r,p.z-0.127))-0.023;
    var hit=vec2f(min(disk,tooth),0);
    let plate=min(min(hub,boss),shoulder);
    if plate<hit.x {hit=vec2f(plate,1);}
    if gemstone<hit.x {hit=vec2f(gemstone,2);}
    return hit;
}

fn wheelLight(p:vec3f,d:vec3f,material:f32,t:f32,angle:f32)->vec3f{
    let e=vec2f(0.00058,-0.00058);
    let n=normalize(e.xyy*wheel(p+e.xyy).x+e.yyx*wheel(p+e.yyx).x
        +e.yxy*wheel(p+e.yxy).x+e.xxx*wheel(p+e.xxx).x);
    let light=normalize(vec3f(fxRotate(angle)*vec2f(-0.63,0.79),0.48));
    let sun=max(dot(n,light),0.0);
    let r=length(p.xy);
    let a=fxFold(p.xy,13.0);
    let rust=vec3f(1.0,0.29,0.062);
    let brass=vec3f(0.96,0.63,0.24);
    let noise=fbm3(p*vec3f(49,39,61));
    let grain=noise3(p*249.0);
    var col=mix(vec3f(0.17,0.118,0.11),vec3f(0.52,0.49,0.55),noise)*(0.41+sun)*(0.73+0.38*grain);
    if material>0.5 {
        let inv=fxRotate(-angle);
        col=fxBrass(vec3f(inv*n.xy,n.z),vec3f(inv*d.xy,d.z),brass);
        col+=rust*fxGlow(r-0.079,0.0034)+brass*fxGlow(r-0.058,0.0019);
    }
    if material>1.5 {
        col=rust*(0.58+0.42*sun)+brass*fxGlow(r,0.011);
    }
    let tread=fxGlow(abs(p.z)-0.045,0.002)*smoothstep(0.307,0.316,a.x);
    col+=rust*tread*0.92;
    let glyph=abs(abs(a.y)*0.61+abs(a.x-0.284)-0.019);
    let edge=fxGlow(glyph,0.0019)*(1.0-smoothstep(0.029,0.045,abs(a.y)));
    let laid=fxGlow(abs(a.y)-0.024,0.0018)*smoothstep(0.09,0.145,r)*(1.0-smoothstep(0.17,0.214,r));
    col+=rust*(edge+laid)*(0.74+0.48*sin(8.1*t-a.z*0.967));
    col+=brass*fxGlow(r-0.107,0.0028);
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let speed=3.64;
    let angle=time*speed;
    let roll=fxRotate(angle);
    let bounce=0.5+0.5*cos(angle*13.0);
    let center=vec3f(0.053*sin(2.8*time),0.323+0.006*bounce+0.058*pow(0.5+0.5*cos(time*4.7),6.0),0.0);
    let offset=ro-center;
    let o=vec3f(roll*offset.xy,offset.z);
    let d=vec3f(roll*rd.xy,rd.z);
    let range=fxBall(o,d,0.34);
    var z=range.x;
    var depth=6.0;
    var col=studio(rd);
    let rust=vec3f(1.0,0.26,0.044);
    let stone=vec3f(0.48,0.35,0.29);
    let g=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    if g>0.0 {
        depth=g;
        let p=ro+rd*g;
        let q=p+vec3f(angle*0.312,0,0);
        let horizontal=1.0-smoothstep(0.15,0.69,abs(p.x));
        let terrain=fbm3(q*vec3f(35,1,119));
        let groove=fxGlow(abs(p.z)-0.059,0.0048);
        let edge=1.0-smoothstep(0.093,0.245,abs(p.z));
        let wake=(1.0-smoothstep(-0.09,0.12,p.x))*(0.11+groove);
        col+=horizontal*edge*(stone*terrain*0.51+rust*wake*terrain*1.7);
    }
    for(var i=0;i<94 && z<min(range.y,depth);i++){
        let p=o+z*d;
        let hit=wheel(p);
        if hit.x<0.00037 {
            depth=z;
            col=wheelLight(p,d,hit.y,time,angle);
            break;
        }
        z+=hit.x*0.71;
    }
    for(var i=0;i<6;i++){
        let k=f32(i);
        var prev=vec3f(0);
        for(var j=0;j<21;j++){
            let s=f32(j)/20.0;
            let theta=fxTau*k/6.0-angle+1.23*s;
            let offset2=fxPolar(theta)*(0.326+0.025*s);
            let at=center+vec3f(offset2,select(-0.056,0.056,i%2==0));
            if j>0 {
                let seg=fxTrail(ro,rd,prev,at);
                if seg.z<depth {
                    col+=rust*fxGlow(seg.x,0.0018)*(1.0-s)*(0.41+0.46*bounce);
                }
            }
            prev=at;
        }
    }
    for(var j=0;j<128;j++){
        let k=f32(j);
        let seed=hash21(vec2f(k,21));
        let f=fract(1.32*time+0.71813*k+seed);
        let u=hash21(vec2f(3.79,k));
        let distance=-f*(0.28+0.35*u);
        let at=vec3f(distance+0.039+0.053*sin(2.8*(time-f/1.32)),0.011+f*(1.0-f)*(0.25+0.73*seed),0.085*sign(u-0.5)+f*(seed-0.5)*0.34);
        let velocity=vec3f(-0.28-0.35*u,(1.0-2.0*f)*(0.25+0.73*seed),(seed-0.5)*0.34);
        let hit=fxTrail(ro,rd,at-velocity*0.081,at);
        if hit.z>=depth {continue;}
        let show=(1.0-smoothstep(0.5,0.93,f));
        if j%3==0 {
            let b=fxBall(ro-at,rd,(0.004+0.009*u)*show);
            if b.x<b.y {
                let n=normalize(ro+rd*b.x-at);
                col=stone*(0.41+0.51*n.y)*noise3(n*3.0)+rust*0.19;
                depth=b.x;
            }
        }else{
            col+=mix(rust,vec3f(1.0,0.75,0.21),seed)*fxGlow(hit.x,0.0014+0.0015*seed)*show*(0.12+0.93*hit.y);
        }
    }
    return col;
}
