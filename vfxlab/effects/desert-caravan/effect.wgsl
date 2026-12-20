fn dune(q:vec2f,t:f32)->f32{
    let r=length(q);
    let a=atan2(q.y,q.x);
    return 0.045+0.096*exp(-39.0*r*r)+smoothstep(0.0,0.076,r)*(0.016*cos(3.0*a+7.0*r)+0.005*sin(r*72.0+3.0*a-t));
}
fn localCam(p:vec3f,t:f32)->vec4f{
    let turn=fxRotate(-0.55*t);
    let q=fxFold(turn*p.xz,6.0);
    let theta=q.z*fxTau/6.0+0.55*t;
    let h=dune(fxPolar(theta)*0.293,t);
    let phase=7.7*t+1.73*q.z;
    let low=0.004*cos(phase*2.0);
    return vec4f(q.y,p.y-h-low,q.x-0.293,phase);
}
fn drifter(p:vec3f,t:f32)->vec2f{
    let local=localCam(p,t);
    let u=local.xyz;
    let phase=local.w;
    let torso=length((u-vec3f(-0.017,0.112,0))*vec3f(0.63,1.1,1.0))-0.045;
    let hump=length((u-vec3f(-0.023,0.138,0))*vec3f(1.1,0.91,1.0))-0.037;
    let neck0=fxRod(u,vec3f(0.028,0.111,0),vec3f(0.074,0.148,0))-0.022;
    let nod=0.009*sin(phase);
    let head=vec3f(0.087,0.194+nod,0);
    let neck1=fxRod(u,vec3f(0.074,0.148,0),head)-0.017;
    let snout=length((u-head-vec3f(0.016,0,0))*vec3f(0.56,1.14,1.07))-0.021;
    let ear=length((u-head-vec3f(-0.008,0.017,0))*vec3f(1,0.76,1))-0.009;
    let a=sign(u.x+0.014);
    let b=sign(u.z);
    let stride=phase+1.54*a+1.46*b;
    let shoulder=vec3f(a*0.043-0.016,0.109,b*0.021);
    let knee=shoulder+vec3f(0.014*sin(stride)-0.003*a,-0.053,0.005*b);
    let hoof=shoulder+vec3f(0.022*sin(stride-0.84),-0.111+0.013*max(0.0,cos(stride)),0.006*b);
    let leg=min(fxRod(u,shoulder,knee)-0.011,fxRod(u,knee,hoof)-0.0071);
    let tail=fxRod(u,vec3f(-0.07,0.113,0),vec3f(-0.104,0.068,0.014*sin(phase)))-0.005;
    var hit=vec2f(min(min(min(torso,hump),min(neck0,neck1)),min(min(snout,ear),min(leg,tail))),1);
    let cover=vec3f(u.x+0.022,u.y-0.134,abs(u.z)-0.039);
    let bag=fxBox(cover,vec3f(0.028,0.022,0.012))-0.006;
    let rug=length((u-vec3f(-0.024,0.143,0))*vec3f(0.91,1.17,0.92))-0.045;
    if min(bag,rug)<hit.x {hit=vec2f(min(bag,rug),2);}
    let eye=length(vec3f(u.xy,abs(u.z))-head-vec3f(0.009,0.003,0.018))-0.0045;
    if eye<hit.x {hit=vec2f(eye,3);}
    return hit;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let gold=vec3f(1.0,0.69,0.28);
    let sand=vec3f(0.83,0.46,0.19);
    let red=vec3f(0.96,0.22,0.083);
    var col=fxFloor(ro,rd,sand*0.12,0.45);
    let box=boxRange(ro,rd,vec3f(-0.443,0,-0.443),vec3f(0.443,0.318,0.443));
    var z=box.x;
    var depth=7.0;
    for(var i=0;i<133 && z<box.y;i++){
        let p=ro+z*rd;
        let r=length(p.xz);
        let h=dune(p.xz,time);
        let terrain=max((p.y-h)*0.71,r-0.421);
        let hit=drifter(p,time);
        let dist=min(hit.x,terrain);
        if dist<0.00029 {
            depth=z;
            let grain=noise3(p*251.0);
            let e=vec2f(0.00053,-0.00053);
            if terrain<hit.x {
                let run=cos(161.0*r+6.2*noise3(p*14.0)-time*2.13);
                col=sand*(0.56+0.31*grain+0.13*run);
                let tick=fxFold(fxRotate(-0.55*time)*p.xz,66.0);
                let trail=fxGlow(r-0.293,0.0026)*smoothstep(0.003,0.009,abs(tick.y));
                col+=gold*(0.88*trail+0.59*fxGlow(r-0.368,0.0018));
                col=mix(col,studio(rd),smoothstep(0.383,0.421,r));
            }else{
                let n=normalize(e.xyy*drifter(p+e.xyy,time).x+e.yyx*drifter(p+e.yyx,time).x
                    +e.yxy*drifter(p+e.yxy,time).x+e.xxx*drifter(p+e.xxx,time).x);
                let u=localCam(p,time);
                let sun=0.47+0.69*max(0.0,dot(n,normalize(vec3f(-0.54,0.53,0.64))));
                col=mix(vec3f(0.51,0.29,0.12),gold,0.41*grain)*sun;
                if hit.y==2.0 {
                    let trim=fxGlow(abs(u.y-0.132)-0.012,0.0021);
                    col=mix(red,vec3f(0.069,0.49,0.54),0.5+0.49*sin(u.w-7.7*time))*sun+gold*trim;
                }
                if hit.y==3.0 {col=vec3f(0.052,0.036,0.043);}
            }
            break;
        }
        z+=0.57*dist;
    }
    let center=vec3f(0,0.482+0.038*sin(time*1.34),0);
    let delta=center-ro;
    let r=fxRay(delta,rd);
    if dot(delta,rd)<depth {
        let hit=fxBall(-delta,rd,0.128);
        let glow=fxGlow(r-0.128,0.0051);
        var sunDepth=depth;
        if hit.x<hit.y {
            sunDepth=hit.x;
            let n=normalize(rd*hit.x-delta);
            let beam=dot(n,normalize(vec3f(0.73*cos(time),0.32,0.71*sin(time))));
            col=mix(vec3f(0.14,0.042,0.096),gold,smoothstep(0.23,0.36,beam));
        }
        col+=red*glow+gold*0.41*fxGlow(r-0.149,0.0017);
        for(var j=0;j<24;j++){
            let a=fxPolar(f32(j)*fxTau/24.0+0.43*time);
            let at=center+vec3f(a.x,0,a.y)*0.209;
            let lift=0.041*sin(time*2.7+f32(j)*0.785);
            let star=at+vec3f(0,lift,0)-ro;
            if dot(star,rd)<sunDepth {col+=gold*fxStar(star,rd,0.0024);}
        }
    }
    return col;
}
