fn curve(y:f32,t:f32)->f32{
    let phase=0.5+0.5*sin(1.24*t);
    let belly=0.094*exp(-42.0*(y-0.21)*(y-0.21));
    let lip=0.059*exp(-356.0*(y-0.53)*(y-0.53));
    let neck=0.029*cos(24.0*y+1.54*t);
    return 0.092+belly+lip+mix(-0.013,0.021,phase)+neck*(0.52+0.41*phase);
}

fn ceramic(p:vec3f,t:f32)->vec2f{
    let r=length(p.xz);
    let h=0.513+0.039*sin(t*1.31);
    let y=p.y-0.079;
    let wobble=0.0013*sin(313.0*y+t*8.27);
    let contour=curve(clamp(y,0.0,h),t)+wobble;
    let shell=max(0.62*abs(r-contour)-0.009,max(-y,y-h));
    let base=max(r-0.267,abs(p.y-0.041)-0.023)-0.006;
    let bottom=max(r-0.154,abs(y)-0.014);
    let rim=length(vec2f(r-curve(h,t),y-h))-0.018;
    let pot=min(min(shell,bottom),rim);
    return vec2f(min(pot,base),select(1.0,0.0,pot<base));
}
fn paintVessel(p:vec3f,n:vec3f,rd:vec3f,id:f32,t:f32)->vec3f{
    let gold=vec3f(1.0,0.68,0.21);
    let clay=vec3f(0.78,0.31,0.164);
    let azurite=vec3f(0.061,0.21,0.56);
    let ivory=vec3f(0.96,0.88,0.67);
    let sunlight=normalize(vec3f(-0.56,0.69,0.56));
    let diffuse=0.46+0.63*max(0.0,dot(n,sunlight));
    let r=length(p.xz);
    let y=p.y-0.079;
    let theta=atan2(p.z,p.x)-2.16*t;
    let local=vec3f(fxRotate(-2.16*t)*p.xz,p.y);
    let rough=fbm3(local*vec3f(42,42,104));
    if id==1.0 {
        let bronze=fxBrass(n,rd,gold);
        let pattern=fxGlow(r-0.241,0.0021)+fxGlow(r-0.198,0.0031);
        let rings=0.17+0.36*fxGlow(p.y-0.041,0.0049);
        return bronze*rings+gold*pattern*0.68;
    }
    let front=0.269+0.313*sin(1.46*t);
    let glaze=smoothstep(-0.032,0.031,front-y);
    let petal=abs(length(vec2f(0.041*sin(theta*6.0),y-0.254))-0.032);
    let scallop=0.214+0.043*cos(theta*12.0);
    let band=abs(y-scallop);
    let leaves=fxGlow(abs(y-0.298)-0.016*cos(theta*12.0),0.004);
    let trim=abs(abs(y-0.241)-0.114);
    let pattern=fxGlow(petal,0.0023)+fxGlow(band-0.035,0.0028)+leaves;
    let motif=mix(azurite,ivory,clamp(pattern,0.0,1.0));
    let fired=mix(motif,ivory,smoothstep(0.116,0.127,abs(y-0.241)));
    var col=mix(clay,fired,glaze)*(0.73+0.47*rough)*diffuse;
    let sparkle=pow(max(0.0,dot(reflect(rd,n),sunlight)),35.0);
    col+=ivory*(0.56*glaze+0.13)*sparkle;
    col+=gold*(glaze*fxGlow(trim,0.0033)+fxGlow(front-y,0.0056));
    let cavity=1.0-smoothstep(-0.061,-0.013,dot(n.xz,p.xz));
    col*=1.0-0.61*cavity*smoothstep(0.017,0.031,y);
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let gold=vec3f(1.0,0.68,0.21);
    let blue=vec3f(0.14,0.53,1.0);
    let box=boxRange(ro,rd,vec3f(-0.31,0,-0.31),vec3f(0.31,0.67,0.31));
    var depth=7.0;
    var z=box.x;
    var col=fxFloor(ro,rd,gold*0.13,0.35);
    for(var j=0;j<148 && z<box.y;j++){
        let p=ro+z*rd;
        let hit=ceramic(p,time);
        if hit.x<0.00027 {
            let e=vec2f(0.00068,-0.00068);
            let n=normalize(e.xyy*ceramic(p+e.xyy,time).x+e.yyx*ceramic(p+e.yyx,time).x
                +e.yxy*ceramic(p+e.yxy,time).x+e.xxx*ceramic(p+e.xxx,time).x);
            col=paintVessel(p,n,rd,hit.y,time);
            depth=z;
            break;
        }
        z+=hit.x*0.58;
    }
    for(var i=0;i<3;i++){
        var prev=vec3f(0);
        var ribbon=vec3f(0);
        for(var j=0;j<=69;j++){
            let f=f32(j)/69.0;
            let phase=1.46*time-1.66*f;
            let y=0.269+0.313*sin(phase);
            let r=curve(y,time)+0.021+0.132*f;
            let theta=2.16*time-4.91*f+f32(i)*fxTau/3.0;
            let xz=fxPolar(theta)*r;
            let p=vec3f(xz.x,y+0.079,xz.y);
            if j>0 {
                let ray=fxTrail(ro,rd,prev,p);
                if ray.z<depth {
                    let tint=mix(gold,blue,smoothstep(0.0,0.31,f));
                    ribbon=max(ribbon,tint*fxGlow(ray.x,0.0021+0.004*(1.0-f))*(1.0-f));
                }
            }
            if j%9==0 && dot(p-ro,rd)<depth {
                ribbon+=gold*fxStar(p-ro,rd,0.0036)*(1.0-f);
            }
            prev=p;
        }
        col+=ribbon;
    }
    return col;
}
