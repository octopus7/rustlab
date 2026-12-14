const gold=vec3f(0.99,0.58,0.163);
const blue=vec3f(0.086,0.58,1);
const enamel=vec3f(0.043,0.114,0.25);

fn indicator(t:f32)->f32 {
    let phase=0.812*t;
    let h=fract(phase);
    return (floor(phase)+smoothstep(0.29,0.92,h)+0.037*sin(h*12.566))*fxTau*0.25;
}

fn casework(p:vec3f,t:f32)->vec2f {
    let r=length(p.xy);
    let base=max(r-0.272,abs(p.z)-0.037);
    let rim=length(vec2f(r-0.265,abs(p.z)-0.039))-0.014;
    let edge=length(vec2f(r-0.229,abs(p.z)-0.039))-0.006;
    let q=fxFold(p.xy,16.0);
    let pin=length(vec3f(q.x-0.254,q.y,abs(p.z)-0.047))-0.0087;
    let hub=length(vec2f(r,abs(p.z)-0.049))-0.029;
    let loopPoint=vec2f(p.x,p.y-0.318);
    let ring=length(vec2f(length(loopPoint)-0.042,p.z))-0.0085;
    let seam=length(vec2f(r-0.271,p.z))-0.004;
    let brass=min(seam,min(min(rim,edge),min(ring,hub)));
    let local=fxRotate(-indicator(t))*p.xy;
    let pointer=max(abs(abs(p.z)-0.057)-0.005,abs(local.y)+0.13*abs(local.x-0.078)-0.018);
    var hit=vec2f(brass,1);
    if base<hit.x {hit=vec2f(base,2);}
    if pin<hit.x {hit=vec2f(pin,3);}
    if pointer<hit.x {hit=vec2f(pointer,4);}
    return hit;
}

fn weather(p:vec2f,t:f32)->vec3f {
    let q=fxFold(p,4.0);
    let a=q.z*fxTau*0.25;
    let u=p-fxPolar(a)*0.136;
    let heat=pow(0.5+0.5*cos(a-indicator(t)),8.0);
    var icon=1.0;
    var dye=gold;
    if q.z==0.0 {
        let ray=fxFold(fxRotate(t)*u,9.0);
        let sun=abs(length(u)-0.031);
        icon=min(sun,abs(ray.y)+max(0.0,abs(ray.x-0.048)-0.008));
    } else if q.z==1.0 {
        let local=vec3f(u,0);
        let a0=vec3f(0.026,0.056,0);
        let a1=vec3f(-0.023,-0.001,0);
        let a2=vec3f(0.023,0.001,0);
        let a3=vec3f(-0.026,-0.056,0);
        icon=min(fxRod(local,a0,a1),min(fxRod(local,a1,a2),fxRod(local,a2,a3)));
        dye=vec3f(1,0.34,0.12);
    } else if q.z==2.0 {
        let cloud=min(length(u-vec2f(-0.033,-0.008))-0.023,length(u-vec2f(0.03,-0.01))-0.028);
        let puff=min(cloud,length(u-vec2f(0,0.011))-0.036);
        icon=abs(min(puff,fxBox(vec3f(u.x,u.y+0.021,0),vec3f(0.027,0.015,0.04))));
        dye=blue;
    } else {
        for(var j=-1;j<=1;j++) {
            let k=f32(j);
            let v=u-vec2f(0.031-0.017*abs(k),k*0.031-0.009);
            let curl=length(v-vec2f(0,0.009))-0.009;
            let stroke=max(abs(v.y),max(v.x,-0.047-u.x));
            icon=min(icon,min(abs(curl),stroke));
        }
        dye=vec3f(0.081,0.92,0.71);
    }
    let rim=abs(length(u)-0.071);
    let ticks=fxFold(p,64.0);
    let mark=abs(ticks.y)+max(0.0,abs(ticks.x-0.216)-0.0077);
    return dye*fxGlow(icon,0.0037)*(0.57+0.96*heat)+gold*(0.55*fxGlow(mark,0.0016)
           +fxGlow(rim,0.0016)*(0.24+0.48*heat));
}

fn forecast(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let turn=fxRotate(0.72*sin(t*1.21));
    let lean=fxRotate(0.24+0.11*cos(t*2.44));
    let a=turn*ro.xz;
    let b=turn*rd.xz;
    let o=vec3f(a.x,lean*vec2f(ro.y-0.303-0.019*sin(t*3.31),a.y));
    let d=vec3f(b.x,lean*vec2f(rd.y,b.y));
    var col=fxFloor(ro,rd,vec3f(0.11,0.082,0.099),0.32);
    var depth=9.0;
    let span=boxRange(o,d,vec3f(-0.288,-0.288,-0.084),vec3f(0.288,0.374,0.084));
    var z=span.x;
    for(var i=0;i<97 && z<span.y;i++) {
        let p=o+d*z;
        let hit=casework(p,t);
        if hit.x<0.00039 {
            let e=vec2f(0.00045,-0.00045);
            let n=normalize(e.xyy*casework(p+e.xyy,t).x+e.yyx*casework(p+e.yyx,t).x
                           +e.yxy*casework(p+e.yxy,t).x+e.xxx*casework(p+e.xxx,t).x);
            col=fxBrass(n,d,gold)+gold*0.099;
            if hit.y==2.0 {
                col=fxBrass(n,d,enamel)*0.67+enamel*0.33;
                if abs(p.z)>0.033 {col+=weather(p.xy,t);}
            }
            if hit.y==3.0 {col=fxBrass(n,d,blue)+blue*0.66;}
            if hit.y==4.0 {col=fxBrass(n,d,gold)+gold*0.59;}
            depth=z;
            break;
        }
        z+=hit.x*0.77;
    }
    let angle=indicator(t);
    let start=vec3f(0.214*fxPolar(angle),0.062);
    if dot(start-o,d)<depth+0.014 {col+=gold*fxStar(start-o,d,0.0082);}
    for(var i=0;i<2;i++){
        let side=2.0*f32(i)-1.0;
        let end=vec3f(0.247*fxPolar(angle+side*1.18),0.059);
        var prior=start;
        var dist=1.0;
        for(var j=1;j<=26;j++){
            let h=f32(j)/26.0;
            let n=noise3(vec3f(t*8.47,f32(j),side))-0.5;
            let r=mix(0.214,0.247,h)+sin(h*3.14159)*(0.101+0.059*n);
            let p=vec3f(r*fxPolar(angle+side*1.18*h),0.063+0.061*sin(h*3.14159));
            let s=fxTrail(o,d,prior,p);
            if s.z<depth {dist=min(dist,s.x);}
            prior=p;
        }
        if dot(end-o,d)<depth+0.011 {col+=blue*fxStar(end-o,d,0.0067);}
        col+=blue*fxGlow(dist,0.0041)+vec3f(0.71,0.89,1)*fxGlow(dist,0.00154);
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let r=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(forecast(ro,normalize(rd+r),time)+forecast(ro,normalize(rd-r),time));
}
