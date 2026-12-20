fn angleAt(k:f32,t:f32)->f32{
    return 1.92*k+0.76*sin(1.53*t+k)+0.47*t;
}

fn maze(p:vec3f,t:f32)->vec2f{
    let r=length(p.xz);
    let k=clamp(round((r-0.091)/0.054),0.0,5.0);
    let radius=0.091+0.054*k;
    let q=fxRotate(-angleAt(k,t))*p.xz;
    let height=0.109+0.041*(5.0-k)+0.053*cos(1.74*t+k);
    let slot=0.024-abs(q.y);
    let wall=max(max(abs(r-radius)-0.012,p.y-height),min(slot,q.x));
    let floorD=max(p.y-0.041,r-0.392);
    let core=fxFold(fxRotate(t)*p.xz,6.0);
    let tower=max(core.x+0.056*p.y-0.056,p.y-0.419);
    let cap=core.x+0.48*abs(p.y-0.52-0.024*sin(t*2.41))-0.047;
    var hit=vec2f(min(floorD,wall),0);
    if tower<hit.x {hit=vec2f(tower,1);}
    if cap<hit.x {hit=vec2f(cap,2);}
    return hit;
}

fn effect(eye:vec3f,rd:vec3f,time:f32)->vec3f{
    let ro=fxCenter+(eye-fxCenter)/0.926;
    let gold=vec3f(1.0,0.64,0.19);
    let cyan=vec3f(0.12,0.89,0.86);
    let box=boxRange(ro,rd,vec3f(-0.406,0,-0.406),vec3f(0.406,0.683,0.406));
    var depth=6.0;
    var col=fxFloor(ro,rd,gold*0.16,0.381);
    var z=box.x;
    for(var j=0;j<154 && z<box.y;j++){
        let p=ro+rd*z;
        let hit=maze(p,time);
        if hit.x<0.00029 {
            depth=z;
            let e=vec2f(0.00061,-0.00061);
            let n=normalize(e.xyy*maze(p+e.xyy,time).x+e.yyx*maze(p+e.yyx,time).x
                +e.yxy*maze(p+e.yxy,time).x+e.xxx*maze(p+e.xxx,time).x);
            let r=length(p.xz);
            let k=clamp(round((r-0.091)/0.054),0.0,5.0);
            let h=0.109+0.041*(5.0-k)+0.053*cos(1.74*time+k);
            let noise=fbm3(p*vec3f(64,115,57));
            let light=0.37+0.73*max(0.0,dot(n,normalize(vec3f(-0.46,0.78,0.56))));
            let ochre=mix(vec3f(0.52,0.23,0.092),vec3f(0.91,0.69,0.37),noise);
            col=ochre*light;
            let q=fxRotate(-angleAt(k,time))*p.xz;
            let angle=atan2(q.y,q.x);
            let grout=abs(fract(angle*(10.0+4.0*k)/fxTau+0.5)-0.5);
            let row=abs(fract(p.y*25.0)-0.5);
            col*=0.67+0.33*smoothstep(0.0,0.062,min(grout,row));
            col+=gold*(0.41+0.22*cos(4.1*time+k))*fxGlow(p.y-h+0.016,0.0023);
            if q.x>0.0 {col+=cyan*fxGlow(abs(q.y)-0.027,0.0029);}
            if hit.y>0.5 {col=fxBrass(n,rd,gold)+cyan*fxGlow(p.y-0.397,0.0041);}
            if hit.y>1.5 {col=fxBrass(n,rd,cyan)+cyan*0.64;}
            break;
        }
        z+=min(0.019,0.74*hit.x);
    }
    let beacon=vec3f(0,0.52+0.024*sin(time*2.41),0);
    if dot(beacon-ro,rd)<depth+0.049 {col+=cyan*fxStar(beacon-ro,rd,0.011);}
    var prev=vec3f(0);
    var lightTrail=vec3f(0);
    for(var i=0;i<=168;i++){
        let f=f32(i)/168.0;
        let k=5.0*(1.0-f);
        let theta=angleAt(k,time);
        let xz=fxPolar(theta)*(0.091+0.054*k);
        let at=vec3f(xz.x,0.144+0.041*(5.0-k)+0.053*cos(1.74*time+k),xz.y);
        let heat=pow(0.5+0.5*cos(12.56*f-3.61*time),7.0);
        if i>0 {
            let ray=fxTrail(ro,rd,prev,at);
            if ray.z<depth {lightTrail=max(lightTrail,gold*fxGlow(ray.x,0.0021+0.0039*heat)*(0.22+heat));}
        }
        if i%4==0 && dot(at-ro,rd)<depth {lightTrail+=gold*fxStar(at-ro,rd,0.0027)*heat;}
        prev=at;
    }
    return col+lightTrail;
}
