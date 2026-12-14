fn oval(p: vec3f, r: vec3f) -> f32 {
    let q=p/r;
    let l=length(q);
    return l*(l-1.0)/max(0.00001,length(q/r));
}

fn nearer(hit: vec2f, d: f32, material: f32) -> vec2f {
    return select(hit,vec2f(d,material),d<hit.x);
}

fn lantern(u: f32, t: f32) -> vec3f {
    let a=vec3f(-0.107,0.102,0);
    let b=vec3f(-0.144,0.43,0.088*sin(2.3*t));
    let c=vec3f(-0.345+0.039*sin(t*3.6),0.157+0.054*sin(2.5*t),0.072*cos(2.9*t));
    return mix(mix(a,b,u),mix(b,c,u),u);
}

fn spine(p: vec3f,t: f32) -> vec3f {
    let u=smoothstep(-0.11,0.37,p.x);
    let shift=0.117*u*sin(3.5*t-11.0*p.x);
    return vec3f(p.x,p.y-0.032*u*cos(2.7*t-9.0*p.x),abs(p.z-shift));
}

fn shape(p: vec3f,t: f32) -> vec2f {
    let q=spine(p,t);
    let base=vec3f(min(0.0,q.x+0.052)*0.87,q.y,q.z*1.20);
    let taper=smoothstep(-0.07,0.23,q.x);
    let lengthCut=q.x-0.256;
    let body=max(length(base)-0.174+0.154*taper,lengthCut);
    let mouth=oval(q-vec3f(-0.214,-0.043,0),vec3f(0.131,0.068,0.16));
    var hit=vec2f(max(body,-mouth),select(1.0,3.0,-mouth>body));
    let eye=length(q-vec3f(-0.146,0.053,0.107))-0.047;
    hit=nearer(hit,eye,2);
    let fluke=vec3f(q.x,q.y,q.z)-vec3f(0.278,0,0);
    let fan=abs(fluke.y)-0.029-(q.x-0.224)*0.78;
    let end=q.x+0.13*q.y*sin(4.2*t)-0.338-0.036*smoothstep(0.0,0.12,abs(fluke.y));
    hit=nearer(hit,max(max(fan,end),max(-fluke.x-0.055,fluke.z-0.011)),4);
    let fin=fxRotate(-0.67-0.21*sin(t*4.3))*vec2f(q.x-0.036,q.z-0.14);
    hit=nearer(hit,oval(vec3f(fin.x,q.y+0.018+0.46*fin.x,fin.y),vec3f(0.131,0.015,0.056)),4);
    let spikes=abs(fract(36.0*q.z)-0.5)*0.028;
    let y=q.y+0.043;
    let root=0.068*sqrt(max(0.0,1.0-q.z*q.z/0.0256));
    let row=length(vec2f(spikes,q.x+0.194+0.30*y-4.20*q.z*q.z));
    let teeth=max(abs(abs(y)-root+0.010)-0.026,row-0.009+0.23*(root-abs(y)));
    hit=nearer(hit,max(max(teeth,q.z-0.081),body+0.002),5);
    let ridge=0.021*abs(sin(73.0*q.x));
    let crest=0.232-0.68*q.x-2.1*(q.x-0.02)*(q.x-0.02);
    let sail=max(max(abs(q.x-0.071)-0.105,q.z-0.009),max(q.y-crest+ridge,0.074-q.y-0.20*q.x));
    hit=nearer(hit,sail,4);
    return hit;
}
fn surfaceNormal(p: vec3f, t: f32) -> vec3f {
    let e=vec2f(0.00047,-0.00047);
    return normalize(e.xyy*shape(p+e.xyy,t).x+e.yyx*shape(p+e.yyx,t).x+
        e.yxy*shape(p+e.yxy,t).x+e.xxx*shape(p+e.xxx,t).x);
}

fn scene(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let yaw=fxRotate(0.46+0.34*sin(time*1.37));
    let pos=ro-fxCenter-vec3f(0,0.044+0.035*sin(2.5*time),0);
    let a=yaw*pos.xz;
    let b=yaw*rd.xz;
    let o=vec3f(a.x,pos.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let mint=vec3f(0.06,0.98,0.81);
    let indigo=vec3f(0.063,0.14,0.39);
    let lamp=lantern(1.0,time);
    let box=boxRange(o,d,vec3f(-0.31,-0.24,-0.36),vec3f(0.43,0.30,0.36));
    var col=studio(rd)+vec3f(0.023,0.070,0.102)*exp(-fxRay(o,d)*2.1);
    var t=box.x;
    var last=9.0;
    for(var i=0;i<125 && t<box.y;i++){
        let p=o+t*d;
        let hit=shape(p,time);
        if hit.x<0.00035 {
            last=t;
            let q=spine(p,time);
            let n=surfaceNormal(p,time);
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let shine=max(0.0,dot(n,normalize(lamp-p)));
            let light=0.31+0.21*n.y+shine*0.42;
            if hit.y==1.0 {
                let cells=fbm3(q*23.0);
                let glow=pow(smoothstep(0.53,0.88,cells),3.0);
                let rib=pow(0.5+0.5*cos(168.0*q.x+5.8*sin(13.0*q.y)),17.0);
                let line=0.012*sin(21.0*q.x)-0.015;
                let dots=fract(22.0*q.x)-0.5;
                let nodes=fxGlow(length(vec2f(dots*0.041,q.y-line)),0.0048)*smoothstep(-0.09,-0.038,q.x);
                col=indigo*light*(cells+0.54)+mint*(0.74*glow+nodes+0.39*shine);
                col+=vec3f(0.32,0.58,0.99)*rib*smoothstep(-0.031,0.034,q.x)*(0.47+0.19*sin(time*3.1));
            } else if hit.y==2.0 {
                let uv=q.xy-vec2f(-0.158,0.053);
                col=vec3f(0.014,0.034,0.086)+mint*fxGlow(length(uv)-0.025,0.0051);
                col+=vec3f(0.91)*fxGlow(length(uv-vec2f(-0.013,0.009)),0.006);
            } else if hit.y==3.0 {
                col=vec3f(0.036,0.007,0.08);
            } else if hit.y==4.0 {
                let strands=pow(0.5+0.5*sin(48.0*atan2(q.y,q.x-0.206)+time*2.0),4.0);
                col=indigo+mint*(0.16+0.63*strands);
            } else {col=vec3f(0.71,0.87,0.99)*(0.69+0.26*shine);}
            col+=mint*rim*0.55;
            break;
        }
        t+=hit.x*0.61;
    }
    var prev=lantern(0.0,time);
    for(var j=1;j<=24;j++){
        let pt=lantern(f32(j)/24.0,time);
        let s=fxTrail(o,d,prev,pt);
        if s.z<last {col+=mint*fxGlow(s.x,0.0026)*0.43;}
        prev=pt;
    }
    if dot(lamp-o,d)<last {
        let r=fxRay(lamp-o,d);
        col+=mint*(1.2*fxGlow(r,0.029)+0.43*exp(-r*9.1))+vec3f(0.71,0.97,0.95)*fxStar(lamp-o,d,0.013);
    }
    for(var j=0;j<36;j++){
        let f=f32(j);
        let u=fract(0.41*time+f*0.618);
        let theta=fxPolar(f*4.35+u*5.0);
        let origin=vec3f(-0.252+0.22*theta.x,-0.221+0.111*theta.y,0.22*cos(f*3.1));
        let delta=mix(origin,lamp,u*u)-o;
        if dot(delta,d)<last {
            let s=fxRay(delta,d);
            col+=mix(vec3f(0.52,0.29,0.92),mint,u)*fxGlow(s,0.0041)*sin(3.14159*u);
        }
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
