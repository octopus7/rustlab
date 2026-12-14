fn film(x:f32)->vec3f {
    return 0.5+0.5*cos(vec3f(0.0,2.094395,4.18879)+x);
}
fn soap(n:vec3f,d:vec3f,t:f32,hue:f32)->vec4f {
    let c=clamp(-dot(n,d),0.0,1.0);
    let r=reflect(d,n);
    let density=fbm3(vec3f(n.xz*1.96,n.y*3.48+0.617*t)+hue);
    let phase=5.77*density+12.01*c+2.51*n.y+hue;
    let color=mix(film(phase),film(phase*1.452+2.69),0.32);
    let edge=pow(1.0-c,2.11);
    let annulus=exp(-29.0*abs(c-0.32));
    let glint=pow(max(0.0,dot(r,normalize(vec3f(-0.72,0.793,0.322)))),19.0);
    let shine=pow(max(0.0,dot(r,normalize(vec3f(0.69,0.411,0.648)))),69.0);
    let horizon=exp(-13.0*abs(r.y+0.137))*0.431;
    let value=color*(0.224+0.38*abs(n.y)+0.75*edge+0.462*annulus);
    let gloss=vec3f(0.946,0.957,1.0)*(0.667*edge+1.41*glint+0.612*shine+horizon);
    return vec4f(value+gloss,0.259+0.528*edge+0.179*density);
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let o=10.21*ro;
    var col=fxFloor(o,rd,vec3f(0.097,0.146,0.341),2.73);
    if(rd.y< -0.0001){
        let p=o.xz-rd.xz*o.y/rd.y;
        let r=length(p);
        let n=fbm(p*5.41+0.36*time);
        let wave=0.5+0.5*cos(16.2*r-5.89*time+n*4.671);
        let hue=vec3f(0.039,0.139,0.261)+0.633*film(1.77*r+2.18*n-time*0.87);
        col+=hue*exp(-0.13*r*r)*(0.24*n+0.84*pow(wave,6.0));
    }
    var glow=vec3f(0);
    var front=100.0;
    var layer=vec4f(0);
    for(var i=0;i<23;i++){
        let k=f32(i);
        let seed=hash21(vec2f(k,41.12));
        let cycle=fract(time*(0.187+0.086*seed)+0.618034*k);
        let rise=min(1.0,cycle/0.84);
        let burst=max(0.0,(cycle-0.84)/0.16);
        let angle=k*4.221+2.137*rise+0.32*sin(1.49*time+k);
        let spread=(0.858+1.721*hash21(vec2f(k,5.74)))*(0.54+0.64*rise);
        let xz=fxPolar(angle)*spread;
        let y=0.19+rise*(4.89+1.21*hash21(vec2f(k,7.4)));
        let center=vec3f(xz.x,y,xz.y);
        let rad=(0.173+0.653*seed*seed)*smoothstep(0.0,0.182,rise)*(0.837+0.421*rise);
        let gap=fxRay(center-o,rd);
        if(gap>rad+1.01+2.98*burst){continue;}
        let hue=6.283185*seed;
        if(burst<=0.0 && rad>0.001){
            let hit=fxBall(o-center,rd,rad);
            if(hit.x<hit.y){
                let n=normalize(o+rd*hit.x-center);
                let pane=soap(n,rd,time,hue);
                if(hit.x<front){
                    col=col*(1.0-layer.w)+layer.xyz;
                    layer=pane;
                    front=hit.x;
                } else {
                    col=col*(1.0-pane.w)+pane.xyz;
                }
            }
            let halo=fxGlow(gap-rad,0.019);
            glow+=(vec3f(0.104,0.176,0.231)+film(hue+time)*0.221)*halo;
        } else if(burst>0.0){
            let r=rad+1.261*burst;
            for(var j=0;j<22;j++){
                let z=f32(j);
                let a=fxPolar(2.399963*z+hue);
                let h=1.0-2.0*(z+0.5)/22.0;
                let v=a*sqrt(max(0.0,1.0-h*h));
                let p=center+vec3f(v.x,h,v.y)*r-vec3f(0,2.14*burst*burst,0);
                let delta=p-o;
                let d=fxRay(delta,rd);
                if(d<0.88){
                    let tint=vec3f(0.252)+film(hue+0.331*z)*0.616;
                    glow+=tint*fxGlow(d,0.029)*(1.0-burst);
                }
            }
        }
    }
    col=col*(1.0-layer.w)+layer.xyz;
    for(var i=0;i<78;i++){
        let k=f32(i);
        let u=fract(time*0.317+0.618034*k);
        let xz=fxPolar(k*5.127+0.52*time)*(1.56+1.293*sin(17.2*k));
        let p=vec3f(xz.x,6.28*u,xz.y);
        let delta=p-o;
        let r=fxRay(delta,rd);
        if(r<0.73 && dot(delta,rd)<front){
            glow+=(vec3f(0.442)+0.491*film(k))*fxStar(delta,rd,0.023)*sin(3.14159*u);
        }
    }
    return col+glow;
}
