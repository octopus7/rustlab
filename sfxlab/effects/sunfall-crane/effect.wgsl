fn oval(p: vec3f, r: vec3f) -> f32 {
    let q=p/r;
    let l=length(q);
    return l*(l-1.0)/max(0.00001,length(q/r));
}

fn nearer(hit: vec2f, d: f32, material: f32) -> vec2f {
    return select(hit,vec2f(d,material),d<hit.x);
}

// Lift the inner and outer sections independently. The second angle lags
// the shoulder and the long feathers flex under the downstroke.
fn pinion(p: vec3f,t: f32) -> vec3f {
    let a=0.26+0.61*sin(t*3.48+0.85);
    let b=0.15+0.67*sin(t*3.48-0.01);
    let j=fxRotate(-a)*vec2f(abs(p.x)-0.038,p.y-0.028);
    let tip=fxRotate(-b)*(vec2f(abs(p.x)-0.038,p.y-0.028)-fxPolar(a)*0.16);
    let side=select(vec2f(tip.x+0.16,tip.y),j,j.x+tip.x<=0.16);
    let sway=(0.025+0.064*side.x)*sin(3.48*t+7.0*p.z);
    return vec3f(side.x,side.y+sway*max(-p.z,0.0)*2.8,p.z);
}

fn anatomy(t: f32) -> vec3f {
    return vec3f(0,0.139+0.012*cos(3.48*t-0.7),0.261);
}

fn shape(p: vec3f,t: f32) -> vec2f {
    let q=vec3f(abs(p.x),p.yz);
    let h=q-anatomy(t);
    let body=oval(q,vec3f(0.075,0.072,0.175));
    var hit=vec2f(body,1);
    let neck=fxRod(q,vec3f(0,0.014,0.085),vec3f(0,0.077,0.166))-0.033;
    let arch=fxRod(q,vec3f(0,0.077,0.166),anatomy(t))-0.026;
    hit=nearer(hit,min(neck,arch),2);
    hit=nearer(hit,oval(h,vec3f(0.041,0.041,0.061)),3);
    hit=nearer(hit,oval(h-vec3f(0,0.035,0),vec3f(0.024,0.011,0.032)),4);
    hit=nearer(hit,length(h-vec3f(0.034,0.007,0.028))-0.0095,5);
    let bill=max(abs(h.z-0.105)-0.069,length(vec2f(h.x,h.y+0.009+0.16*h.z))-0.024+h.z*0.138);
    hit=nearer(hit,bill,6);

    let w=pinion(q,t);
    let x=clamp(w.x/0.36,0.0,1.0);
    let back=-0.205+0.106*x;
    let fore=0.102-0.16*x*x;
    let edge=abs(fract(31.0*(w.x+0.23*w.z))-0.5);
    let curl=smoothstep(-0.07,-0.01,-w.z);
    let top=(abs(w.y+0.009*sin(18.0*w.z))-0.015+0.010*x)+edge*edge*0.018*curl;
    let flight=max(max(-w.x-0.025,w.x-0.362),max(top,max(w.z-fore,back-w.z+0.042*edge)));
    hit=nearer(hit,flight*0.60,7);

    let rump=vec3f(q.x,q.y-0.038-q.z*0.23,q.z+0.149);
    hit=nearer(hit,oval(rump,vec3f(0.068,0.028,0.115)),2);
    let toe=vec3f(0.042,-0.079,-0.363);
    let leg=fxRod(q,vec3f(0.034,-0.029,-0.092),toe)-0.007;
    let foot=fxRod(q,toe,toe+vec3f(0.014,-0.018,-0.049))-0.0042;
    hit=nearer(hit,min(leg,foot),6);
    return hit;
}
fn surfaceNormal(p: vec3f, t: f32) -> vec3f {
    let e=vec2f(0.00047,-0.00047);
    return normalize(e.xyy*shape(p+e.xyy,t).x+e.yyx*shape(p+e.yyx,t).x+
        e.yxy*shape(p+e.yxy,t).x+e.xxx*shape(p+e.xxx,t).x);
}

fn scene(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let shift=vec3f(0.018*sin(time),0.301+0.039*cos(3.48*time+0.45),0);
    let turn=fxRotate(-0.70+0.19*cos(time*0.72));
    let bank=fxRotate(-0.48-0.22*sin(time*1.29));
    let a=turn*(ro-shift).xz;
    let b=turn*rd.xz;
    let o=vec3f(bank*vec2f(a.x,ro.y-shift.y),a.y);
    let d=vec3f(bank*vec2f(b.x,rd.y),b.y);
    let span=boxRange(o,d,vec3f(-0.44,-0.31,-0.43),vec3f(0.44,0.39,0.46));
    var t=span.x;
    var last=10.0;
    let gold=vec3f(1.0,0.52,0.108);
    var col=studio(rd)+vec3f(0.20,0.066,0.033)*exp(-17.0*pow(fxRay(ro-shift,rd),2.0));
    for(var i=0;i<125 && t<span.y;i++){
        let p=o+d*t;
        let hit=shape(p,time);
        if hit.x<0.00039 {
            let n=surfaceNormal(p,time);
            let ink=vec3f(0.044,0.034,0.086);
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let light=0.54+0.42*max(0.0,dot(n,normalize(vec3f(-0.3,0.9,0.57))))+0.072*noise3(p*197.0);
            let ivory=vec3f(1.0,0.95,0.85);
            col=ivory*light;
            last=t;
            if hit.y==7.0 {
                let w=pinion(p,time);
                let quill=abs(fract(31.0*(w.x+0.23*w.z))-0.5);
                let bnd=w.z+0.103-0.056*quill-0.084*w.x;
                let feather=mix(ink,ivory,smoothstep(-0.002,0.002,bnd));
                col=feather*light*(0.74+0.21*cos(quill*4.0));
                col+=gold*(0.66*fxGlow(bnd,0.0022)+0.68*fxGlow(quill,0.048));
            } else if hit.y==2.0 || hit.y==3.0 {
                let mask=p.y-p.z*0.57+0.008;
                col=mix(ink,ivory,smoothstep(-0.002,0.002,mask))*light;
                if p.z<0.0 {col=ink+vec3f(0.27)*pow(cos(p.x*117.0),2.0);}
            } else if hit.y==4.0 {
                col=vec3f(1.0,0.07,0.035)*light;
            } else if hit.y==5.0 {
                col=gold*1.18*(0.76+0.47*rim);
            } else if hit.y==6.0 {
                col=fxBrass(n,d,gold)*select(0.47,1.0,p.z>0.05);
            }
            col+=gold*rim*0.50;
            if hit.y==1.0 {
                let plume=pow(0.5+0.5*cos(42.0*atan2(p.y,p.x)+28.0*p.z),5.0);
                col*=0.96+0.065*plume;
            }
            break;
        }
        t+=0.70*hit.x;
    }
    let center=ro-vec3f(0,0.36,-0.082);
    let halo=fxPlane(center,rd,vec3f(0,0,1),-0.126);
    if halo>0 && halo<last {
        let uv=(center+halo*rd).xy;
        let r=length(uv);
        let a0=atan2(uv.y,uv.x)+0.37*time;
        col+=gold*(0.69*fxGlow(r-0.282,0.0026)+0.46*fxGlow(r-0.298,0.0017)*(0.5+0.46*cos(21.0*a0)));
        col+=vec3f(0.48,0.090,0.023)*(1.0-smoothstep(0.262,0.282,r))*(0.65+0.31*cos(r*38.0+time));
    }
    for(var i=0;i<62;i++){
        let k=f32(i);
        let life=fract(0.47*time+0.618*k+0.07*hash21(vec2f(k,2.6)));
        let q=fxPolar(k*2.4+0.21*life)*(0.14+0.21*hash21(vec2f(k,3)));
        let delta=vec3f(q.x+life*0.13,0.67-life*0.63,q.y)-ro;
        if dot(delta,rd)<last {
            col+=gold*fxGlow(fxRay(delta,rd),0.0024)*sin(3.14159*life);
        }
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
