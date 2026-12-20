fn hexCell(p: vec2f) -> vec2f {
    let spacing=vec2f(0.124,0.214775);
    let a=p-spacing*round(p/spacing);
    let b=p-spacing*(round(p/spacing-0.5)+0.5);
    return select(a,b,dot(b,b)<dot(a,a));
}

fn hive(p: vec3f,t: f32) -> vec2f {
    let q=p-vec3f(0,0.425+0.018*cos(1.97*t),0);
    var wax=1.0;
    var fill=1.0;
    for(var j=-2;j<=2;j++){
        let f=f32(j);
        let phase=fract(abs(f)*0.5);
        let bound=select(2.0-phase,0.0,abs(j)==2);
        let k=clamp(round(q.x/0.124-phase)+phase,-bound,bound);
        let uv=q.xy-vec2f(0.124*k,0.107387*f);
        let seed=hash21(vec2f(k*7.9,f*3.2));
        let inside=max(abs(uv.x),dot(abs(uv),vec2f(0.5,0.8660254)));
        wax=min(wax,max(abs(inside-0.056)-0.0049,abs(q.z)-0.048)-0.0011);
        let liquid=0.023+0.014*sin(2.46*t+6.28*seed)+0.008*cos(58.0*uv.y+seed*2.13)*cos(54.2*uv.x);
        fill=min(fill,max(inside-0.048,abs(q.z)-liquid)-0.004);
    }
    let radius=length(p.xz);
    let edge=0.259+0.021*sin(6.0*atan2(p.z,p.x)+t*0.61);
    let pool=length(vec2f(max(0.0,radius-edge),p.y-0.027-0.003*sin(radius*83.1-11.0*t)))-0.017;
    var honey=min(pool,fill);
    for(var j=0;j<3;j++){
        let f=f32(j)-1.0;
        let age=fract(t*(0.51+0.082*f)+0.357*f);
        let start=vec3f(f*0.124,0.272-0.11*(1.0-abs(f))+0.018*cos(1.97*t),0.019);
        let stop=start-vec3f(0.0,0.023+0.047*sin(3.14159*age),0.0);
        let syrup=fxRod(p,start,stop)-0.011-0.004*cos(52.0*p.y+6.31*t);
        let radiusD=0.032*smoothstep(0.0,0.39,age);
        let drop=length((p-mix(stop,vec3f(start.x,0.018,0.019),age*age))*vec3f(1.0,0.78,1.0))-radiusD;
        honey=min(honey,min(syrup,drop));
    }
    return select(vec2f(wax,0),vec2f(honey,1),honey<wax);
}

fn syrup(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let spin=fxRotate(0.41*sin(t*0.92));
    let a=spin*ro.xz;
    let b=spin*rd.xz;
    let o=vec3f(a.x,ro.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let gold=vec3f(1.0,0.59,0.06);
    let sweet=vec3f(1.0,0.271,0.029);
    let wax=vec3f(0.97,0.741,0.24);
    var c=fxFloor(ro,rd,gold*0.14,0.303);
    let range=boxRange(o,d,vec3f(-0.35,0,-0.319),vec3f(0.35,0.771,0.319));
    var cut=7.0;
    var depth=range.x;
    for(var i=0;i<105 && depth<range.y;i++){
        let p=o+d*depth;
        let h=hive(p,t);
        if h.x<0.00035 {
            cut=depth;
            let e=vec2f(0.00071,-0.00071);
            let n=normalize(e.xyy*hive(p+e.xyy,t).x+e.yyx*hive(p+e.yyx,t).x
                            +e.yxy*hive(p+e.yxy,t).x+e.xxx*hive(p+e.xxx,t).x);
            let rim=pow(1.0-clamp(-dot(d,n),0.0,1.0),2.2);
            if h.y<0.5 {
                c=wax*(0.32+0.514*max(0.0,dot(n,normalize(vec3f(0.4,0.73,0.49)))))+fxBrass(n,d,gold)*0.41;
            } else {
                let grain=noise3(p*18.0-t*0.47);
                c=fxBrass(n,d,sweet)*0.61+mix(sweet,gold,grain)*(0.26+0.53*rim);
                c+=wax*rim*0.5;
                c+=wax*pow(max(0.0,dot(reflect(d,n),normalize(vec3f(-0.56,0.68,0.58)))),44.0)*0.79;
                if p.y<0.067 {
                    let uv=hexCell(p.xz);
                    let edge=max(abs(uv.x),dot(abs(uv),vec2f(0.5,0.866)));
                    c+=gold*fxGlow(edge-0.053,0.0026)*0.63;
                }
            }
            break;
        }
        depth+=h.x*0.56;
    }
    for(var j=0;j<52;j++) {
        let f=f32(j);
        let a0=fract(t*0.48+f*0.611);
        let seed=hash21(vec2f(f*13.7,2.18));
        let radius=0.19+0.178*seed;
        let side=fxPolar(f*5.853+2.6*a0)*radius;
        let delta=vec3f(side.x,0.036+0.622*a0,side.y)-o;
        if dot(delta,d)>cut {continue;}
        c+=gold*fxStar(delta,d,0.00141+0.00151*seed)*sin(3.14159*a0);
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.226;
    return 0.5*(syrup(ro,normalize(rd+delta),time)+syrup(ro,normalize(rd-delta),time));
}
