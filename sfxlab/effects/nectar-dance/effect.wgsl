fn mouth(t:f32)->vec3f {
    return vec3f(-0.109+0.022*sin(2.07*t),0.357+0.018*cos(2.33*t),0);
}
fn bird(t:f32)->vec3f {
    let pull=0.5+0.5*sin(2.84*t);
    return mouth(t)+vec3f(0.132+0.068*pull,0.051+0.055*pull+0.013*sin(7.1*t),0.061*sin(2.71*t));
}
fn wingTip(t:f32,side:f32)->vec3f {
    let beat=0.79+0.86*sin(t*24.1+3.26);
    return bird(t)+vec3f(0.204+0.039*cos(t*24.1+3.26),0.192*sin(beat)-0.031,side*(0.041+0.168*cos(beat)));
}
fn scene(p:vec3f,t:f32)->vec3f {
    let bloom=mouth(t);
    let joint=bloom+vec3f(-0.157,-0.063,0);
    let h=clamp(p.y/joint.y,0.0,1.0);
    let x=mix(-0.139,joint.x,h)-0.072*sin(3.14*h);
    let stem=max(max(-p.y,p.y-joint.y),length(p.xz-vec2f(x,0))-0.013);
    var m=vec3f(stem,1,0);
    let s=p-bloom;
    let flower=vec3f(fxRotate(-0.38)*s.xy,s.z);
    let u=clamp(1.0+flower.x/0.176,0.0,1.0);
    let petals=fxFold(flower.yz,6.0);
    let r=length(flower.yz);
    let bell=0.017+0.083*u*u*u;
    let flare=max(max(flower.x-0.021+6.9*petals.y*petals.y,-flower.x-0.176),abs(r-bell)-0.006);
    if flare*0.57<m.x {m=vec3f(flare*0.57,2,u);}
    let anther=min(fxRod(flower,vec3f(-0.154,0,0),vec3f(0.014,0,0))-0.005,length(flower-vec3f(0.014,0,0))-0.017);
    if anther<m.x {m=vec3f(anther,3,0);}
    let base=fxFold(p.xz+vec2f(0.139,0),6.0);
    let phase=clamp(base.x/0.177,0.0,1.0);
    let leaf=max(max(-base.x,base.x-0.177),max(abs(base.y)-0.043*sin(phase*3.14159),abs(p.y-0.11*sin(2.41*phase)+0.39*abs(base.y))-0.005));
    if leaf<m.x {m=vec3f(leaf,1,base.y);}
    let head=bird(t);
    let q=p-head;
    let neck=length(q)-0.053;
    let local=vec3f(fxRotate(0.54)*(q.xy-vec2f(0.096,-0.062)),q.z);
    let body=length(local*vec3f(0.54,1,1.13))-0.063;
    if min(neck,body*0.88)<m.x {m=vec3f(min(neck,body*0.88),4,q.y);}
    let pupil=length(vec3f(q.x+0.019,q.y-0.011,abs(q.z)-0.047))-0.012;
    if pupil<m.x {m=vec3f(pupil,5,0);}
    let toward=normalize(bloom-head);
    let beak=fxRod(q,vec3f(0),toward*0.151)-clamp(0.011-0.065*dot(toward,q),0.0017,0.011);
    if beak<m.x {m=vec3f(beak,5,1);}
    let throat=length((q-vec3f(0.027,-0.044,0))*vec3f(1.04,1.32,0.81))-0.044;
    if throat<m.x {m=vec3f(throat,6,0);}
    let tail=vec3f(local.x-0.159,local.y,abs(local.z)-0.034);
    let fan=0.42*(length(tail*vec3f(0.31,1.94,0.76))-0.029);
    if fan<m.x {m=vec3f(fan,7,tail.x);}
    let shoulder=vec3f(0.096,-0.031,0.034);
    let pos=vec3f(q.xy,abs(q.z))-shoulder;
    let tip=wingTip(t,1.0)-head-shoulder;
    let axis=normalize(tip);
    let side=normalize(cross(axis,vec3f(1,-0.27,0)));
    let chord=cross(side,axis);
    let wingU=clamp(dot(pos,tip)/dot(tip,tip),0.0,1.0);
    let w=0.022+0.043*sin(wingU*3.14)-0.018*wingU;
    let feather=dot(chord,pos)-0.019*sin(3.14*wingU);
    let edge=abs(feather)-w+0.008*sin(157.0*dot(pos,axis))*smoothstep(0.0,0.031,feather);
    let wing=max(max(-dot(pos,axis),dot(pos,axis)-length(tip)),max(edge,abs(dot(pos,side))-0.0048));
    if wing<m.x {m=vec3f(wing,8,wingU);}
    return m;
}
fn hover(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let red=vec3f(0.956,0.092,0.069);
    let gold=vec3f(1.0,0.719,0.196);
    let jade=vec3f(0.054,0.756,0.517);
    let blue=vec3f(0.093,0.311,0.794);
    var col=fxFloor(ro,rd,jade*0.081,0.32);
    let span=boxRange(ro,rd,vec3f(-0.384,0,-0.359),vec3f(0.491,0.748,0.359));
    var z=span.x;
    var stop=4.0;
    for(var k=0;k<159 && z<span.y;k++){
        let p=ro+rd*z;
        let m=scene(p,t);
        if m.x<0.00053 {
            let e=vec2f(0.00063,-0.00063);
            let n=normalize(e.xyy*scene(p+e.xyy,t).x+e.yyx*scene(p+e.yyx,t).x+
                          e.yxy*scene(p+e.yxy,t).x+e.xxx*scene(p+e.xxx,t).x);
            let light=0.39+0.64*max(0.0,dot(n,normalize(vec3f(-0.61,0.81,0.51))));
            let rim=pow(clamp(1.0+dot(n,rd),0.0,1.0),2.1);
            let grain=fbm3(96.0*p);
            col=vec3f(0.139,0.618,0.187)*light*(0.53+0.94*grain);
            if m.y==2.0 {col=mix(gold,red,m.z)*(0.58+0.48*light)+gold*0.19*rim;}
            if m.y==3.0 {col=gold*1.2;}
            if m.y==4.0 {col=jade*light*0.61+0.54*fxBrass(n,rd,jade)+blue*0.37*rim;}
            if m.y==5.0 {col=vec3f(0.046,0.026,0.051)+0.073*m.z+pow(max(0.0,dot(reflect(rd,n),normalize(vec3f(-0.66,0.49,0.47)))),19.0);}
            if m.y==6.0 {col=red*(0.62+0.51*grain)+0.42*fxBrass(n,rd,red);}
            if m.y==7.0 {col=blue*light+jade*0.41*rim;}
            if m.y==8.0 {col=mix(jade,blue,m.z)*light+0.24*grain+jade*0.21*rim;}
            stop=z;
            break;
        }
        z+=m.x*0.48;
    }
    let flower=mouth(t);
    let beak=bird(t)+normalize(flower-bird(t))*0.151;
    let line=fxTrail(ro,rd,flower,beak);
    if line.z<stop {col+=gold*0.64*fxGlow(line.x,0.0022);}
    for(var i=0;i<42;i++){
        let f=f32(i);
        let age=fract(0.79*t+0.618034*f);
        let q=mix(flower,beak,age)+vec3f(0.051*cos(f*2.37),0.102*sin(f*2.41),0.071*cos(f*3.05))*sin(age*3.14);
        let d=q-ro;
        if dot(d,rd)<stop {col+=gold*0.79*fxGlow(fxRay(d,rd),0.0029)*sin(age*3.14159);}
    }
    for(var k=0;k<2;k++){
        let side=f32(k)*2.0-1.0;
        var tip=wingTip(t,side);
        var streak=0.0;
        for(var j=1;j<=9;j++){
            let u=f32(j)/9.0;
            let next=wingTip(t-0.081*u,side);
            let trail=fxTrail(ro,rd,tip,next);
            if trail.z<stop {streak=max(streak,(1.0-u)*fxGlow(trail.x,0.0022));}
            tip=next;
        }
        col+=jade*0.67*streak;
    }
    return col;
}
fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let dx=0.239*(dpdx(rd)-dpdy(rd));
    return 0.5*(hover(ro,normalize(rd+dx),t)+hover(ro,normalize(rd-dx),t));
}
