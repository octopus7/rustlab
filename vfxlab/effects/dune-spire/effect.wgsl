fn lift(t:f32)->f32{
    return 0.5+0.5*sin(t*1.64);
}

fn terrace(i:f32,t:f32)->vec3f{
    let rise=lift(t);
    let u=i/7.0;
    let h=0.068+i*0.055+rise*u*0.078;
    let spin=0.37*sin(0.84*t)+0.48*rise*u*sin(1.86*t+0.68*i);
    return vec3f(h,spin,0.265-0.029*i);
}

fn temple(p:vec3f,t:f32)->vec2f{
    let step=0.055+lift(t)*0.078/7.0;
    let index=clamp(round((p.y-0.068)/step),0.0,7.0);
    var hit=vec2f(4.0,0.0);
    for(var j=-1;j<=1;j++){
        let k=clamp(index+f32(j),0.0,7.0);
        let tier=terrace(k,t);
        let local=fxRotate(-tier.y)*p.xz;
        let y=p.y-tier.x;
        let box=fxBox(vec3f(local,y),vec3f(tier.z,tier.z,0.0188))-0.006;
        let ledge=fxBox(vec3f(local,y-0.017),vec3f(tier.z+0.007,tier.z+0.007,0.004))-0.002;
        let dist=min(box,ledge);
        if dist<hit.x {hit=vec2f(dist,k);}
    }
    let crown=terrace(7.0,t);
    let q=fxRotate(-crown.y)*p.xz;
    let y=p.y-crown.x-0.057-0.047*lift(t);
    let cap=max(-y,(max(abs(q.x),abs(q.y))+0.72*y-0.068)*0.74);
    if cap<hit.x {hit=vec2f(cap,8.0);}
    return hit;
}

fn sunstone(p:vec3f,rd:vec3f,id:f32,t:f32)->vec3f{
    let e=vec2f(0.0006,-0.0006);
    let n=normalize(e.xyy*temple(p+e.xyy,t).x+e.yyx*temple(p+e.yyx,t).x
        +e.yxy*temple(p+e.yxy,t).x+e.xxx*temple(p+e.xxx,t).x);
    let light=normalize(vec3f(-0.66,0.69,0.47));
    let gold=vec3f(1.0,0.62,0.18);
    let tier=terrace(min(7.0,id),t);
    let q=fxRotate(-tier.y)*p.xz;
    let x=select(q.x,q.y,abs(q.x)>abs(q.y));
    let y=p.y-tier.x;
    if id>7.5 {
        let u=vec2f(x,y-0.057-0.047*lift(t)-0.032);
        let eye=abs(length(u*vec2f(0.66,1.0))-0.011);
        let disc=1.0-smoothstep(0.004,0.007,length(u));
        let halo=fxGlow(eye,0.002)+disc;
        return (fxBrass(n,rd,gold)*0.62+gold*0.27)*(1.0-0.72*smoothstep(0.0,0.45,halo))+vec3f(0.17,0.91,0.89)*halo;
    }
    let rough=fbm3(p*vec3f(41,106,37));
    let sand=mix(vec3f(0.41,0.19,0.085),vec3f(0.99,0.78,0.46),rough);
    let line=fract(x*18.0+id*0.5);
    let grout=smoothstep(0.016,0.059,min(line,1.0-line));
    let sunlight=0.42+0.69*max(0.0,dot(n,light));
    var col=sand*sunlight*(0.57+0.43*grout);
    if y>0.011 {
        col=mix(col,fxBrass(n,rd,gold),0.67);
    }else{
        let rune=abs(abs(line-0.5)/18.0+abs(y+0.004)-0.012);
        let pulse=pow(0.5+0.5*sin(6.0*t-0.93*id-8.0*x),3.0);
        col+=vec3f(0.16,0.81,0.75)*fxGlow(rune,0.0017)*(0.32+0.91*pulse);
    }
    col+=gold*fxGlow(y+0.020,0.0014)*lift(t);
    return col;
}

fn ruins(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let t=time;
    var col=studio(rd);
    let gold=vec3f(1.0,0.68,0.21);
    let g=fxPlane(ro,rd,vec3f(0,1,0),0.027);
    var depth=7.0;
    if g>0.0 {
        depth=g;
        let p=ro+rd*g;
        let r=length(p.xz);
        let ripples=cos(120.0*r-7.0*t+4.9*noise3(p*8.0));
        let grains=noise3(p*191.0);
        let sand=vec3f(0.56,0.29,0.11)*(0.68+0.11*ripples+0.29*grains);
        col=mix(sand,col,smoothstep(0.22,0.51,r));
    }
    let bounds=boxRange(ro,rd,vec3f(-0.4,0,-0.4),vec3f(0.4,0.79,0.4));
    var z=bounds.x;
    for(var i=0;i<107 && z<min(depth,bounds.y);i++){
        let p=ro+z*rd;
        let hit=temple(p,t);
        if hit.x<0.00034 {
            depth=z;
            col=sunstone(p,rd,hit.y,t);
            break;
        }
        z+=min(0.043,hit.x*0.79);
    }
    let apex=terrace(7.0,t).x+0.152+0.047*lift(t);
    let sun=vec3f(0,apex,0);
    if dot(sun-ro,rd)<depth+0.005 {col+=gold*fxStar(sun-ro,rd,0.011);}
    for(var j=0;j<4;j++){
        let k=f32(j);
        var prev=vec3f(0);
        for(var i=0;i<=42;i++){
            let f=f32(i)/42.0;
            let u=1.0-f;
            let tier=terrace(7.0*u,t-0.98*f);
            let a=tier.y+0.785398+1.570796*k+0.12*sin(7.2*t-8.0*f+k);
            let xz=fxPolar(a)*(1.4142*tier.z+0.042+0.019*cos(21.0*f-6.0*t));
            let p=vec3f(xz.x,tier.x+0.061-0.10*f,xz.y);
            if i>0 {
                let hit=fxTrail(ro,rd,prev,p);
                if hit.z<depth && hit.x<0.052 {
                    let point=ro+rd*hit.z;
                    let dust=noise3((point+vec3f(0,t*0.53,0))*171.0);
                    let w=0.002+0.007*f;
                    col+=gold*fxGlow(hit.x,w)*dust*(1.0-0.7*f);
                }
            }
            prev=p;
        }
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let aa=0.21*(dpdx(rd)+dpdy(rd));
    return 0.5*(ruins(ro,normalize(rd+aa),time)+ruins(ro,normalize(rd-aa),time));
}
