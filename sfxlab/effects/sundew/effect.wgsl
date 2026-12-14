// Local XZ runs across the blade, Y points out of its shallow bowl.
fn bowl(q:vec2f,t:f32)->f32 {
    return 0.074*dot(q,q)+0.012*sin(2.4*t+q.y*3.1)*q.x*q.x;
}
fn blade(p:vec3f,t:f32)->vec3f {
    let uv=p.xz/vec2f(0.165,0.201);
    let radius=length(uv);
    let wave=bowl(uv,t);
    let d=max((radius-1.0)*0.16,abs(p.y-wave)-0.008+0.003*radius);
    let u=clamp((-p.y+0.012)/0.27,0.0,1.0);
    let knot=vec2f(0.09*sin(3.82*u),-0.078*u);
    let stem=max(length(p.xz-knot)-0.012-0.011*u,max(p.y-0.008,-p.y-0.273));
    return vec3f(min(d,stem),select(0.0,1.0,d<stem),radius);
}
fn wet(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let red=vec3f(1.0,0.048,0.195);
    let ice=vec3f(0.109,0.672,1.0);
    let jade=vec3f(0.233,0.58,0.095);
    let h=0.27+0.084*cos(3.42*t);
    let hover=vec3f(0.048*sin(t*3.3),h,0.049*cos(2.72*t));
    var zStop=5.0;
    var col=studio(rd);
    let span=boxRange(ro,rd,vec3f(-0.195,-0.275,-0.234),vec3f(0.196,0.116,0.236));
    var z=span.x;
    for(var k=0;k<105 && z<span.y;k++){
        let point=ro+rd*z;
        let m=blade(point,t);
        if m.x<0.00055 {
            let e=vec2f(0.0007,-0.0007);
            let n=normalize(e.xyy*blade(point+e.xyy,t).x+e.yyx*blade(point+e.yyx,t).x+
                       e.yxy*blade(point+e.yxy,t).x+e.xxx*blade(point+e.xxx,t).x);
            let light=0.38+max(0.0,dot(n,normalize(vec3f(-0.7,0.9,0.41))));
            let vein=abs(point.z)+0.74*abs(point.x);
            let green=jade*(0.52+0.71*noise3(point*87.0))*light;
            col=green;
            if m.y>0.5 {
                col=mix(green,red,0.84*smoothstep(0.49,1.01,m.z));
                col+=jade*(0.74*fxGlow(point.x,0.0026)+0.22*pow(abs(cos(99.3*vein)),7.0));
                col+=ice*0.32*fxGlow(length(point.xz)-0.084,0.014);
            }
            zStop=z;
            break;
        }
        z+=0.524*m.x;
    }
    var aura=vec3f(0);
    for(var j=0;j<53;j++){
        let i=f32(j);
        let ring=select(0.74,0.954,j<34);
        let a=select((i-34.0)*fxTau/19.0,i*fxTau/34.0,j<34);
        let dir=fxPolar(a);
        let seed=hash21(vec2f(i,26.18));
        let uv=dir*ring;
        let start=vec3f(uv*vec2f(0.165,0.201),bowl(uv,t)).xzy;
        let lengthScale=select(0.68,1.0,j<34)*(0.79+0.36*seed);
        let fold=smoothstep(-0.65,0.93,-cos(3.42*t+0.99*sin(a-1.2)));
        let v=vec3f(dir.x,0,dir.y);
        let bend=vec3f(-dir.y,0,dir.x)*sin(2.7*t+i)*0.036;
        let rootDir=v*0.177+vec3f(0,0.214,0);
        let tipDir=v*(0.099-0.248*fold)+vec3f(0,0.178-0.017*fold,0)+bend+vec3f(hover.x,0,hover.z)*fold;
        let control=start+lengthScale*rootDir*0.71;
        let end=start+lengthScale*tipDir;
        var prev=start;
        for(var k=1;k<=9;k++){
            let u=f32(k)/9.0;
            let p=mix(mix(start,control,u),mix(control,end,u),u);
            let segment=fxTrail(ro,rd,prev,p);
            if segment.z<zStop && segment.x<0.0042-0.0021*u {
                zStop=segment.z;
                let tint=mix(jade,red,0.46+0.54*u);
                col=tint*(0.51+0.61*exp(-segment.x*406.0));
            }
            prev=p;
        }
        if j%3==0 {
            let age=fract(1.4*t+seed);
            let toward=mix(end,hover,age)+vec3f(0,0.042*sin(3.14*age),0);
            if dot(toward-ro,rd)<zStop {
                aura+=mix(red,ice,age)*sin(3.14*age)*fxGlow(fxRay(toward-ro,rd),0.0035);
            }
        }
        let bead=0.0085+0.0093*seed;
        let roots=fxBall(ro-end,rd,bead);
        if roots.x<roots.y && roots.x<zStop {
            let n=normalize(ro+rd*roots.x-end);
            let rim=pow(clamp(1.0+dot(n,rd),0.0,1.0),2.0);
            let glint=pow(max(0.0,dot(reflect(rd,n),normalize(vec3f(-0.36,0.84,0.5)))),11.0);
            let color=mix(red,vec3f(1,0.32,0.69),0.52*fold);
            col=0.8*fxBrass(n,rd,color)+color*(0.35+0.34*rim)+glint;
            zStop=roots.x;
        }
        if dot(end-ro,rd)-bead<zStop {
            let pulse=0.21+0.24*fold;
            aura+=red*pulse*fxGlow(fxRay(end-ro,rd),0.008);
        }
    }
    let d=hover-ro;
    if dot(d,rd)<zStop {
        col+=ice*1.21*fxGlow(fxRay(d,rd),0.023)+vec3f(0.72,1,1)*fxStar(d,rd,0.0064);
        for(var i=0;i<16;i++){
            let f=f32(i);
            let a=t*3.5+fxTau*f/16.0;
            let offset=d+vec3f(0.079*fxPolar(a),0.042*sin(2.0*a+t)).xzy;
            col+=ice*0.82*fxGlow(fxRay(offset,rd),0.0038);
        }
    }
    return col+aura;
}
fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let b=0.42+0.097*sin(t*1.81);
    let turn=fxRotate(-b);
    let p=ro-vec3f(0,0.277,0);
    let q=vec3f(p.x,turn*p.yz);
    let v=vec3f(rd.x,turn*rd.yz);
    let dx=0.24*(dpdx(v)+dpdy(v));
    let light=fxFloor(ro,rd,vec3f(0.137,0.012,0.093),0.258)-studio(rd);
    return light+0.5*(wet(q,normalize(v+dx),t)+wet(q,normalize(v-dx),t));
}
