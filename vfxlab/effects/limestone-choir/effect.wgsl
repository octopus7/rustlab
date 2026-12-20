fn pillars(k:f32,t:f32)->vec4f{
    let radius=0.206+0.048*sin(8.71*k);
    let q=fxPolar(k*fxTau/11.0+0.23*t)*radius;
    let a=0.5+0.5*cos(1.93*t+2.47*k);
    let b=0.5+0.5*cos(1.93*t+2.47*k-1.74);
    return vec4f(q,0.134+0.123*a,0.542-0.137*b);
}

fn column(p:vec3f,t:f32)->vec3f{
    let phase=fxFold(fxRotate(-0.23*t)*p.xz,11.0);
    let k=phase.z;
    let c=pillars(k,t);
    let d=p.xz-c.xy;
    let r=length(d);
    let flow=noise3(p*vec3f(81,13,81));
    let scallop=0.002*sin(157.0*p.y+flow);
    let shell=r+0.008*flow+scallop;
    let above=max(shell-0.32*(p.y-c.w)-0.012,p.y-0.627);
    let below=max(shell-0.36*(c.z-p.y)-0.013,0.032-p.y);
    let mound=length(vec2f(length(p.xz)-0.211,1.39*(p.y-0.054)))-0.078-0.031*flow;
    let cloud=length(vec2f(length(p.xz)-0.206,2.1*(p.y-0.611)))-0.054-0.046*flow;
    let d0=min(min(above,below),min(mound,cloud));
    return vec3f(d0,k,select(c.z,c.w,p.y>0.34));
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let ocean=vec3f(0.051,0.43,0.91);
    let glint=vec3f(0.26,0.96,1.0);
    let bound=boxRange(ro,rd,vec3f(-0.387,0.001,-0.387),vec3f(0.387,0.686,0.387));
    var z=bound.x;
    var depth=6.0;
    var col=fxFloor(ro,rd,ocean*0.21,0.39);
    for(var i=0;i<138 && z<bound.y;i++){
        let p=ro+rd*z;
        let hit=column(p,time);
        if hit.x<0.00037 {
            depth=z;
            let e=vec2f(0.00071,-0.00071);
            let n=normalize(e.xyy*column(p+e.xyy,time).x+e.yyx*column(p+e.yyx,time).x
                +e.yxy*column(p+e.yxy,time).x+e.xxx*column(p+e.xxx,time).x);
            let sun=normalize(vec3f(-0.52,0.66,0.56));
            let mineral=fbm3(p*vec3f(22,93,23));
            let calcite=mix(vec3f(0.18,0.19,0.29),vec3f(0.85,0.74,0.57),mineral);
            let shade=0.38+0.67*max(0.0,dot(n,sun));
            let line=fxGlow(mineral-0.42,0.017);
            let pulse=0.59+0.39*cos(time*5.03-p.y*16.0);
            let inner=max(0.0,dot(n,normalize(vec3f(0,0.32,0)-p)));
            col=calcite*shade+ocean*inner*0.56;
            col+=glint*(0.31*line*pulse+0.87*exp(-36.0*abs(p.y-hit.z))*exp(-52.0*length(p.xz-pillars(hit.y,time).xy)));
            break;
        }
        z+=0.47*hit.x;
    }
    for(var j=0;j<11;j++){
        let k=f32(j);
        let c=pillars(k,time);
        let f=fract(time*0.89+0.37*k);
        let y=mix(c.w,c.z,f*f);
        let p=vec3f(c.x,y,c.y);
        let delta=p-ro;
        let drop=fxBall(-delta,rd,0.014);
        if drop.x<drop.y && drop.x<depth {
            depth=drop.x;
            let n=normalize(rd*depth-delta);
            col=fxBrass(n,rd,glint)+ocean*0.63;
        }
        if dot(delta,rd)<depth+0.017 {
            let line=fxTrail(ro,rd,p,p+vec3f(0,0.071*f,0));
            col+=glint*fxGlow(line.x,0.0022)*(1.0-line.y);
            col+=glint*fxStar(delta,rd,0.005);
        }
        let pool=fxPlane(ro,rd,vec3f(0,1,0),c.z+0.009);
        if pool>0.0 && pool<depth {
            let r=length((ro+rd*pool).xz-c.xy);
            col+=glint*fxGlow(r-0.102*f,0.0018)*(1.0-f);
        }
    }
    return col;
}
