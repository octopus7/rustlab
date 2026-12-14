fn oval(p: vec3f, r: vec3f) -> f32 {
    let q=p/r;
    let l=length(q);
    return l*(l-1.0)/max(0.00001,length(q/r));
}

fn nearer(hit: vec2f, d: f32, material: f32) -> vec2f {
    return select(hit,vec2f(d,material),d<hit.x);
}

fn valve(p:vec3f,s:f32)->vec2f {
    let q=vec3f(p.x,p.y*s,p.z-0.215);
    let fan=atan2(p.x,p.z+0.053);
    let ridges=cos(fan*32.0);
    let wave=0.008*pow(0.5+0.5*ridges,2);
    let r=vec3f(0.317,0.113,0.244);
    let d=oval(q,r)-wave;
    let inner=oval(q+vec3f(0,0.033,0),r-vec3f(0.022,0.006,0.024));
    let shell=max(max(d,-inner),-q.y);
    var hit=vec2f(shell,1.);
    if -inner>max(d,-q.y) {hit.y=2.;}
    let uv=vec2f(0.317,0.244);
    let arc=atan2(q.x/uv.x,q.z/uv.y);
    let u=round(arc/0.212);
    let along=fxPolar(u*0.212);
    let place=uv*along.yx*0.925;
    let tooth=q-vec3f(place.x,0,place.y);
    let taper=length(tooth.xz)-0.015-0.229*tooth.y;
    let clip=abs(tooth.y+0.023)-0.029+0.009*cos(u*4.8);
    if abs(u)<=8 {hit=nearer(hit,max(taper,clip),3);}
    return hit;
}

fn openAngle(t:f32)->f32 {
    return 0.936+0.348*sin(t*2.61+2.28);
}

fn shape(p:vec3f,t:f32)->vec2f {
    let lower=vec3f(p.x,fxRotate(-0.135)*p.yz);
    let upper=vec3f(p.x,fxRotate(openAngle(t))*p.yz);
    var h=valve(lower,-1);
    let top=valve(upper,1);
    h=nearer(h,top.x,top.y);
    let bed=oval(lower-vec3f(0,0.014,0.191),vec3f(0.283,0.063,0.187));
    h=nearer(h,bed,4);
    let fold=vec3f(abs(upper.x),upper.yz);
    let eye=fold-vec3f(0.124,-0.016,0.227);
    let brow=fxRotate(0.31)*(eye.xz-vec2f(-0.006,0.017));
    h=nearer(h,oval(eye,vec3f(0.078,0.047,0.069)),4);
    h=nearer(h,oval(vec3f(brow,eye.y+0.037),vec3f(0.057,0.036,0.028)),5);
    h=nearer(h,oval(vec3f(brow-vec2f(0.005*sin(4.1*t),0.008),eye.y+0.061),vec3f(0.008,0.023,0.008)),6);
    return h;
}
fn surfaceNormal(p: vec3f, t: f32) -> vec3f {
    let e=vec2f(0.00047,-0.00047);
    return normalize(e.xyy*shape(p+e.xyy,t).x+e.yyx*shape(p+e.yyx,t).x+
        e.yxy*shape(p+e.yxy,t).x+e.xxx*shape(p+e.xxx,t).x);
}

fn scene(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let yaw=fxRotate(-0.25+0.25*sin(time*1.32));
    let a=yaw*ro.xz;
    let b=yaw*rd.xz;
    let o=vec3f(a.x,ro.y-0.207-0.026*cos(time*1.61),a.y+0.142);
    let d=vec3f(b.x,rd.y,b.y);
    let span=boxRange(o,d,vec3f(-0.349,-0.236,-0.139),vec3f(0.349,0.512,0.519));
    let cyan=vec3f(0.084,0.87,1.);
    let rose=vec3f(1.12,0.106,0.47);
    let ivory=vec3f(1.03,0.926,0.783);
    let pearl=vec3f(0,0.051+0.076*openAngle(time),0.337);
    let gem=fxBall(o-pearl,d,0.077);
    let sun=normalize(vec3f(-0.41,0.85,0.64));
    var dep=10.;
    var col=fxFloor(ro,rd,vec3f(0.078,0.051,0.224),0.376);
    if gem.x<gem.y {
        dep=gem.x;
        let n=normalize(o+d*dep-pearl);
        let sky=0.5+0.5*sin(4.81*n.y+1.76*n.x+time*3.11);
        col=mix(rose,cyan,sky)*0.71+fxBrass(n,d,vec3f(0.62,0.63,0.81))*0.64+0.095*ivory;
    }
    var depth=span.x;
    for(var i=0;i<155 && depth<min(dep,span.y);i++) {
        let p=o+d*depth;
        let surf=shape(p,time);
        if surf.x<0.00046 {
            let n=surfaceNormal(p,time);
            let shade=0.71+0.36*dot(n,sun);
            let rim=pow(1.-clamp(-dot(n,d),0.,1.),2.1);
            let light=fxGlow(length(pearl-p),0.127);
            let color=mix(vec3f(0.24,0.094,0.51),vec3f(0.044,0.47,0.53),0.51+0.48*sin(length(p)*47.0+0.46));
            col=fxBrass(n,d,color)*0.69+color*shade+rose*(0.48*rim);
            if surf.y==2 {
                let iridescence=sin(116.0*length(p)+1.63*noise3(p*51.0));
                col=vec3f(0.41,0.113,0.32)*shade+ivory*rim*0.31+rose*0.07*iridescence;
            }
            if surf.y==3 {col=ivory*shade+0.16*rose*rim;}
            if surf.y==4 {
                let wave=length(p-pearl);
                let ripple=pow(0.51+0.49*sin(wave*142.0-4.13*time),5.0);
                col=vec3f(0.156,0.064,0.207)*shade+0.26*rose*rim;
                col+=cyan*ripple*0.22*exp(-3.1*wave);
                col+=vec3f(0.16,0.08,0.17)*noise3(p*132.0);
            }
            if surf.y==5 {col=vec3f(1.2,0.61,0.065)*shade;}
            if surf.y==6 {col=vec3f(0.051,0.024,0.082);}
            if surf.y>=5.0 {col+=ivory*pow(max(dot(reflect(d,n),sun),0.),14.);}
            col+=cyan*0.42*light;
            dep=depth;
            break;
        }
        depth+=max(surf.x*0.57,0.00035);
    }
    if dot(pearl-o,d)<dep+0.08 {col+=cyan*fxGlow(fxRay(pearl-o,d),0.061)*0.23;}
    for(var j=0;j<33;j++){
        let f=f32(j);
        let u=fract(time*0.313+0.6831*f);
        let side=select(-1.,1.,j%2==1);
        let bubble=vec3f(side*(0.294+0.099*sin(f*7.14+u*3.1)),0.673*u-0.158,0.173+0.205*cos(f*2.17));
        let radius=0.011+0.016*fract(f*7.195);
        let v=bubble-o;
        if dot(v,d)>dep {continue;}
        let dist=fxRay(v,d);
        let glint=fxRay(v+radius*vec3f(-0.51,0.53,0.12),d);
        col+=sin(3.14159*u)*(cyan*0.36*fxGlow(dist-radius,0.00183)+ivory*0.73*fxGlow(glint,0.0031));
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
