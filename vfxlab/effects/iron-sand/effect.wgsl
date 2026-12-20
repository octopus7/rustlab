fn field(p:vec3f,t:f32)->vec3f{
    let u=fxRotate(0.76*t)*p.xz;
    let v=fxRotate(1.06*sin(0.83*t))*vec2f(u.x,p.y);
    return vec3f(v,u.y);
}

fn poles(p:vec3f,t:f32)->vec2f{
    let q=field(p,t);
    let extent=max(max(abs(q.x),abs(q.y)),abs(q.z));
    let cell=2.0*q/max(0.0002,extent);
    let d=length(cell-round(cell));
    let wave=0.47+0.49*cos(19.0*q.y-4.21*t+1.5*sin(6.1*q.z));
    let strength=0.5+0.5*cos(2.24*t);
    let spire=pow(max(0.0,1.0-1.76*d),2.2);
    let core=0.179+0.024*wave+0.011*sin(16.0*q.x+2.74*t);
    let spike=spire*(0.082+0.109*strength)*(0.72+0.36*wave);
    return vec2f(length(p)-core-spike,spire);
}

fn blackMetal(n:vec3f,rd:vec3f,p:vec3f,t:f32)->vec3f{
    let r=reflect(rd,n);
    let lilac=vec3f(0.56,0.37,1.0);
    let bronze=vec3f(0.97,0.45,0.23);
    let silver=vec3f(0.66,0.85,1.0);
    let rim=pow(1.0-abs(dot(n,rd)),3.0);
    let rect=smoothstep(0.64,0.75,dot(normalize(vec3f(-0.53,0.76,0.37)),r));
    let slat=exp(-169.0*pow(abs(dot(r,normalize(vec3f(0.21,0.74,0.13)))+0.15),2.0));
    let edge=exp(-47.0*pow(abs(r.x-0.49+0.14*sin(1.62*t+3.54*p.y)),2.0));
    let gleam=pow(max(dot(r,normalize(vec3f(0.62,0.29,0.44))),0.0),23.0);
    let backdrop=mix(vec3f(0.014,0.012,0.048),vec3f(0.17,0.17,0.25),r.y*0.47+0.51);
    return backdrop+silver*(0.57*rect+1.7*gleam)+bronze*slat*0.79+lilac*(0.84*edge+0.76*rim);
}

fn metalBloom(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let center=vec3f(0,0.342+0.022*sin(time*2.24),0);
    let u=ro-center;
    let pulse=0.5+0.5*cos(2.24*time);
    let warmth=vec3f(1.0,0.28,0.085);
    let violet=vec3f(0.39,0.13,0.87);
    var col=fxFloor(ro,rd,violet*0.15,0.41);
    let floorT=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    if floorT>0.0 {
        let point=ro+rd*floorT;
        let r=length(point.xz);
        let wave=sin(82.0*r-6.5*time-1.78*noise3(point*27.0));
        let n=normalize(vec3f(point.x*wave*2,1,point.z*wave*2));
        let surface=blackMetal(n,rd,point,time)*smoothstep(0.11,0.28,r);
        col+=surface*(1.0-smoothstep(0.24,0.46,r))*0.49;
    }
    let bound=fxBall(u,rd,0.426);
    var depth=7.0;
    var z=bound.x;
    for(var i=0;i<143 && z<bound.y;i++){
        let p=u+z*rd;
        let hit=poles(p,time);
        if hit.x<0.00055 {
            depth=z;
            let e=vec2f(0.00091,-0.00091);
            let n=normalize(e.xyy*poles(p+e.xyy,time).x+e.yyx*poles(p+e.yyx,time).x
                +e.yxy*poles(p+e.yxy,time).x+e.xxx*poles(p+e.xxx,time).x);
            let ao=0.31+0.68*smoothstep(0.18,0.28,length(p));
            col=blackMetal(n,rd,p,time)*ao;
            col+=warmth*pow(hit.y,6.0)*1.65;
            break;
        }
        z+=max(0.00023,hit.x*0.197);
    }
    for(var j=0;j<65;j++){
        let k=f32(j);
        let angle=2.39996*k;
        let y=(k-32.0)/33.0;
        let xz=fxPolar(angle+time*0.54)*sqrt(1.0-y*y);
        let axis=vec3f(xz.x,y,xz.y);
        let f=fract(time*0.38+hash21(vec2f(3,k)));
        let r=0.169+0.225*sin(3.14159*f);
        let w=0.006+0.019*pow(0.5+0.5*cos(3.72*k),3.0);
        let at=axis*r*vec3f(1.0,0.82,1.0);
        let hit=fxBall(u-at,rd,w);
        if hit.x<hit.y && hit.x<depth {
            let n=normalize(u-at+rd*hit.x);
            col=blackMetal(n,rd,at,time)+warmth*0.2*pulse;
            depth=hit.x;
        }
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let aa=0.22*(dpdx(rd)+dpdy(rd));
    return 0.5*(metalBloom(ro,normalize(rd+aa),time)+metalBloom(ro,normalize(rd-aa),time));
}
