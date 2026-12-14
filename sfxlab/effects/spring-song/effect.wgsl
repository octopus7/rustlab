fn song(t:f32,a:f32,time:f32)->vec3f {
    let phase=a+time*1.431-t*8.911;
    let r=1.713+0.474*cos(t*6.283)+0.231*sin(t*14.0-2.0*time);
    return vec3f(r*cos(phase),0.371+t*5.857,r*sin(phase));
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let o=10.361*ro;
    let d=rd;
    var col=fxFloor(o,d,vec3f(0.017,0.271,0.327),3.031);
    for(var j=0;j<2;j++){
        let a=f32(j)*3.141593;
        let tint=select(vec3f(0.027,0.627,1.0),vec3f(0.073,1.0,0.593),j==1);
        var p=song(0.0,a,time);
        for(var i=1;i<=94;i++){
            let t=f32(i)/94.0;
            let q=song(t,a,time);
            let m=fxTrail(o,d,p,q);
            let w=sin(t*3.14159);
            let s=0.071+0.091*w;
            if(m.x<0.791){
                let f=0.5+0.5*sin(43.47*t-time*7.78);
                col+=tint*(0.113+0.317*f)*fxGlow(m.x,s*0.461)*w*(1.0-smoothstep(0.371,0.791,m.x));
                col+=tint*0.229*fxGlow(abs(m.x-s),0.016)*w*(1.0-smoothstep(0.371,0.791,m.x));
            }
            p=q;
        }
        for(var k=0;k<13;k++){
            let t=fract(time*0.231+f32(k)/13.0);
            let b=song(t,a,time)*vec3f(1.317,1,1.317);
            let side=vec3f(0.111,0.037,-0.087);
            let c=b+side+vec3f(0,0.511,0);
            let m=fxTrail(o,d,b-side,b+side);
            let n=fxTrail(o,d,b+side,c);
            let f=fxTrail(o,d,c,c+side*1.713-vec3f(0,0.127,0));
            let w=sin(3.14159*t);
            col+=(tint+0.201)*w*w*(fxGlow(m.x,0.071)+fxGlow(min(f.x,n.x),0.023));
        }
    }
    return col;
}
