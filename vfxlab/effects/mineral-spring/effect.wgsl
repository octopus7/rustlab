fn basin(k:f32)->vec4f{
    let x=0.023-0.027*k+0.046*cos(2.87*k);
    let z=0.051-0.079*k;
    return vec4f(x,z,0.077+0.105*k,0.286-0.056*k);
}

fn calcite(p:vec3f,t:f32)->vec3f{
    var hit=vec3f(5.0,0,0);
    let weather=0.041*(noise3(vec3f(17.0*p.xz,1.8*p.y))-0.55)+0.008*noise3(p*42.0);
    for(var i=0;i<4;i++){
        let k=f32(i);
        let bowl=basin(k);
        let u=p.xz-bowl.xy;
        let y=p.y-bowl.z;
        let r=length(u*vec2f(0.97,1.07))+weather-bowl.w;
        let rim=0.008+0.008*noise3(vec3f(23.0*p.xz,k));
        let wall=max(r+0.054*y,y-rim);
        let rock=max(wall,min(-0.028-r,0.047+y))-0.004;
        let liquid=max(r+0.018,y-0.003*cos(120.0*r-7.6*t));
        if min(rock,liquid)<hit.x {
            hit=vec3f(min(rock,liquid),select(1.0,2.0,liquid<rock),k);
        }
    }
    return hit;
}

fn shadePool(p:vec3f,d:vec3f,hit:vec3f,t:f32)->vec3f{
    let e=vec2f(0.001,-0.001);
    let n=normalize(e.xyy*calcite(p+e.xyy,t).x+e.yyx*calcite(p+e.yyx,t).x
        +e.yxy*calcite(p+e.yxy,t).x+e.xxx*calcite(p+e.xxx,t).x);
    let sun=normalize(vec3f(-0.63,0.67,0.39));
    let bowl=basin(hit.z);
    let r=length(p.xz-bowl.xy);
    let vein=fbm3(p*vec3f(23,84,23));
    let stone=mix(vec3f(0.74,0.51,0.32),vec3f(1.0,0.97,0.83),smoothstep(0.18,0.65,vein));
    let groove=0.084*cos(221.0*p.y+2.28*noise3(p*17.0));
    let bounce=0.53+0.51*max(0.0,dot(n,sun));
    var col=stone*(bounce+groove)*(0.74+0.28*noise3(p*201.0));
    if hit.y>1.5 {
        let sky=reflect(d,n);
        let shimmer=noise3(p*43.0+vec3f(0,t,0));
        let shine=pow(max(0.0,dot(sky,normalize(vec3f(-0.17,0.69,-0.56)))),13.0);
        let color=mix(vec3f(0.016,0.35,0.47),vec3f(0.24,0.93,0.87),0.51*r/bowl.w+0.47*shimmer);
        col=color+vec3f(0.56,0.78,0.81)*(shine+0.18*max(0.0,sky.y));
        col+=vec3f(0.42,0.66,0.68)*fxGlow(r-bowl.w+0.047,0.006)*shimmer;
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let bounds=boxRange(ro,rd,vec3f(-0.43,0,-0.43),vec3f(0.43,0.46,0.43));
    var col=fxFloor(ro,rd,vec3f(0.031,0.19,0.19),0.39);
    let jade=vec3f(0.22,0.93,0.84);
    let foam=vec3f(0.69,1.0,0.95);
    var depth=6.0;
    var z=bounds.x;
    for(var j=0;j<99 && z<bounds.y;j++){
        let p=ro+z*rd;
        let hit=calcite(p,time);
        if hit.x<0.00034 {
            depth=z;
            col=shadePool(p,rd,hit,time);
            break;
        }
        z+=hit.x*0.55;
    }
    for(var i=1;i<4;i++){
        let k=f32(i);
        let b=basin(k);
        let lower=basin(max(k-1.0,0.0));
        let dir=normalize(lower.xy-b.xy+vec2f(0.003,0.036));
        let lateral=vec2f(-dir.y,dir.x);
        for(var j=0;j<21;j++){
            let f=f32(j)/20.0;
            let seed=hash21(vec2f(k,f));
            let local=dir*(b.w-0.029)+lateral*(f-0.5)*0.079;
            let base=vec3f(b.x+local.x,b.z,b.y+local.y);
            let push=vec3f(dir.x,0,dir.y)*(0.079+seed*0.021+0.006*sin(9.0*time+3.1*seed+5.8*f));
            let lip=base+push*0.47+vec3f(0,0.023,0);
            let arc=base+push*0.84+vec3f(0,0.016,0);
            let foot=base+push+vec3f(0,-0.112,0);
            let mist=foot+vec3f(0,0.014+0.008*sin(15.0*time+19.0*seed),0);
            if dot(mist-ro,rd)<depth+0.003 {
                col+=foam*fxGlow(fxRay(mist-ro,rd),0.0042+0.004*seed)*0.17;
            }
            let a=fxTrail(ro,rd,base,lip);
            let b1=fxTrail(ro,rd,lip,arc);
            let c=fxTrail(ro,rd,arc,foot);
            let stream=select(select(c,b1,b1.x<c.x),a,a.x<min(c.x,b1.x));
            if stream.z<depth && stream.x<0.017 {
                let x=stream.x;
                let p=ro+rd*stream.z;
                let flow=noise3(vec3f(p.xz*97.0,(p.y+0.63*time)*14.0));
                let opacity=exp(-x*x*51000.0)*(0.18+0.43*flow);
                col=mix(col,mix(jade,foam,seed+flow*0.24),opacity);
            }
        }
    }
    let top=basin(3.0);
    for(var j=0;j<87;j++){
        let k=f32(j);
        let phase=hash21(vec2f(k,17));
        let f=fract(time*(0.81+0.41*phase)+hash21(vec2f(41,k)));
        let theta=fxPolar(2.41*k+0.41*time);
        let side=top.xy+theta*(0.013+f*(0.047+0.095*phase));
        let h=f*(1.0-f)*(0.38+0.68*phase);
        let at=vec3f(side.x,top.z+h,side.y);
        if dot(at-ro,rd)>=depth {continue;}
        let radius=0.0023+0.0041*phase;
        let dist=fxRay(at-ro,rd);
        col+=mix(jade,foam,phase)*fxGlow(dist,radius)*0.53;
        col+=jade*0.009*exp(-20.5*dist);
    }
    return col;
}
