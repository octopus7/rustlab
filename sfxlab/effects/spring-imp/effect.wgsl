// A compressed coil launches the mask. The return oscillation damps
// towards the next downbeat instead of reversing the launch in mid-air.
fn jump(t:f32)->f32 {
    let u=fract(t*0.39+0.60);
    let onset=smoothstep(0.02,0.21,u);
    let release=1.0-smoothstep(0.61,1.0,u);
    return onset*release*(0.20+0.053*sin((u-0.21)*36.0)*exp(-max(0.0,u-0.21)*4.1));
}

fn boxAndMask(p:vec3f,t:f32)->vec2f {
    let elev=jump(t);
    let h=0.294+elev;
    let y=clamp((p.y-0.142)/(h-0.232),0.0,1.0);
    let tilt=0.13+0.24*sin(5.8*t);
    let arc=0.044*sin(t*5.8)*elev*4.7;
    let center=vec3f(arc,h,0);
    let casing=fxBox(p-vec3f(0,0.087,0),vec3f(0.138,0.073,0.134))-0.009;
    let band=fxBox(vec3f(p.x,abs(p.y-0.087)-0.065,p.z),vec3f(0.152,0.011,0.147))-0.004;
    let socket=max(length(p.xz)-0.091,abs(p.y-0.156)-0.017);
    let rim=length(vec2f(length(p.xz)-0.091,p.y-0.172))-0.009;
    let winding=fxTau*(3.5*y+0.09*t);
    let radial=vec2f(p.x-arc*y,p.z);
    let radius=0.050+0.005*cos(y*fxTau*3.5);
    let pitch=(h-0.232)/3.5;
    let phase=atan2(radial.y,radial.x)-winding;
    let wave=abs(fract(phase/fxTau+0.5)-0.5)*pitch;
    let spring=max(length(vec2f(length(radial)-radius,wave))-0.008,abs(p.y-(0.142+h-0.09)*0.5)-(h-0.232)*0.5);
    let q=vec3f(fxRotate(tilt)*(p-center).xy,p.z);
    let face=length(q*vec3f(0.91,1.06,1.0))-0.114;
    let u=vec3f(abs(q.x),q.y,q.z);
    let slot=length((q-vec3f(0,0.003,0.068))*vec3f(0.81,1.81,1.03))-0.079;
    let eyes=length((u-vec3f(0.043,0.006,0.135))*vec3f(1.22,0.80,1.45))-0.019;
    let edge=length(vec2f(length(q.xy*vec2f(0.81,1.81))-0.078,q.z-0.079))-0.005;
    let jaw=length(vec2f(length(q.xy-vec2f(0,-0.032))-0.032,q.z-0.097))-0.005;
    let smile=max(jaw,q.y+0.044);
    let left=fxRod(u,vec3f(0.010,0.067,0),vec3f(0.092,0.155,0))-0.067+0.28*u.x;
    let right=fxRod(u,vec3f(0.092,0.155,0),vec3f(0.177,0.088,0))-0.062+0.35*u.x;
    let hat=0.72*min(left,right);
    let orb=length(u-vec3f(0.181,0.085,0))-0.024;
    let dark=min(casing,slot*0.55);
    let gold=min(min(min(band,rim),min(socket,orb)),min(min(edge*0.55,spring),face*0.91));
    var hit=select(vec2f(dark,1),vec2f(gold,2),gold<dark);
    if hat<hit.x {hit=vec2f(hat,3);}
    let emit=min(eyes*0.67,smile);
    if emit<hit.x {hit=vec2f(emit,4);}
    return hit;
}

fn shade(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let swivel=fxRotate(-0.29+0.4*sin(1.4*time));
    let ax=swivel*ro.xz;
    let bx=swivel*rd.xz;
    let o=vec3f(ax.x,ro.y,ax.y);
    let d=vec3f(bx.x,rd.y,bx.y);
    let span=boxRange(o,d,vec3f(-0.29,0,-0.19),vec3f(0.29,0.79,0.19));
    var t=span.x;
    var solid=8.0;
    let gold=vec3f(1.0,0.59,0.23);
    let cyan=vec3f(0.08,0.88,0.95);
    var col=fxFloor(ro,rd,vec3f(0.17,0.049,0.018),0.31);
    for(var i=0;i<120 && t<span.y;i++) {
        let p=o+d*t;
        let h=boxAndMask(p,time);
        if h.x<0.00054 {
            let e=vec2f(0.00076,-0.00076);
            let n=normalize(e.xyy*boxAndMask(p+e.xyy,time).x+e.yxy*boxAndMask(p+e.yxy,time).x
                        +e.yyx*boxAndMask(p+e.yyx,time).x+e.xxx*boxAndMask(p+e.xxx,time).x);
            let tint=select(vec3f(0.024,0.11,0.20),gold,h.y==2);
            col=fxBrass(n,d,select(tint,vec3f(0.84,0.045,0.16),h.y==3));
            if h.y==4.0 {col=cyan*(0.54+0.72*abs(dot(n,d)))+0.39*pow(max(n.y,0.0),2.0);}
            if p.y<0.155 && h.y==1 {
                let q=vec2f(select(p.z,p.x,abs(n.z)>0.5),p.y-0.087);
                let tile=abs(fract(q.x*12.0+0.5)-0.5)/12.0;
                let trace=abs(tile+abs(q.y)-0.028);
                col+=gold*fxGlow(trace,0.002)*0.82+cyan*fxGlow(length(vec2f(tile,q.y)),0.006);
            }
            solid=t;
            break;
        }
        t+=max(0.00045,h.x*0.70);
    }
    let jumpHeight=jump(time);
    let hatTilt=fxRotate(-0.13-0.24*sin(5.8*time));
    for(var j=-1;j<=1;j+=2){
        let pin=hatTilt*vec2f(f32(j)*0.181,0.085);
        let head=vec3f(pin+vec2f(0.044*sin(time*5.8)*jumpHeight*4.7,0.294+jumpHeight),0.0)-o;
        if dot(head,d)<solid+0.025 {col+=gold*fxStar(head,d,0.005)*0.66;}
    }
    for(var i=0;i<64;i++) {
        let f=f32(i);
        let s=hash21(vec2f(7.0,f));
        let age=fract(time*0.39+0.734-0.12*s);
        let r=fxPolar(f*2.39996)*((0.44+0.22*s)*age);
        let y=0.178+(1.8+0.89*hash21(vec2f(9.4,f)))*age-3.2*age*age;
        if y<0.013 {continue;}
        let q=vec3f(r.x,y,r.y)-o;
        if dot(q,d)>solid {continue;}
        let direction=fxPolar(time*7.3+f*0.61);
        let rod=fxTrail(o,d,o+q,o+q+vec3f(direction.x,direction.y,cos(f))*0.013);
        let hue=select(select(gold,cyan,s>0.33),vec3f(0.98,0.056,0.18),s>0.66);
        col+=hue*fxGlow(rod.x,0.0036)*smoothstep(0.0,0.15,y)*(1.0-smoothstep(0.54,0.78,age));
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
