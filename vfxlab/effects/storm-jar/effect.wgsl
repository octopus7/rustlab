const brass=vec3f(0.9,0.51,0.16);
const lilac=vec3f(0.62,0.28,1.0);
const cold=vec3f(0.094,0.44,0.93);

fn stopper(p:vec3f)->vec2f {
    let r=length(p.xz);
    let neck=max(r-0.094,abs(p.y-0.219)-0.054);
    let rim=length(vec2f(r-0.09,p.y-0.273))-0.014;
    var metal=min(neck,rim);
    metal=min(metal,length(vec2f(r-0.112,p.y-0.174))-0.014);
    let rings=min(abs(p.y-0.199),abs(p.y-0.237));
    metal=min(metal,length(vec2f(r-0.094,rings))-0.005);
    let plinth=max(r+0.41*(p.y+0.21)-0.139,abs(p.y+0.208)-0.018);
    metal=min(metal,min(plinth,length(vec2f(r-0.141,p.y+0.223))-0.007));
    let equator=length(vec2f(r-0.216,p.y+0.048))-0.0061;
    metal=min(metal,equator);
    let g=fxFold(p.xz,10.0);
    let gem=dot(abs(vec3f(g.x-0.22,p.y+0.048,g.y)),vec3f(0.77,0.57,0.77))-0.014;
    let cork=max(r-0.064-(p.y-0.29)*0.21,abs(p.y-0.293)-0.032);
    var hit=vec2f(metal,1);
    if cork<hit.x {hit=vec2f(cork,2);}
    if gem<hit.x {hit=vec2f(gem,3);}
    return hit;
}

fn stormJar(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let pivot=vec3f(0,0.294+0.022*sin(t*2.88),0);
    let theta=fxRotate(0.21*sin(t*2.04));
    let yaw=fxRotate(t*0.47);
    let v=yaw*ro.xz;
    let w=yaw*rd.xz;
    let o=vec3f(theta*vec2f(v.x,ro.y-pivot.y),v.y);
    let d=vec3f(theta*vec2f(w.x,rd.y),w.y);
    var col=fxFloor(ro,rd,vec3f(0.069,0.079,0.167),0.31);
    var limit=12.0;
    let bounds=boxRange(o,d,vec3f(-0.232,-0.239,-0.232),vec3f(0.232,0.333,0.232));
    var z=bounds.x;
    for(var j=0;j<94 && z<bounds.y;j++){
        let p=o+d*z;
        let hit=stopper(p);
        if hit.x<0.00046 {
            let e=vec2f(0.00051,-0.00051);
            let n=normalize(e.xyy*stopper(p+e.xyy).x+e.yyx*stopper(p+e.yyx).x
                           +e.yxy*stopper(p+e.yxy).x+e.xxx*stopper(p+e.xxx).x);
            col=fxBrass(n,d,brass);
            if hit.y==2.0 {
                let grain=fbm3(vec3f(p.x*147.0,p.y*244.0,p.z*147.0));
                col=vec3f(0.72,0.34,0.121)*(0.31+grain)*(0.62+0.47*n.y+0.26*n.z);
            }
            if hit.y==3.0 {col=fxBrass(n,d,lilac)+lilac*0.66;}
            if hit.y==1.0 {
                let f=fxFold(p.xz,12.0);
                let diamond=abs(abs(f.y)+abs(p.y-0.218)-0.011);
                col+=lilac*1.1*fxGlow(diamond,0.0021);
                col*=0.86+0.24*noise3(p*193.0);
            }
            limit=z;
            break;
        }
        z+=hit.x*0.77;
    }
    for(var j=0;j<53;j++) {
        let k=f32(j);
        let h=fract(0.41*t+hash21(vec2f(k,7.14)));
        let r=0.232+0.068*hash21(vec2f(0.72,k));
        let point=vec3f(r*cos(k*2.4+t*1.4),-0.24+0.49*h,r*sin(k*2.4+t*1.4));
        if dot(point-o,d)<min(limit,dot(-o,d)+0.01) {
            let tone=mix(lilac,brass,0.5+0.5*sin(k));
            col+=tone*1.33*sin(h*3.14159)*fxStar(point-o,d,0.0026);
        }
    }
    let glass=fxBall(o,d,0.217);
    if glass.x>=glass.y || limit<glass.x {return col;}
    let n=normalize(o+d*glass.x);
    let reflectivity=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.55);
    let exit=min(limit,glass.y);
    let u=(exit-glass.x)/47.0;
    let pulse=pow(0.5+0.5*cos(t*7.9),4.0);
    var opacity=1.0;
    var mist=vec3f(0);
    for(var j=0;j<47;j++){
        let p=o+d*(glass.x+u*(f32(j)+0.5));
        let r=length(p.xz);
        let q=fxRotate(-3.6*t+18.2*p.y-8.7*r)*p.xz;
        let f=0.8*fbm3(vec3f(q*24.0,p.y*23.0-t))+0.2*noise3(p*62.0+vec3f(1.9*t));
        let clouds=smoothstep(0.43,0.81,f+0.14*sin(atan2(q.y,q.x)*4.0+3.9*f));
        let crown=exp(-226.0*(p.y-0.088)*(p.y-0.088));
        let density=(clouds*(0.53+1.52*crown)+0.028)*u*14.1;
        let tint=mix(cold,lilac,smoothstep(-0.078,0.118,p.y));
        mist+=opacity*density*tint*(0.36+0.62*pulse+0.27*f);
        opacity*=exp(-density);
    }
    col=col*opacity+mist;
    for(var i=0;i<4;i++) {
        let k=f32(i);
        let angle=1.571*k+t*2.48;
        let start=vec3f(0,0.161,0);
        let tip=vec3f(0.115*cos(angle),-0.156,0.115*sin(angle));
        var last=start;
        var distance=1.0;
        for(var j=1;j<=25;j++){
            let h=f32(j)/25.0;
            let s=vec3f(k,t*8.71,f32(j));
            let noise=vec2f(noise3(s),noise3(s+vec3f(4.4,6.1,8.4)))-0.5;
            let turn=fxPolar(angle+h*4.4)*0.071+noise*0.067;
            let p=mix(start,tip,h)+sin(h*3.14159)*vec3f(turn.x,0,turn.y);
            let q=fxTrail(o,d,last,p);
            if q.z<exit {distance=min(distance,q.x);}
            last=p;
        }
        let power=0.25+0.66*pow(0.5+0.5*sin(k*1.57+t*7.9),3.0);
        col+=power*(lilac*fxGlow(distance,0.0078)+vec3f(0.81,0.92,1)*fxGlow(distance,0.0024));
        if dot(tip-o,d)<exit {col+=cold*power*fxStar(tip-o,d,0.007);}
    }
    let spec=fxBrass(n,d,vec3f(0.32,0.86,1.0));
    let panel=pow(max(0.0,dot(reflect(d,n),normalize(vec3f(-0.77,0.58,0.42)))),46.0);
    col=mix(col,spec,reflectivity*0.81+0.079)+cold*reflectivity*0.77+vec3f(0.91,0.94,1)*panel*0.88;
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let r=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(stormJar(ro,normalize(rd+r),time)+stormJar(ro,normalize(rd-r),time));
}
