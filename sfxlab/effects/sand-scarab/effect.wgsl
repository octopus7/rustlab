
// The beetle walks in an alternating tripod gait. Sand travels downhill at
// the boulder's rolling speed, keeping both characters in the viewing cone.
const pace=0.248;
const radius=0.185;
const sphereCenter=vec3f(-0.176,0.191,0);

fn scarab(point:vec3f,t:f32)->vec2f{
    let step=7.24*t;
    let sway=sin(step)*0.009;
    let side=select(-1.0,1.0,point.z>0);
    let q=point-vec3f(0.196,0.121+0.009*cos(2.0*step),sway);
    let p=vec3f(q.xy,abs(q.z));
    let plate=max(length(vec3f((p.x-0.048)*0.83,p.y,p.z-0.016))-0.102,0.004-p.z);
    let chest=length((p-vec3f(-0.052,-0.007,0))*vec3f(1.18,1.0,0.80))-0.092;
    let skull=length((p-vec3f(-0.115,0.014,0))*vec3f(1.0,0.98,0.69))-0.056;
    var hit=vec2f(min(chest,skull),1.0);
    if plate<hit.x {hit=vec2f(plate,2);}
    let eye=length(p-vec3f(-0.134,0.043,0.067))-0.017;
    if eye<hit.x {hit=vec2f(eye,3);}
    let brow=fxRod(p,vec3f(-0.121,0.061,0.057),vec3f(-0.149,0.042,0.071))-0.007;
    let rim=length(vec2f(length(p.yz*vec2f(1,0.79))-0.086,p.x+0.079))-0.007;
    let claw=fxRod(p,vec3f(-0.138,0.027,0.035),vec3f(-0.202,0.035,0.072))-0.013;
    let hook=fxRod(p,vec3f(-0.202,0.035,0.072),vec3f(-0.217,0.116,0.10))-0.008;
    let crown=fxRod(p,vec3f(-0.081,0.055,0.019),vec3f(-0.117,0.14,0.017))-0.010;
    let tip=fxRod(p,vec3f(-0.117,0.14,0.017),vec3f(-0.151,0.166,0.033))-0.006;
    let metal=min(min(rim,brow),min(min(claw,hook),min(crown,tip)));
    if metal<hit.x {hit=vec2f(metal,4);}
    for(var i=0;i<3;i++){
        let k=f32(i)-1.0;
        let phase=step+3.14159*k+side*1.5708;
        let foot=vec3f(k*0.154+0.041*sin(phase),
            0.001+0.045*max(0.0,-cos(phase))-0.121-0.009*cos(2.0*step),
            0.212+0.032*cos(phase));
        let knee=vec3f(0.124*k+0.025*sin(phase),0.022-0.021*cos(phase),0.16);
        let root=vec3f(0.070*k,-0.03,0.074);
        let thigh=fxRod(p,root,knee)-0.015;
        let shin=fxRod(p,knee,foot)-0.009;
        let pivot=length(p-knee)-0.020;
        if min(thigh,shin)<hit.x {hit=vec2f(min(thigh,shin),1);}
        if pivot<hit.x {hit=vec2f(pivot,4);}
    }
    return hit;
}

fn tablet(n:vec3f,rd:vec3f,t:f32)->vec3f{
    let v=vec3f(fxRotate(-t*pace/radius)*n.xy,n.z);
    let slice=fxFold(v.xy,16.0);
    let edge=abs(v.z);
    let cross=abs(slice.y);
    let seed=hash21(vec2f(slice.z,6.0));
    let palm=max(0.0,abs(edge-0.16)-0.15);
    let line=cross+palm;
    let band=abs(abs(edge-0.39)-0.061);
    let branch=abs(cross-0.12+0.42*abs(edge-(0.13+seed*0.15)));
    let inscription=min(line,branch+2.0*palm);
    let epicenter=length(v.xy);
    let star=abs(cross+0.45*abs(epicenter-0.52)-0.083);
    let carving=min(min(band,inscription),min(star,abs(epicenter-0.24)));
    let grain=noise3(v*75.0);
    let stone=vec3f(0.57,0.305,0.136)*(0.51+0.94*fbm3(v*4.6)+grain*0.17);
    let shadow=max(0.0,dot(n,normalize(vec3f(-0.44,0.83,0.41))));
    var col=stone*(0.46+0.65*shadow);
    let heat=0.36+0.52*pow(0.5+0.5*sin(2.6*t+slice.z),2.0);
    let green=vec3f(0.21,0.89,0.67);
    col*=1.0-0.71*(1.0-smoothstep(0.013,0.034,carving));
    col+=green*fxGlow(carving,0.012)*heat;
    if epicenter<0.21 {col=fxBrass(n,rd,green)+green*0.23;}
    return col;
}

fn desert(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let sand=vec3f(1,0.57,0.19);
    let amber=vec3f(0.91,0.17,0.046);
    let gold=vec3f(1.0,0.71,0.26);
    let plane=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    var color=studio(rd);
    var depth=5.0;
    if plane>0.0 && ro.y>0.0 {
        let q=(ro+rd*plane).xz;
        let uv=q-vec2f(t*pace,0);
        let n=fbm3(vec3f(uv*8,3.5));
        let sandline=0.5+0.5*sin(131.0*uv.x+6.8*n);
        let trail=(1.0-smoothstep(0.032,0.09,abs(uv.y)))*smoothstep(-0.16,-0.12,q.x);
        let spot=exp(-43.0*dot(q-vec2f(0.17,0),q-vec2f(0.17,0)));
        let shade=0.88*exp(-146.0*dot(q-sphereCenter.xz,q-sphereCenter.xz))+0.72*spot;
        let base=sand*(0.17+0.37*n+0.14*noise3(vec3f(uv*230.0,1.0))+0.19*sandline-0.15*trail);
        color=mix(color,base*(1.0-shade),1.0-smoothstep(0.31,0.53,length(q)));
        depth=plane;
    }
    let ball=fxBall(ro-sphereCenter,rd,radius);
    if ball.x<ball.y && ball.x<depth {
        color=tablet(normalize(ro+ball.x*rd-sphereCenter),rd,t);
        depth=ball.x;
    }
    let span=boxRange(ro,rd,vec3f(-0.06,0,-0.296),vec3f(0.432,0.343,0.296));
    var tr=span.x;
    for(var j=0;j<106 && tr<min(span.y,depth);j++){
        let p=ro+rd*tr;
        let sd=scarab(p,t);
        if sd.x<0.00039 {
            let e=vec2f(0.00056,-0.00056);
            let n=normalize(e.xyy*scarab(p+e.xyy,t).x+e.yyx*scarab(p+e.yyx,t).x
                            +e.yxy*scarab(p+e.yxy,t).x+e.xxx*scarab(p+e.xxx,t).x);
            color=fxBrass(n,rd,vec3f(0.29,0.095,0.046));
            if sd.y==2.0 {
                let u=p-vec3f(0.244,0.121+0.009*cos(14.48*t),0.009*sin(7.24*t));
                let rays=abs(fract(42.0*abs(u.z)+0.95*sin(17.0*u.x))-0.5);
                let enamel=mix(amber,gold,0.48+0.37*cos(28.0*u.x));
                color=fxBrass(n,rd,enamel)+0.21*amber+0.22*gold*fxGlow(rays,0.069);
            }
            if sd.y==3.0 {color=vec3f(0.04,0.95,0.73)+0.55*fxBrass(n,rd,gold);}
            if sd.y==4.0 {color=fxBrass(n,rd,gold)+0.13*amber;}
            depth=tr;
            break;
        }
        tr+=0.72*sd.x;
    }
    for(var i=0;i<2;i++){
        let q=fxRotate(select(-0.67,0.61,i==1)+0.23*sin(1.7*t));
        let up=vec3f(0.0,q*vec2f(0,1));
        let wall=fxPlane(ro-sphereCenter,rd,up,0.0);
        if wall>0.0 && wall<depth {
            let r=ro+wall*rd-sphereCenter;
            let a=atan2(dot(r,vec3f(0,q*vec2f(1,0))),r.x);
            let line=abs(length(r)-0.214);
            let sparkle=pow(0.5+0.5*cos(3.0*a-4.67*t),3.0);
            color+=vec3f(0.11,0.97,0.68)*fxGlow(line,0.0021)*sparkle;
        }
    }
    for(var j=0;j<110;j++){
        let k=f32(j);
        let age=fract(t*0.71+k*0.618);
        let start=vec3f(-0.184,0,0);
        let dir=fxPolar(k*1.742+t*0.81);
        let q=start+vec3f(dir.x*0.22+age*0.066,age*(0.46+0.14*hash21(vec2f(k,7.0))),dir.y*0.22);
        let delta=q-ro;
        if dot(delta,rd)>depth {continue;}
        let w=0.0015+0.0017*hash21(vec2f(k,5.1));
        color+=gold*fxGlow(fxRay(delta,rd),w)*sin(age*3.14159);
    }
    return color;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let rot=fxRotate(0.26);
    let origin=vec3f(rot*(ro-vec3f(0,0.108,0)).xy,ro.z);
    let direction=vec3f(rot*rd.xy,rd.z);
    let step=0.24*(dpdx(direction)+dpdy(direction));
    return 0.5*(desert(origin,normalize(direction+step),time)+desert(origin,normalize(direction-step),time));
}
