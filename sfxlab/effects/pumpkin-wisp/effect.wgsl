fn carving(p:vec3f,t:f32)->f32 {
    let x=abs(p.x);
    let blink=smoothstep(-0.991,-0.721,sin(3.82*t));
    let eye=vec2f(x-0.091,p.y-0.056-0.31*(x-0.091));
    let hollow=max(abs(eye.x)*1.68+eye.y-0.043*blink,-eye.y-0.028*blink-0.003);
    let nose=max(abs(p.x)*1.57+p.y-0.006,-p.y-0.033);
    let y=p.y+0.091-2.22*x*x;
    let smile=max(abs(y)-0.024+0.061*x,x-0.161);
    let teeth=min(max(x-0.023,-y-0.003),max(abs(x-0.089)-0.018,y+0.001));
    let grin=max(smile,-teeth);
    return max(0.064-p.z,min(min(hollow,nose),grin));
}
fn gourd(p:vec3f,t:f32)->vec3f {
    let r=length(p.xz);
    let a=atan2(p.z,p.x);
    let ridge=pow(abs(cos(5.5*a+0.79)),0.64);
    let width=0.216+0.028*ridge*smoothstep(0.036,0.173,r);
    let shape=length(vec2f(r,p.y*1.21))-width+0.049*exp(-82.0*r*r);
    let skin=0.61*max(abs(shape)-0.014,-carving(p,t));
    var m=vec3f(skin,1,ridge);
    let core=length(p)-0.113;
    if core<m.x {m=vec3f(core,2,0);}
    let h=clamp((p.y-0.119)/0.207,0.0,1.0);
    let knot=vec2f(-0.094*h*h,0.027*sin(h*4.01));
    let stem=max(length(p.xz-knot)-0.038+0.016*h,max(0.116-p.y,p.y-0.328));
    if stem<m.x {m=vec3f(stem,3,0);}
    let leaf=fxFold(fxRotate(0.31)*p.xz,5.0);
    let u=clamp(leaf.x/0.186,0.0,1.0);
    let leafWidth=0.071*sin(3.14*u);
    let y=0.174+0.046*sin(3.51*u)-0.43*abs(leaf.y)+0.024*u*cos(3.17*t+leaf.z);
    let blade=max(max(-leaf.x,leaf.x-0.186),max(abs(p.y-y)-0.005,abs(leaf.y)-leafWidth));
    if blade<m.x {m=vec3f(blade,4,leaf.y);}
    return m;
}
fn harvest(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let violet=vec3f(0.643,0.121,1);
    let ember=vec3f(1.0,0.271,0.027);
    let amber=vec3f(1.0,0.811,0.167);
    let pulse=0.74+0.19*sin(t*4.91)+0.104*sin(t*11.1);
    let center=vec3f(0,0.304+0.045*sin(2.72*t),0);
    let back=fxRotate(0.64*sin(1.38*t));
    let tilt=fxRotate(0.138*sin(2.91*t));
    let origin=vec3f(back*(ro-center).xz,ro.y-center.y).xzy;
    let v=vec3f(back*rd.xz,rd.y).xzy;
    let local=vec3f(tilt*origin.xy,origin.z);
    let ray=vec3f(tilt*v.xy,v.z);
    var col=fxFloor(ro,rd,violet*0.19,0.319);
    let bounds=fxBall(local,ray,0.363);
    var z=bounds.x;
    var stop=4.0;
    for(var j=0;j<167 && z<bounds.y;j++){
        let p=local+ray*z;
        let m=gourd(p,t);
        if m.x<0.00047 {
            let e=vec2f(0.00069,-0.00069);
            let n=normalize(e.xyy*gourd(p+e.xyy,t).x+e.yyx*gourd(p+e.yyx,t).x+
                           e.yxy*gourd(p+e.yxy,t).x+e.xxx*gourd(p+e.xxx,t).x);
            let light=0.37+0.73*max(0.0,dot(n,normalize(vec3f(-0.48,0.86,0.53))));
            let rim=pow(clamp(dot(n,ray)+1.0,0.0,1.0),2.61);
            let grain=fbm3(p*97.1);
            col=ember*(0.57+0.38*m.z+0.19*grain)*light;
            if m.y==1.0 {
                if dot(n,p)<0.0 {col=amber*(0.71+0.68*pulse);}
                col+=amber*fxGlow(carving(p,t),0.005)*pulse;
            }
            if m.y==2.0 {col=amber*(1.3+0.39*pulse);}
            if m.y==3.0 {col=vec3f(0.317,0.194,0.077)*light*(0.53+0.94*grain);}
            if m.y==4.0 {col=vec3f(0.23,0.58,0.08)*light*(0.71+0.57*grain)+amber*0.28*fxGlow(m.z,0.0019);}
            col+=violet*0.41*rim;
            stop=z;
            break;
        }
        z+=m.x*0.477;
    }
    for(var i=0;i<86;i++){
        let f=f32(i);
        let age=fract(t*0.517+f*0.618034);
        let dir=fxPolar(f*2.1147+age*5.73+t*0.54);
        let seed=hash21(vec2f(f,4.63));
        let opening=vec3f(0.119*cos(f),-0.069,0.219);
        let radius=0.263+0.076*seed;
        let away=vec3f(dir*radius,0.236*sin(age*3.24+f)).xzy;
        let d=mix(opening,away,smoothstep(0.0,0.64,age))-local;
        if dot(d,ray)>stop {continue;}
        let power=sin(3.14159*age);
        col+=violet*power*fxGlow(fxRay(d,ray),0.0037+0.002*seed);
        if i%9==0 {col+=violet*power*fxStar(d,ray,0.0042);}
    }
    return col;
}
fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let dx=0.241*(dpdx(rd)+dpdy(rd));
    return 0.5*(harvest(ro,normalize(rd+dx),t)+harvest(ro,normalize(rd-dx),t));
}
