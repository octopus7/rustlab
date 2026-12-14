// The front and hind wings have independent hinge phases. Wing coordinates
// stay in metres so the veins and eyes follow the folding membranes.
fn wingMark(q:vec2f,lower:bool,t:f32)->vec4f {
    let p=q-vec2f(0.11,0.0);
    let theta=atan2(p.y,p.x+1e-6);
    let r=length(p);
    var e=fxRotate(-0.43)*(p-vec2f(1.39,0.64));
    var shape=length(e/vec2f(1.69,0.897))-1.0;
    shape+=0.077*sin(theta*12.0+0.7)*smoothstep(1.0,2.6,r);
    var eye=length((p-vec2f(2.03,0.85))*vec2f(1.1,1.0));
    if(lower){
        e=fxRotate(0.671)*(p-vec2f(1.06,-0.75));
        let tip=clamp((-p.y-1.07)/1.81,0.0,1.0);
        let curl=1.26+0.44*sin(3.72*tip+0.3*sin(t)*tip)+0.14*sin(3.47*t)*tip;
        let tail=max(abs(p.x-curl)-0.22*(1.0-tip)-0.047,abs(p.y+1.871)-0.974);
        shape=min(length(e/vec2f(1.396,0.827))-1.0+0.053*sin(theta*17.0),tail);
        eye=length((p-vec2f(1.391,-0.867))*vec2f(1.0,1.136));
    }
    let line=abs(sin(theta*15.0+0.28*sin(3.2*r)));
    let vein=exp(-8.0*line*r);
    let lace=pow(abs(sin(theta*38.0)),13.0)*exp(-14.0*abs(shape+0.17));
    let shimmer=pow(0.5+0.5*sin(6.63*r-3.5*t+2.4*theta),6.0);
    let frost=fbm(q*9.5);
    let base=mix(vec3f(0.18,0.113,0.426),vec3f(0.036,0.781,0.938),clamp(-shape*1.4+0.29*frost,0.0,1.0));
    let trim=exp(-27.0*abs(shape+0.05))+0.8*exp(-56.0*abs(shape+0.139));
    var col=base*(0.62+0.42*frost)+vec3f(0.58,0.962,1.0)*(0.73*trim+0.447*vein+lace+0.27*shimmer);
    let pupil=mix(vec3f(0.019,0.031,0.139),vec3f(0.086,0.21,0.748),smoothstep(0.0,0.317,eye));
    let lens=pupil+vec3f(1.0,0.82,0.46)*(exp(-29.0*abs(eye-0.237))+exp(-67.0*abs(eye-0.31)))+vec3f(0.68,0.96,1.0)*fxGlow(eye,0.064);
    col=mix(col,lens,1.0-smoothstep(0.30,0.37,eye));
    return vec4f(col,1.0-smoothstep(-0.011,0.009,max(shape,-p.x)));
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let hover=3.67+0.24*sin(time*2.18);
    let yaw=0.36*sin(time*1.71);
    let org=fxRotate(yaw)*ro.xz*9.8;
    let dir=fxRotate(yaw)*rd.xz;
    let o=vec3f(org.x,9.8*ro.y-hover,org.y);
    let d=vec3f(dir.x,rd.y,dir.y);
    var col=fxFloor(ro*9.8,rd,vec3f(0.043,0.132,0.33),2.76);
    if(rd.y< -0.0001){
        let q=9.8*(ro.xz-rd.xz*ro.y/rd.y);
        let sector=fxFold(fxRotate(0.13*time)*q,6.0);
        let p=vec3f(sector.x,abs(sector.y),0);
        let stem=fxRod(p,vec3f(0),vec3f(2.11,0,0));
        let arm=fxRod(p,vec3f(1.13,0,0),vec3f(1.72,0.611,0));
        let leaf=fxRod(p,vec3f(0.74,0,0),vec3f(1.09,0.373,0));
        let lace=min(stem,min(arm,leaf));
        col+=vec3f(0.16,0.517,0.837)*fxGlow(lace,0.038)*(0.52+0.16*sin(2.18*time));
    }
    let radial=fxRay(-o,d);
    col+=vec3f(0.065,0.205,0.53)*exp(-0.387*radial*radial);
    var end=100.0;
    for(var i=0;i<4;i++){
        let side=select(-1.0,1.0,i%2==0);
        let lower=i>=2;
        let angle=0.33+0.592*sin(time*4.74-select(0.0,0.84,lower));
        let axis=vec3f(side*cos(angle),0,sin(angle));
        let n=vec3f(-side*sin(angle),0,cos(angle));
        let joint=vec3f(0.05*side,select(0.173,-0.128,lower),select(0.0,-0.11,lower));
        let s=fxPlane(o-joint,d,n,0.0);
        if(s>0.0 && s<end){
            let p=o-joint+s*d;
            let m=wingMark(vec2f(dot(p,axis),p.y),lower,time);
            if(m.w>0.0){
                col=mix(col,m.xyz*(0.82+0.25*abs(dot(d,n))),m.w);
                end=s;
            }
        }
    }
    // Overlapping segments give the body a tapered, jewelled silhouette.
    for(var j=0;j<10;j++){
        let k=f32(j);
        let center=vec3f(0,0.634-0.225*k,0.173-0.018*k);
        let radius=0.193-0.0059*k+0.02*sin(0.59*k);
        let m=fxBall(o-center,d,radius);
        if(m.x<m.y && m.x<end){
            end=m.x;
            let n=normalize(o+d*end-center);
            let tint=select(vec3f(0.114,0.393,0.627),vec3f(0.93,0.607,0.276),j%3==0);
            col=fxBrass(n,d,tint)+vec3f(0.066,0.153,0.246);
        }
    }
    for(var i=0;i<2;i++){
        let side=select(-1.0,1.0,i==0);
        var a=vec3f(0.074*side,0.73,0.192);
        var line=100.0;
        for(var j=1;j<=12;j++){
            let u=f32(j)/12.0;
            let b=vec3f(side*(0.074+0.721*u*u),0.73+1.41*u-0.46*u*u,0.19+0.24*u*sin(3.37*time));
            let m=fxTrail(o,d,a,b);
            if(m.z<end){line=min(line,m.x);}
            a=b;
        }
        col+=vec3f(1.0,0.77,0.438)*(0.68*fxGlow(line,0.018)+0.69*fxStar(a-o,d,0.034));
    }
    for(var i=0;i<116;i++){
        let k=f32(i);
        let u=fract(0.349*time+0.618034*k);
        let a=6.28*hash21(vec2f(k,0.32));
        let r=1.18+2.21*hash21(vec2f(k,99.1));
        let p=vec3f(cos(a)*r+0.24*sin(time*1.79+k),2.14-5.61*u,0.49*r*sin(a)-0.66*u);
        let q=p-o;
        if(dot(q,d)<end && fxRay(q,d)<0.68){
            col+=vec3f(0.48,0.879,1.0)*sin(3.14159*u)*select(fxGlow(fxRay(q,d),0.019),fxStar(q,d,0.027),i%7==0);
        }
    }
    return col;
}
