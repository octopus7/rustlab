fn apple(p:vec3f,t:f32)->vec3f {
    let r=length(p.xz);
    let b=atan2(p.z,p.x);
    let dimple=exp(-17.0*r*r);
    let y=p.y+0.327*dimple*smoothstep(0.21,0.61,p.y)-0.139*dimple*(1.0-smoothstep(-0.56,-0.22,p.y));
    let radius=0.973+0.187*p.y+0.035*cos(5.0*b)*smoothstep(0.06,0.50,r);
    var hit=vec3f(0.51*(length(vec2f(r,y*1.03))-radius),1,r);
    let stem=fxRod(p,vec3f(0,0.61,0),vec3f(-0.22,1.43,0.097))-0.056;
    if stem<hit.x {hit=vec3f(stem,2,p.y);}
    let leaf=fxRotate(-0.17)*(p.xz-vec2f(-0.161,0.074));
    let u=clamp(leaf.x/1.151,0.0,1.0);
    let w=sin(3.14159*u)*0.319;
    let height=1.219+0.28*sin(u*2.64)-0.46*abs(leaf.y)+u*u*0.13*sin(t*3.0);
    let blade=max(max(-leaf.x,leaf.x-1.15),max(abs(leaf.y)-w,abs(p.y-height)-0.024));
    if blade<hit.x {hit=vec3f(blade,3,leaf.y);}
    return hit;
}
fn ripe(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let nectar=vec3f(1.0,0.64,0.127);
    let ruby=vec3f(0.89,0.037,0.095);
    let green=vec3f(0.34,0.76,0.053);
    var col=fxFloor(ro,rd,nectar*0.139,0.27);
    var stop=6.0;
    var glints=vec3f(0);
    for(var j=0;j<7;j++){
        let f=f32(j);
        let a=t*1.78+fxTau*f/6.0;
        let radius=select(0.288+0.022*cos(2.0*a+t),0.0,j==0);
        let center=vec3f(radius*cos(a),0.326+0.029*cos(t*3.7)+0.697*radius*sin(a+t*0.27),radius*sin(a)*0.78);
        let burst=0.5+0.5*sin(2.1*t);
        let scale=select(0.049+0.012*burst,0.155+0.007*sin(t*3.51),j==0);
        let tilt=fxRotate(0.23*sin(2.73*t+f));
        let spin=fxRotate(t*1.19+f*2.2);
        let near=fxBall(ro-center,rd,scale*2.12);
        let tint=select(select(ruby,green,j%2==0),nectar,j==0);
        let offset=center-ro;
        if dot(offset,rd)<stop {glints+=tint*0.19*exp(-2.1*pow(fxRay(offset,rd)/scale,2.0));}
        if near.y<near.x || near.x>stop {continue;}
        var z=near.x;
        for(var i=0;i<139 && z<min(stop,near.y);i++){
            let q=(ro+rd*z-center)/scale;
            let back=vec3f(tilt*q.xy,q.z);
            let p=vec3f(spin*back.xz,back.y).xzy;
            let m=apple(p,t+f);
            if m.x<0.00045/scale {
                let e=vec2f(0.006,-0.006);
                let local=normalize(e.xyy*apple(p+e.xyy,t+f).x+e.yyx*apple(p+e.yyx,t+f).x+
                                    e.yxy*apple(p+e.yxy,t+f).x+e.xxx*apple(p+e.xxx,t+f).x);
                let u=vec3f(transpose(spin)*local.xz,local.y).xzy;
                let n=vec3f(transpose(tilt)*u.xy,u.z);
                let light=0.33+0.67*max(0.0,dot(n,normalize(vec3f(-0.41,0.72,0.51))));
                let fresnel=pow(clamp(1.0+dot(rd,n),0.0,1.0),2.0);
                let grain=noise3(p*28.0);
                let speck=smoothstep(0.76,0.91,grain);
                col=tint*(0.53*light+0.083*grain)+0.68*fxBrass(n,rd,tint)+0.18*fresnel;
                col+=nectar*(0.27*speck+0.16*noise3(p*vec3f(35,2,35)));
                if j==0 {
                    let band=0.104*cos(atan2(p.z,p.x)*7.0+2.5*t);
                    col+=vec3f(1,0.93,0.47)*0.62*fxGlow(p.y-band,0.012);
                    col+=nectar*0.82*fxGlow(p.y-1.29*sin(2.1*t),0.049);
                }
                if m.y==2.0 {col=vec3f(0.49,0.23,0.089)*light;}
                if m.y==3.0 {
                    let vein=fxGlow(m.z,0.009)+0.28*pow(abs(sin(37.0*p.x-24.0*abs(m.z))),7.0);
                    col=green*light+nectar*(0.43*vein)+green*0.27*fresnel;
                }
                stop=z;
                break;
            }
            z+=0.49*m.x*scale;
        }
    }
    for(var k=0;k<77;k++){
        let f=f32(k);
        let age=fract(t*0.61+0.618034*f);
        let a=1.78*t+2.39996*f+age*1.4;
        let r=0.061+0.321*age;
        let center=vec3f(r*cos(a),0.346+0.166*sin(3.14*age)+0.146*cos(2.2*f)-0.13*age,r*sin(a));
        let offset=center-ro;
        if dot(offset,rd)>stop {continue;}
        let glow=fxGlow(fxRay(offset,rd),0.0026+0.0014*sin(f));
        let power=sin(3.14159*age);
        col+=nectar*power*glow;
        if k%7==0 {col+=vec3f(1,0.83,0.46)*power*fxStar(offset,rd,0.005);}
    }
    return col+glints;
}
fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let jitter=0.22*(dpdx(rd)-dpdy(rd));
    return 0.5*(ripe(ro,normalize(rd+jitter),t)+ripe(ro,normalize(rd-jitter),t));
}
