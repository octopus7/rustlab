fn oct(p:vec2f)->f32 {
    let q=abs(p);
    return max(max(q.x,q.y),0.70710678*(q.x+q.y));
}
fn tower(p:vec3f,h:f32,r:f32,t:f32)->vec2f {
    let rad=oct(p.xz);
    let body=max(rad-r,p.y-h);
    let roof=max(0.876*(rad-1.24*r+0.471*(p.y-h)),h-0.042-p.y);
    let cornice=max(abs(p.y-h+0.082)-0.105,rad-1.181*r);
    let belt=max(abs(p.y-0.663*h)-0.057,rad-r-0.064);
    var m=vec2f(body,1.0);
    let q=fxFold(p.xz,8.0);
    let wy=p.y-h+0.649;
    let window=max(abs(q.y)-0.189*r,abs(wy)+abs(q.y)-0.317);
    if(window<0.042){m.y=select(3.0,4.0+0.34*cos(t*3.2+q.z),window<0.0 && abs(wy)>0.017);}
    if(roof<m.x){m=vec2f(roof,2.0);}
    if(min(cornice,belt)<m.x){m=vec2f(min(cornice,belt),3.0);}
    let cap=length(p-vec3f(0,h+2.54*r,0))-0.11;
    if(cap<m.x){m=vec2f(cap,3.0);}
    return m;
}
fn keep(p:vec3f,t:f32)->vec2f {
    let x=abs(p.x);
    let gate=max(length(vec2f(p.x,max(p.y-1.39,0.0)))-0.515,1.02-p.z);
    let wall=fxBox(p-vec3f(0,1.33,0),vec3f(1.84,1.02,1.45));
    let trim=fxBox(p-vec3f(0,2.33,0),vec3f(1.91,0.122,1.51));
    let merlon=fxBox(vec3f(abs(fract(2.14*p.x+0.5)-0.5)/2.14,p.y-2.54,abs(p.z)-1.346),vec3f(0.121,0.241,0.149));
    var m=vec2f(max(wall,-gate),select(1.0,4.0,gate> -0.026 && p.z<1.427 && x<0.54 && p.y<1.935));
    if(trim<m.x){m=vec2f(trim,3.0);}
    if(merlon<m.x && x<1.75){m=vec2f(merlon,1.0);}
    let arch=max(abs(length(vec2f(p.x,max(p.y-1.393,0.0)))-0.573)-0.078,abs(p.z-1.454)-0.066);
    if(arch<m.x){m=vec2f(arch,3.0);}
    let steeple=tower(p+vec3f(0,0,0.43),4.929+0.36*sin(t*1.61),0.732,t);
    let corners=tower(vec3f(x-1.771,p.y,abs(p.z)-1.27),3.25+0.311*sin(t*1.61+p.z),0.489,t+1.32);
    let wings=tower(vec3f(x-1.137,p.y,p.z+0.181),3.97+0.38*sin(t*1.61+1.61),0.413,t+2.63);
    if(steeple.x<m.x){m=steeple;}
    if(corners.x<m.x){m=corners;}
    if(wings.x<m.x){m=wings;}
    let podium=max(max(oct(p.xz)-2.891,abs(p.y-0.268)-0.266),-max(x-0.818,1.524-p.z));
    if(podium<m.x){m=vec2f(podium,1.0);}
    for(var i=0;i<7;i++){
        let k=f32(i);
        let stair=fxBox(p-vec3f(0,0.296-0.042*k,1.632+0.27*k),vec3f(0.811,0.297-0.042*k,0.138));
        if(stair<m.x){m=vec2f(stair,5.0);}
    }
    return m;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let a=-0.347+0.122*sin(time*0.47);
    let xz=fxRotate(a)*ro.xz;
    let dir=fxRotate(a)*rd.xz;
    let o=vec3f(xz.x,ro.y,xz.y)*10.71;
    let d=vec3f(dir.x,rd.y,dir.y);
    var col=fxFloor(o,d,vec3f(0.111,0.333,0.614),2.91);
    if(d.y< -0.0001){
        let q=o.xz-d.xz*o.y/d.y;
        let r=length(q);
        let crack=exp(-31.0*abs(fbm(q*2.4)-0.474));
        col+=vec3f(0.391,0.737,0.958)*crack*(1.0-smoothstep(2.51,4.26,r));
    }
    let b=boxRange(o,d,vec3f(-3.13,0,-3.13),vec3f(3.13,7.437,3.52));
    var s=b.x;
    var end=100.0;
    for(var i=0;i<135 && s<b.y;i++){
        let p=o+s*d;
        let h=keep(p,time);
        if(h.x<0.0023){
            end=s;
            let e=vec2f(0.005,-0.005);
            let n=normalize(e.xyy*keep(p+e.xyy,time).x+e.yxy*keep(p+e.yxy,time).x+
                e.yyx*keep(p+e.yyx,time).x+e.xxx*keep(p+e.xxx,time).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.62,0.811,0.41))));
            let rim=pow(clamp(1.0+dot(n,d),0.0,1.0),2.1);
            let frost=fbm3(p*vec3f(5.31,2.17,4.83));
            if(h.y<2.5){
                let ice=mix(vec3f(0.051,0.231,0.491),vec3f(0.519,0.874,1.0),0.17+0.43*light+0.342*frost);
                let slate=mix(vec3f(0.08,0.044,0.261),vec3f(0.144,0.41,0.743),light);
                let veil=pow(0.5+0.5*cos(3.72*p.y-3.19*time),12.0);
                col=select(ice,slate,h.y>1.5)+vec3f(0.49,0.847,1.0)*(rim*0.8+0.26*veil);
            } else if(h.y<3.5){col=fxBrass(n,d,vec3f(1.0,0.663,0.274));}
            else if(h.y<4.5){col=vec3f(1.0,0.764,0.327)*(h.y-2.91);}
            else {col=vec3f(0.279,0.517,0.711)*(0.61+light);}
            break;
        }
        s+=0.68*h.x;
    }
    for(var i=0;i<159;i++){
        let k=f32(i);
        let u=fract(time*(0.149+0.087*hash21(vec2f(k,44.21)))+0.618034*k);
        let q=fxPolar(4.93*k+time*0.52)*(1.21+2.78*hash21(vec2f(14.6,k)));
        let delta=vec3f(q.x,6.94*(1.0-u),q.y)-o;
        let r=fxRay(delta,d);
        if(r<0.53 && dot(delta,d)<end){
            let mote=select(fxGlow(r,0.021),fxStar(delta,d,0.027),i%14==0);
            col+=vec3f(0.672,0.874,1.0)*mote*sin(3.14159*u);
        }
    }
    for(var j=0;j<3;j++){
        let theta=2.094395*f32(j)+time*0.791;
        var last=vec3f(0);
        var trail=vec2f(20,0);
        for(var i=0;i<=24;i++){
            let u=f32(i)/24.0;
            let xz=fxPolar(theta-3.091*u)*(3.43-1.96*u);
            let p=vec3f(xz.x,0.21+5.61*u,xz.y);
            let m=fxTrail(o,d,last,p);
            if(i>0 && m.x<trail.x && m.z<end){trail=vec2f(m.x,u);}
            last=p;
        }
        let speed=pow(0.5+0.5*cos(13.74*trail.y-6.214*time),3.0);
        col+=vec3f(0.418,0.781,1.0)*fxGlow(trail.x,0.018)*(0.264+0.74*speed)*sin(3.14159*trail.y);
    }
    let crown=vec3f(0,6.788+0.36*sin(time*1.61),-0.43);
    col+=vec3f(1,0.81,0.42)*fxStar(crown-o,d,0.058);
    return col;
}
