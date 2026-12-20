const elixir=vec3f(0.99,0.58,0.062);
const teal=vec3f(0.011,0.48,0.42);
const stone=vec3f(0.096,0.052,0.173);
const ivory=vec3f(0.87,0.83,0.63);

fn cruet(p:vec3f,angle:f32)->vec2f {
    let neck=vec3f(0.018,0.433,0.0);
    let local=p-neck;
    let q=vec3f(fxRotate(angle)*local.xy,local.z);
    let r=length(q.xz);
    let v=vec2f(r,q.y);
    let body=(length(vec2f(r,(q.y+0.213)*0.82))-0.112);
    let taper=max(abs(q.y+0.082)-0.068,r-0.024-2.9*q.y*q.y);
    let mouth=length(v-vec2f(0.031,-0.011))-0.012;
    let pipe=max(abs(q.y+0.036)-0.045,abs(r-0.024)-0.006);
    let hollow=max(-q.y-0.084,0.017-r);
    let neckTrim=max(abs(q.y+0.078)-0.008,r-0.052);
    let finish=length(v-vec2f(0.066,-0.316))-0.012;
    let handle=length(vec2f(length(vec2f((q.x-0.066)*1.31,q.y+0.109))-0.078,q.z))-0.009;
    let rim=min(min(min(mouth,pipe),neckTrim),min(finish,handle*0.73));
    let vessel=min(body,max(taper*0.66,hollow));
    var hit=vec2f(vessel,1);
    if rim<hit.x {hit=vec2f(rim,2);}
    let etch=length(v-vec2f(0.109,-0.21))-0.008;
    if etch<hit.x {hit=vec2f(etch,2);}
    let a=p-vec3f(0.08,0,0);
    let oct=fxFold(a.xz,8.0);
    let base=max(abs(a.y-0.038)-0.037,oct.x-0.188+0.43*a.y);
    let plate=max(abs(a.y-0.083)-0.016,oct.x-0.207);
    let lip=max(abs(a.y-0.091)-0.017,abs(oct.x-0.196)-0.006);
    let pedestal=min(base,plate);
    if pedestal<hit.x {hit=vec2f(pedestal,3);}
    if lip<hit.x {hit=vec2f(lip,2);}
    return vec2f(hit.x*0.76,hit.y);
}

fn anoint(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let phase=fract(t/4.1);
    let pour=smoothstep(0.014,0.277,phase)*(1.0-smoothstep(0.62,0.88,phase));
    let angle=1.21+0.92*pour;
    let tilt=fxRotate(0.21*sin(t*1.12));
    let v=tilt*ro.xz;
    let w=tilt*rd.xz;
    let o=vec3f(v.x,ro.y,v.y);
    let d=vec3f(w.x,rd.y,w.y);
    var col=fxFloor(ro,rd,mix(stone,elixir,pour)*0.16,0.285);
    var depth=7.0;
    let range=boxRange(o,d,vec3f(-0.373,-0.004,-0.241),vec3f(0.332,0.699,0.241));
    var k=range.x;
    let source=vec3f(0.018,0.433,0.0);
    let impact=vec3f(0.08,0.105,0);
    let washed=smoothstep(0.30,0.74,phase)*(1.0-smoothstep(0.82,1.0,phase));
    for(var i=0;i<107 && k<range.y;i++){
        let p=o+d*k;
        let hit=cruet(p,angle);
        if hit.x<0.00037 {
            depth=k;
            let e=vec2f(0.00053,-0.00053);
            let n=normalize(e.xyy*cruet(p+e.xyy,angle).x+e.yyx*cruet(p+e.yyx,angle).x
                           +e.yxy*cruet(p+e.yxy,angle).x+e.xxx*cruet(p+e.xxx,angle).x);
            let q=p-source;
            let local=vec3f(fxRotate(angle)*q.xy,q.z);
            let f=fxFold(local.xz,12.0);
            let curve=abs(abs(local.y+0.218)*0.47+abs(f.y)-0.027);
            let edge=abs(abs(local.y+0.216)-0.081);
            col=fxBrass(n,d,teal)+teal*0.19;
            if hit.y>1.5 || curve<0.0026 || edge<0.004 {col=fxBrass(n,d,elixir)+elixir*0.066;}
            if hit.y>2.5 {
                let r=length(p.xz-impact.xz);
                let f=fxFold(p.xz-impact.xz,8.0);
                let h=fbm3(p*39.0);
                let mark=abs(abs(f.x-0.094)*0.36+abs(f.y)-0.024);
                let veins=fxGlow(h-0.55,0.023);
                let burst=(1.0-smoothstep(0.0,0.03,r-washed*0.231))*smoothstep(0.0,0.13,washed);
                col=mix(stone,ivory,burst)*(0.59+0.28*h);
                col+=mix(vec3f(0.68,0.021,0.79),elixir,burst)*veins*0.41;
                if (p.y>0.096 && (mark<0.0025 || abs(r-0.168)<0.003)) || abs(abs(p.y-0.039)-0.019)<0.0026 {col=elixir;}
            }
            break;
        }
        k+=hit.x*0.84;
    }
    for(var j=0;j<6;j++){
        let launch=0.193+0.073*f32(j);
        let age=(phase-launch)/0.144;
        if age>=0.0 && age<1.0 {
            let p=source+vec3f(0.062*age,-0.328*age*(0.11+0.89*age),0.004*sin(f32(j)*1.73));
            let q=vec3f(1,0.77,1);
            let v=normalize(q*d);
            let sphere=fxBall((o-p)*q,v,0.014);
            if sphere.y>sphere.x && sphere.x<depth*length(q*d) {
                let n=normalize((o-p)*q+v*sphere.x);
                col=fxBrass(n,v,elixir)+elixir*0.74;
            }
            if dot(p-o,d)<depth+0.016 {
                col+=elixir*fxStar(p-o,d,0.0058);
                let v=vec3f(0.062,-0.328*(0.11+1.78*age),0);
                let thread=fxTrail(o,d,p,p-v*min(age,0.107));
                col+=elixir*fxGlow(thread.x,0.0039)*(1.0-thread.y);
            }
        }
        let h=(age-1.0)*0.52;
        if h>=0.0 && h<1.0 {
            let floor=fxPlane(o,d,vec3f(0,1,0),0.108);
            if floor>0.0 && floor<depth {
                let p=(o+d*floor-impact).xz;
                col+=elixir*fxGlow(length(p)-h*0.194,0.0032)*(1.0-h);
            }
            for(var m=0;m<11;m++){
                let v=fxPolar(f32(m)*2.4+f32(j));
                let p=impact+vec3f(v.x*0.152*h,0.32*h*(1.0-h),v.y*0.152*h);
                if dot(p-o,d)<depth {
                    col+=elixir*fxGlow(fxRay(p-o,d),0.0027)*(1.0-h);
                }
            }
        }
    }
    for(var j=0;j<31;j++){
        let f=f32(j);
        let h=fract(0.51*t+f*0.618034);
        let v=fxPolar(f*2.37+h*1.63)*(0.13+0.034*fract(f*0.37));
        let p=impact+vec3f(v.x,h*0.17,v.y);
        if dot(p-o,d)<depth {
            col+=mix(vec3f(0.55,0.061,0.87),elixir,washed)*fxGlow(fxRay(p-o,d),0.002)*sin(h*3.14159);
        }
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let v=(dpdx(rd)+dpdy(rd))*0.25;
    return 0.5*(anoint(ro,normalize(rd+v),time)+anoint(ro,normalize(rd-v),time));
}
