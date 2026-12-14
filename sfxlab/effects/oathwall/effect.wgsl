const gold=vec3f(1.0,0.57,0.091);
const field=vec3f(0.62,0.028,0.064);
const glow=vec3f(0.99,0.84,0.29);

fn shield(p:vec3f)->vec2f {
    let x=abs(p.x);
    let y=abs(p.y);
    let front=p.z+2.91*x*x;
    let outline=max(x-0.068,y+0.79*x-0.217);
    let rim=max(abs(outline+0.007)-0.007,abs(front)-0.017);
    let face=max(outline,abs(front)-0.01);
    let spine=max(abs(front)-0.017,0.21*y+x-0.038);
    let star=max(abs(front)-0.021,min(abs(y-0.042+0.51*x)-0.005,x+0.47*y-0.036));
    let crest=max(max(star,x-0.059),y-0.068);
    let gem=length(vec3f(p.xy,abs(p.z)-0.018))-0.033;
    let gems=length(vec3f(x-0.051,y-0.149,abs(front)-0.016))-0.007;
    let trim=min(min(rim,spine),min(gems,crest));
    var hit=vec2f(face,1);
    if trim<hit.x {hit=vec2f(trim,2);}
    if gem<hit.x {hit=vec2f(gem,3);}
    return vec2f(hit.x*0.72,hit.y);
}
fn arm(f:f32,phase:f32)->vec4f {
    let h=abs(f)*0.089;
    let amount=smoothstep(0.033+h,0.316+h,phase)*(1.0-smoothstep(0.717+h*0.43,0.913+h*0.41,phase));
    let angle=f*(0.423+0.047*(1.0-amount));
    let v=fxPolar(angle);
    let z=0.367*v.x-0.246;
    let x=0.367*v.y;
    let y=0.124+amount*(0.211-abs(f)*0.032);
    return vec4f(x,y,z,0.54+0.46*amount);
}

fn wall(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let u=fract(t/4.84);
    let pulse=2.81*sin((u-0.5)*6.283185);
    let phase=smoothstep(0.22,0.43,u)*(1.0-smoothstep(0.71,0.98,u));
    let theta=fxRotate(0.19*cos(1.29*t));
    let x=theta*ro.xz;
    let y=theta*rd.xz;
    let o=vec3f(x.x,ro.y,x.y);
    let d=vec3f(y.x,rd.y,y.y);
    var col=fxFloor(ro,rd,mix(field,gold,phase)*0.153,0.365);
    var depth=7.0;
    for(var i=-2;i<=2;i++){
        let f=f32(i);
        let pose=arm(f,u);
        let angle=fxRotate(f*(0.423+0.102*(1.0-pose.w)));
        let a=angle*(o.xz-pose.xz);
        let b=angle*d.xz;
        let p=vec3f(a.x,o.y-pose.y,a.y)/pose.w;
        let v=vec3f(b.x,d.y,b.y);
        let bound=boxRange(p,v,vec3f(-0.071,-0.224,-0.058),vec3f(0.071,0.224,0.058));
        var k=bound.x;
        for(var j=0;j<65 && k<min(bound.y,depth/pose.w);j++){
            let q=p+v*k;
            let h=shield(q);
            if h.x<0.00043 {
                depth=k*pose.w;
                let e=vec2f(0.00054,-0.00054);
                let n=normalize(e.xyy*shield(q+e.xyy).x+e.yyx*shield(q+e.yyx).x
                               +e.yxy*shield(q+e.yxy).x+e.xxx*shield(q+e.xxx).x);
                let coat=select(field,vec3f(0.11,0.04,0.31),i==0);
                let radius=length(q.xy);
                let curve=abs(abs(abs(q.y)-0.106)*0.52+abs(q.x)-0.025);
                let heat=phase*exp(-2.94*abs(pulse-f));
                col=fxBrass(n,v,coat)*0.74+coat*0.23;
                col+=gold*fxGlow(curve,0.0019)*(0.48+heat);
                if h.y>1.5 {col=fxBrass(n,v,gold)+gold*0.11;}
                if h.y>2.5 {col=fxBrass(n,v,coat)+glow*(0.41+heat);}
                col+=gold*heat*exp(-radius*11.0);
                break;
            }
            k+=h.x*0.81;
        }
    }
    var last=arm(-2.0,u);
    for(var j=-2;j<=2;j++){
        let f=f32(j);
        let pose=arm(f,u);
        let off=vec3f(0.055*sin(f*0.43),0,0.055*cos(f*0.43))*pose.w;
        let p=pose.xyz+off;
        if dot(p-o,d)<depth+0.011 {
            col+=glow*fxStar(p-o,d,0.005+0.005*exp(-3.2*abs(f-pulse)))*pose.w;
        }
        let top=pose.xyz+vec3f(0,0.227*pose.w,0);
        let bottom=pose.xyz-vec3f(0,0.227*pose.w,0);
        let light=fxTrail(o,d,bottom,top);
        col+=gold*fxGlow(light.x,0.064)*0.081*phase;
        if j> -2 {
            let prev=last.xyz+vec3f(0.056*sin((f-1.0)*0.43),0,0.056*cos((f-1.0)*0.43));
            let arc=fxTrail(o,d,p,prev);
            if arc.z<depth {col+=glow*fxGlow(arc.x,0.0026)*phase;}
            let middle=(pose.xyz+last.xyz)*0.5;
            let h=vec3f(0,0.23*pose.w,0);
            let pillar=fxTrail(o,d,middle-h,middle+h);
            if pillar.z<depth {col+=gold*fxGlow(pillar.x,0.0053)*phase*0.77;}
            let edge=fxTrail(o,d,top,last.xyz+vec3f(0,0.227*last.w,0));
            if edge.z<depth {col+=gold*fxGlow(edge.x,0.0017)*phase*0.73;}
        }
        for(var m=0;m<10;m++){
            let seed=f*10.0+f32(m);
            let a=fract(0.54*t+seed*0.618034);
            let shift=vec3f(0.077*sin(seed*4.3),(a-0.34)*0.47,0.063*cos(seed*2.29));
            let spark=p+shift;
            if dot(spark-o,d)<depth {
                col+=mix(glow,field,fract(seed*0.949))*fxGlow(fxRay(spark-o,d),0.0023)*sin(a*3.14159);
            }
        }
        last=pose;
    }
    return col;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let v=(dpdx(rd)+dpdy(rd))*0.24;
    return 0.5*(wall(ro,normalize(rd+v),time)+wall(ro,normalize(rd-v),time));
}
