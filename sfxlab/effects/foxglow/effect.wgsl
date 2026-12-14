fn oval(p: vec3f, r: vec3f) -> f32 {
    let q=p/r;
    let l=length(q);
    return l*(l-1.0)/max(0.00001,length(q/r));
}

fn nearer(hit: vec2f, d: f32, material: f32) -> vec2f {
    return select(hit,vec2f(d,material),d<hit.x);
}

fn soft(a: f32,b: f32,k: f32) -> f32 {
    let u=max(k-abs(a-b),0.0);
    return min(a,b)-u*u*0.25/k;
}

fn mask(q: vec3f,time: f32) -> vec3f {
    let p=q-vec3f(0,0.107+0.009*sin(time*2.5),0.069);
    let a=fxRotate(0.37*cos(time*2.34))*p.xz;
    let f=fxRotate(-0.10*sin(time*2.1))*vec2f(a.x,p.y);
    return vec3f(abs(f.x),f.y,a.y);
}

fn spirit(u: f32,index: f32,t: f32) -> vec3f {
    let a=t*2.08+2.86*index-4.7*u;
    let flow=0.48+u*0.52;
    let r=0.083+0.191*sin(u*1.80)+0.047*sin(a)*flow;
    let x=index*r + 0.041*sin(a*0.71)*flow;
    let z=-0.055+(0.055*cos(a)-0.064)*u - 0.131*smoothstep(0.0,0.45,u)*(1.0-abs(index));
    let y=-0.174+u*(0.499-0.106*abs(index));
    return vec3f(x,y,z);
}

fn shape(p: vec3f,t: f32) -> vec2f {
    let q=vec3f(abs(p.x),p.yz);
    let h=mask(p,t);
    var fur=oval(q-vec3f(0,-0.094,0.0),vec3f(0.112,0.16,0.116));
    fur=soft(fur,oval(q-vec3f(0.085,-0.188,-0.017),vec3f(0.075,0.093,0.101)),0.037);
    fur=soft(fur,fxRod(q,vec3f(0.052,-0.073,0.066),vec3f(0.048,-0.24,0.094))-0.033,0.021);
    fur=min(fur,oval(q-vec3f(0.046,-0.273,0.123),vec3f(0.039,0.025,0.061)));
    let face=oval(h,vec3f(0.131,0.118,0.116));
    let muzzle=oval(h-vec3f(0,-0.047,0.100),vec3f(0.058,0.044,0.090));
    let cheek=fxRod(h,vec3f(0.066,-0.032,0.055),vec3f(0.165,-0.057,0.016))-0.060+0.57*(h.x-0.066);
    let ear=vec3f(fxRotate(0.34)*(h.xy-vec2f(0.097,0.099)),h.z);
    let triangle=max(max(abs(ear.x)-0.038+ear.y*0.39,abs(ear.z)*1.25-0.034+0.32*ear.y),abs(ear.y)-0.097)-0.003;
    let head=soft(min(face,triangle),min(muzzle,cheek),0.022);
    var hit=vec2f(min(fur,head),1);
    hit=nearer(hit,oval(h-vec3f(0,-0.038,0.182),vec3f(0.025,0.018,0.018)),2);
    let eye=vec3f(fxRotate(-0.37)*(h.xy-vec2f(0.067,0.012)),h.z-0.109+0.48*(h.x-0.067));
    hit=nearer(hit,oval(eye,vec3f(0.033,0.017,0.012)),3);
    let collar=length(vec2f(length(q.xz-vec2f(0,0.033))-0.108,q.y+0.016))-0.013;
    hit=nearer(hit,collar,4);
    let bell=length(q-vec3f(0,-0.052,0.142))-0.029;
    hit=nearer(hit,bell,5);
    for(var i=-1;i<=1;i++){
        let f=f32(i);
        let u=clamp((q.y+0.174)/(0.499-0.106*abs(f)),0.0,1.0);
        let r=(0.034+0.026*smoothstep(0.0,0.22,u)+0.023*sin(3.14*u))*(1.0-smoothstep(0.49,1.02,u));
        let tail=(length(p-spirit(u,f,t))-r)*0.55;
        hit=nearer(hit,tail,6.0+u);
    }
    return hit;
}
fn surfaceNormal(p: vec3f, t: f32) -> vec3f {
    let e=vec2f(0.00047,-0.00047);
    return normalize(e.xyy*shape(p+e.xyy,t).x+e.yyx*shape(p+e.yyx,t).x+
        e.yxy*shape(p+e.yxy,t).x+e.xxx*shape(p+e.xxx,t).x);
}

fn scene(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let o=ro-fxCenter;
    let d=rd;
    let span=boxRange(o,d,vec3f(-0.45,-0.31,-0.44),vec3f(0.45,0.39,0.32));
    let blue=vec3f(0.19,0.85,1.0);
    let gold=vec3f(1.0,0.68,0.25);
    var col=fxFloor(ro,rd,vec3f(0.061,0.20,0.29),0.31);
    let plane=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    if plane>0.0 {
        let floorP=(ro+d*plane).xz;
        let ring=length(floorP);
        let ticks=fxFold(fxRotate(time*0.45)*floorP,20.0).xy;
        let shadow=length(vec2f(abs(floorP.x)-0.048,floorP.y-0.125)*vec2f(1.6,1.0));
        col*=0.12+0.88*smoothstep(0.062,0.277,min(ring,shadow));
        col+=blue*(0.41*fxGlow(ring-0.316,0.0028)+0.52*fxGlow(length(ticks-vec2f(0.333,0.0)),0.003));
    }
    var t=span.x;
    var last=7.0;
    for(var i=0;i<112 && t<span.y;i++){
        let p=o+d*t;
        let hit=shape(p,time);
        if hit.x<0.00037 {
            let n=surfaceNormal(p,time);
            let h=mask(p,time);
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.2);
            let noon=max(0.0,dot(n,normalize(vec3f(-0.52,0.83,0.53))));
            let light=(0.47+0.39*noon+0.10*noise3(p*197.0))*(0.51+0.49*smoothstep(-0.305,-0.258,p.y));
            let red=vec3f(0.78,0.066,0.09);
            last=t;
            col=vec3f(0.91,0.90,0.85)*light;
            if hit.y==1.0 {
                let pattern=abs(1.24*h.x+0.57*abs(h.y-0.056)-0.020);
                if h.z>0.058 && h.y>0.008 { col=mix(col,red*light,1.0-smoothstep(0.003,0.007,pattern)); }
                let cheek=fxRotate(0.15)*(h.xy-vec2f(0.094,-0.026));
                if abs(cheek.x)<0.038 && h.z>0.044 && abs(abs(cheek.y)-0.008)<0.003 {col=red*light;}
                let ear=fxRotate(0.34)*(h.xy-vec2f(0.097,0.099));
                if h.z>0.002 && h.z<0.057 && ear.y>0.001 && abs(ear.x)<0.028-0.35*ear.y {col=red*light;}
            } else if hit.y==2.0 {col=vec3f(0.068,0.029,0.043);}
            else if hit.y==3.0 {
                let gaze=h.xy-vec2f(0.064,0.011);
                col=vec3f(0.023,0.036,0.070)+gold*fxGlow(length(gaze)-0.009,0.0032);
                col+=vec3f(0.91,0.93,1.0)*fxGlow(length(gaze-vec2f(-0.004,0.005)),0.003);
            } else if hit.y==4.0 {col=red*light;}
            else if hit.y==5.0 {col=fxBrass(n,d,gold);}
            else {
                let u=hit.y-6.0;
                let wave=0.018*sin(p.x*101.0)+0.029*cos(p.z*75.0);
                let energy=pow(0.5+0.5*sin(18.0*u-5.1*time),6.0);
                col=mix(vec3f(0.062,0.25,0.56),vec3f(0.82,0.96,0.95),smoothstep(0.52,0.55,u+wave))*light;
                col+=blue*(0.59*energy+0.33)*smoothstep(0.27,0.88,u);
            }
            col+=blue*rim*0.49;
            break;
        }
        t+=hit.x*0.78;
    }
    for(var i=-1;i<=1;i++){
        let f=f32(i);
        let anchor=spirit(1.0,f,time)-o;
        let pos=anchor+vec3f(0.017*cos(4.9*time+f),0.052+0.014*sin(time*4.0+f),0.0);
        if dot(pos,d)<last+0.012 {
            col+=blue*(fxGlow(fxRay(pos,d),0.017)+0.49*fxStar(pos,d,0.008));
            for(var j=0;j<12;j++){
                let k=f32(j);
                let u=fract(time*0.73+k*0.618);
                let v=fxPolar(k*2.7+u*3.4)*(0.019+u*0.046);
                let orb=pos+vec3f(v.x,u*0.092,v.y);
                col+=blue*fxGlow(fxRay(orb,d),0.0019)*(1.0-u);
            }
        }
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
