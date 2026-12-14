fn oval(p: vec3f, r: vec3f) -> f32 {
    let q=p/r;
    let l=length(q);
    return l*(l-1.0)/max(0.00001,length(q/r));
}

fn nearer(hit: vec2f, d: f32, material: f32) -> vec2f {
    return select(hit,vec2f(d,material),d<hit.x);
}

fn rabbit(p:vec3f,t:f32) -> vec3f {
    let leap=pow(max(0.0,sin(3.38*t+0.48)),1.5);
    let a=fxRotate(0.45*sin(t*1.7))*p.xz;
    return vec3f(abs(a.x),p.y+0.071-0.041*leap,a.y);
}

fn ears(q:vec3f,t:f32) -> vec3f {
    let v=fxRotate(0.31+0.21*sin(3.38*t))*(q.xy-vec2f(0.044,0.135));
    return vec3f(v.x,v.y-0.038,q.z-0.017+0.32*v.y);
}

fn shape(p: vec3f,t: f32) -> vec2f {
    let q=rabbit(p,t);
    let head=q-vec3f(0,0.101,0.024);
    let h=ears(q,t);
    var hit=vec2f(oval(q,vec3f(0.068,0.072,0.064)),1.0);
    hit=nearer(hit,oval(head,vec3f(0.083,0.073,0.077)),1.0);
    hit=nearer(hit,oval(h,vec3f(0.022,0.066,0.018)),1.0);
    let paw=q-vec3f(0.041,-0.058,0.026);
    hit=nearer(hit,oval(paw,vec3f(0.032,0.021,0.048)),1.0);
    hit=nearer(hit,length(q-vec3f(0,-0.032,-0.069))-0.034,1.0);
    hit=nearer(hit,fxRod(q,vec3f(0.044,0.023,0.01),vec3f(0.051,0.019+0.011*sin(3.38*t),0.079))-0.019,1.0);
    hit=nearer(hit,oval(head-vec3f(0.040,0.018,0.066),vec3f(0.010,0.015,0.009)),2.0);
    hit=nearer(hit,oval(head-vec3f(0,-0.005,0.077),vec3f(0.010,0.006,0.007)),3.0);

    let r=length(p.xz);
    let y=abs(p.y-0.035);
    let cap=max(r-0.157,abs(y-0.209)-0.018)-0.005;
    let band=length(vec2f(r-0.166,abs(y-0.208)-0.014))-0.008;
    let bezel=length(vec2f(r-0.144,y-0.238))-0.007;
    let poles=fxFold(fxRotate(0.7854)*p.xz,4.0);
    let rib=length(poles.xy-vec2f(0.161+0.048*(1.0-22.0*y*y),0.0))-0.011;
    hit=nearer(hit,min(cap,max(rib*0.8,y-0.20)),4.0);
    hit=nearer(hit,min(bezel,band),5.0);
    let rosette=length(vec2f(r-0.045,y-0.235))-0.014;
    let loopRing=length(vec2f(length(p.xy-vec2f(0,0.308))-0.051,p.z))-0.009;
    hit=nearer(hit,min(rosette,loopRing),5.0);

    let offset=p-vec3f(0.041*sin(2.2*t)*(y-0.19)*8.0,-0.236,0);
    hit=nearer(hit,max(length(offset.xz)-0.029+offset.y*0.19,abs(offset.y)-0.039),6);
    return hit;
}
fn surfaceNormal(p: vec3f, t: f32) -> vec3f {
    let e=vec2f(0.00047,-0.00047);
    return normalize(e.xyy*shape(p+e.xyy,t).x+e.yyx*shape(p+e.yyx,t).x+
        e.yxy*shape(p+e.yxy,t).x+e.xxx*shape(p+e.xxx,t).x);
}

fn scene(ro:vec3f,rd:vec3f,time:f32) -> vec3f {
    let sw=fxRotate(0.11*sin(2.2*time));
    let axis=fxRotate(0.18*sin(1.1*time));
    let e=ro-fxCenter-vec3f(0,0.024+0.026*cos(time*1.73),0);
    let a=axis*e.xz;
    let b=axis*rd.xz;
    let o=vec3f(sw*vec2f(a.x,e.y),a.y);
    let d=vec3f(sw*vec2f(b.x,rd.y),b.y);
    let bounds=boxRange(o,d,vec3f(-0.27,-0.29,-0.27),vec3f(0.27,0.375,0.27));
    var col=fxFloor(ro,rd,vec3f(0.25,0.061,0.017),0.34);
    let gold=vec3f(1.0,0.64,0.17);
    let red=vec3f(0.74,0.067,0.021);
    var t=bounds.x;
    var last=6.0;
    for(var i=0;i<122 && t<bounds.y;i++){
        let p=o+t*d;
        let hit=shape(p,time);
        if hit.x<0.00037 {
            last=t;
            let n=surfaceNormal(p,time);
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let light=0.56+0.39*max(0.0,dot(n,normalize(vec3f(-0.47,0.82,0.54))));
            let q=rabbit(p,time);
            let ear=ears(q,time);
            let h=q-vec3f(0,0.101,0.024);
            if hit.y==1.0 {
                col=vec3f(1.0,0.92,0.81)*(light+0.08*noise3(p*178.0));
                if ear.z>0.003 && ear.z<0.021 && q.y>0.151 && length(ear.xy/vec2f(0.014,0.045))<1.0 {
                    col=vec3f(1.0,0.52,0.48)*light;
                }
                col+=vec3f(1.0,0.38,0.095)*rim;
                if h.z>0.062 && h.x<0.014 {
                    let smile=abs(h.y+0.016+0.006*sin(240.0*h.x));
                    col*=0.37+0.63*smoothstep(0.00045,0.0020,smile);
                }
                col=mix(col,vec3f(0.97,0.44,0.37),0.81*exp(-3400.0*dot(h.xy-vec2f(0.050,-0.009),h.xy-vec2f(0.050,-0.009))));
            } else if hit.y==2.0 {
                col=vec3f(0.14,0.028,0.041)+vec3f(1)*fxGlow(length(h.xy-vec2f(0.043,0.024)),0.0026);
            } else if hit.y==3.0 {col=vec3f(0.96,0.24,0.22);}
            else if hit.y==4.0 {
                col=fxBrass(n,d,red)*0.74+red*light*0.43;
                if abs(p.y-0.035)>0.174 {
                    if abs(n.y)>0.7 {
                        let sun=fxFold(p.xz,12.0).xy;
                        let leaf=abs(length((sun-vec2f(0.091,0))*vec2f(0.42,1.0))-0.015);
                        col+=gold*0.76*fxGlow(leaf,0.0017);
                        col+=gold*0.62*fxGlow(length(p.xz)-0.134,0.0022);
                        col*=0.71+0.27*noise3(p*136.0);
                        let feet=length(q.xz-vec2f(0.041,0.026));
                        if p.y<0.0 {col*=1.0-0.76*exp(-feet*feet*341.0-27.0*abs(q.y+0.078));}
                    }
                    let sector=fxFold(p.xz,32.0);
                    let motif=abs(abs(sector.y)*0.58+abs(abs(p.y-0.035)-0.209)-0.006);
                    col+=gold*fxGlow(motif,0.0013);
                }
            } else if hit.y==5.0 {col=fxBrass(n,d,gold);}
            else {col=red*(0.53+0.52*noise3(p*vec3f(672,1,672)))+gold*fxGlow(p.y+0.212,0.003);}
            break;
        }
        t+=hit.x*0.76;
    }
    let center=vec3f(0,0.041,0)-o;
    col+=vec3f(0.99,0.40,0.093)*exp(-39.0*pow(fxRay(center,d),2.0))*select(0.42,0.11,last<2.4);
    for(var j=0;j<54;j++){
        let k=f32(j);
        let u=fract(time*0.69+0.618*k);
        let s=fxPolar(1.87*k+u*2.4)*(0.117+0.23*u);
        let delta=vec3f(s.x,0.56*u-0.164,s.y)-o;
        if dot(delta,d)<last {
            col+=gold*fxStar(delta,d,0.0014+0.0011*hash21(vec2f(k,1.4)))*sin(u*3.14159);
        }
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
