// A living score unrolls while an azure quill writes a phrase on the vellum.
fn vellum(x: f32, t: f32) -> f32 {
    return 0.025*cos(12.0*x+1.53*t)+0.012*sin(23.0*x-2.11*t);
}
fn staffPos(x: f32) -> f32 {
    return 0.046*sin(26.0*x+1.7)+0.021*cos(11.0*x);
}
fn nib(span: f32, t: f32) -> vec3f {
    let x=(span-0.081)*(-cos(1.43*t));
    return vec3f(x,staffPos(x),vellum(x,t)+0.009);
}
fn manuscript(p: vec3f, t: f32, span: f32) -> vec2f {
    let r=length(vec2f(abs(p.x)-span,p.z-vellum(sign(p.x)*span,t)+0.027));
    let roll=max(abs(p.y)-0.188,r-0.038);
    let sheet=0.82*max(abs(p.z-vellum(p.x,t))-0.005,max(abs(p.x)-span,abs(p.y)-0.172));
    var h=vec2f(min(roll,sheet),1);
    let cap=max(r-0.042,abs(abs(p.y)-0.187)-0.012);
    let rod=max(r-0.015,abs(p.y)-0.221);
    let knob=length(vec2f(r,abs(p.y)-0.223))-0.024;
    if min(rod,cap)<h.x {h=vec2f(min(rod,cap),2);}
    if knob<h.x {h=vec2f(knob,3);}
    let v=p-nib(span,t);
    let xy=fxRotate(0.45+0.17*sin(t*3.5))*v.xy;
    let q=vec3f(xy.x,fxRotate(-0.54-0.13*cos(4.7*t))*vec2f(xy.y,v.z));
    let stem=fxRod(q,vec3f(0),vec3f(0.015,0.282,0))-0.0054;
    let ferrule=length(vec2f(length(q.xz)-0.006,q.y-0.057))-0.005;
    if min(stem,ferrule)<h.x {h=vec2f(min(stem,ferrule),2);}
    let f=(q.y-0.072)/0.236;
    let width=0.047*pow(max(0.0,sin(3.14159*clamp(f,0.0,1.0))),0.82);
    let u=q.x-0.022*f*f;
    let vane=0.68*max(max(abs(u)-width,abs(q.z-0.38*abs(u))-0.003),max(0.072-q.y,q.y-0.308));
    if vane<h.x {h=vec2f(vane,4);}
    return h;
}

fn score(xy: vec2f, span: f32, t: f32) -> vec3f {
    let e=vec2f(span-0.035,0.153)-abs(xy);
    let border=min(e.x,e.y);
    let brown=vec3f(0.34,0.102,0.029);
    let blue=vec3f(0.016,0.082,0.201);
    let gold=vec3f(0.88,0.39,0.044);
    var ink=vec3f(1.0,0.828,0.533)*(0.89+0.11*noise3(vec3f(xy*213.0,1.6)));
    let glyph=abs(length(e-vec2f(0.016))-0.018)-0.003;
    ink=mix(ink,brown,1.0-smoothstep(-0.001,0.001,min(abs(border)-0.002,glyph)));
    ink=mix(ink,gold,1.0-smoothstep(0.001,0.003,abs(border-0.008)));
    if e.x<0.014 || e.y<0.014 {return ink;}
    let staff=abs(xy.y-0.028*clamp(round(xy.y/0.028),-2.0,2.0));
    ink=mix(ink,brown,1.0-smoothstep(0.0003,0.0021,staff));
    let idx=round(xy.x/0.057);
    let x=idx*0.057;
    let v=xy-vec2f(x,staffPos(x));
    let reveal=(1.0-smoothstep(-0.004,0.009,x-nib(span,t).x))*(1.0-smoothstep(span-0.089,span-0.078,abs(x)));
    let s=select(1.0,-1.0,staffPos(x)>0.0);
    let q=vec2f(v.x,v.y*s);
    let head=length((fxRotate(-0.37)*q)*vec2f(0.72,1.0))-0.0117;
    let stem=max(abs(q.x-0.012)-0.0025,abs(q.y-0.035)-0.034);
    let flag=fxRod(vec3f(q,0),vec3f(0.012,0.069,0),vec3f(0.028,0.049,0))-0.0036;
    let note=min(head,min(stem,flag));
    ink=mix(ink,blue,reveal*(1.0-smoothstep(-0.001,0.001,note)));
    return ink;
}

fn writeMusic(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let angle=fxRotate(0.58*sin(time*1.42+0.69));
    let lean=fxRotate(0.14+0.13*cos(1.12*time));
    let p=ro-fxCenter-vec3f(0,0.024*cos(2.4*time),0);
    let a=vec3f(angle*p.xz,p.y).xzy;
    let b=vec3f(angle*rd.xz,rd.y).xzy;
    let o=vec3f(a.x,lean*a.yz);
    let d=vec3f(b.x,lean*b.yz);
    let span=0.241+0.063*sin(1.84*time-2.2);
    let tip=nib(span,time);
    let sky=vec3f(0.073,0.52,1.0);
    let gold=vec3f(1.0,0.589,0.124);
    var rgb=fxFloor(ro,rd,gold*0.136,0.362);
    let box=boxRange(o,d,vec3f(-0.36,-0.249,-0.116),vec3f(0.434,0.377,0.276));
    var z=box.x;
    var depth=10.0;
    for(var i=0;i<104 && z<box.y;i++){
        let q=o+z*d;
        let h=manuscript(q,time,span);
        if h.x<0.00037 {
            let e=vec2f(0.00044,-0.00044);
            let n=normalize(e.xxx*manuscript(q+e.xxx,time,span).x+e.xyy*manuscript(q+e.xyy,time,span).x+
                e.yyx*manuscript(q+e.yyx,time,span).x+e.yxy*manuscript(q+e.yxy,time,span).x);
            let lit=0.706+0.294*dot(n,normalize(vec3f(-0.48,0.77,0.44)));
            rgb=score(q.xy,span,time)*lit;
            if h.y==2.0 {rgb=fxBrass(n,d,gold);}
            if h.y==3.0 {rgb=fxBrass(n,d,sky);}
            if h.y==4.0 {
                let v=q-tip;
                let xy=fxRotate(0.45+0.17*sin(time*3.5))*v.xy;
                let w=vec3f(xy.x,fxRotate(-0.54-0.13*cos(4.7*time))*vec2f(xy.y,v.z));
                let feather=0.83+0.17*sin(579.0*(w.y-1.23*abs(w.x)));
                rgb=mix(vec3f(0.019,0.12,0.35),sky*1.56,smoothstep(0.0,0.050,abs(w.x)))*lit*feather;
                if w.y>0.266 {rgb+=gold*0.49;}
            }
            depth=z;
            break;
        }
        z+=h.x*0.96;
    }
    if dot(tip-o,d)<depth+0.023 {rgb+=sky*1.13*fxStar(tip-o,d,0.010);}
    for(var i=0;i<45;i++){
        let k=f32(i);
        let q=fract(0.83*time+k*0.61803);
        let age=time-q/0.83;
        let point=nib(0.241+0.063*sin(1.84*age-2.2),age)+
            vec3f(0.041*sin(k*4.7),0.299*q,0.062+0.07*cos(k))*sqrt(q);
        if dot(point-o,d)<depth {rgb+=mix(sky,gold,q)*1.3*(1.0-q)*fxStar(point-o,d,0.0038);}
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(writeMusic(ro,normalize(rd+0.23*(du+dv)),time)
             + writeMusic(ro,normalize(rd-0.23*(du+dv)),time));
}
