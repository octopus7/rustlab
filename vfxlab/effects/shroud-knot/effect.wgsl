fn effect(ro: vec3f,rd: vec3f,time: f32)->vec3f {
    let o=ro-fxCenter;
    let red=vec3f(1.32,0.092,0.305);
    let violet=vec3f(0.513,0.166,1.128);
    let size=0.119+0.023*sin(time*2.7);
    let hit=fxBall(o,rd,size);
    var depth=8.0;
    var color=fxFloor(ro,rd,red*0.093,0.238);
    if hit.y>0 {
        depth=hit.x;
        let p=o+rd*depth;
        let n=normalize(p);
        let cloudy=fbm3(p*34.0+vec3f(0,time,0));
        color=mix(red,violet,cloudy)*(0.098*cloudy+pow(clamp(1.0+dot(n,rd),0,1),2.7));
    }
    for(var k=0;k<4;k++){
        let id=f32(k);
        var aura=0.0;
        var last=vec3f(0);
        for(var j=0;j<=118;j++){
            let u=f32(j)/118.0;
            let phi=u*fxTau;
            let angle=3.0*phi+id*1.571+time;
            let r=0.223+0.082*cos(angle)+0.018*sin(time*2.7);
            let v=r*fxPolar(2.0*phi+time*0.54);
            let yz=fxRotate(0.61+0.32*sin(time))*vec2f(0.132*sin(angle),v.y);
            let p=vec3f(v.x,yz);
            if j>0 {
                let h=fxTrail(o,rd,last,p);
                if h.z<depth {
                    let weight=0.48+0.39*cos((phi-(1.0-h.y)*fxTau/118.0)*7.0-time*6.0);
                    aura=max(aura,fxGlow(h.x,0.002+0.006*weight)*weight);
                }
            }
            last=p;
        }
        color+=mix(violet,red,id/3.0)*aura;
    }
    for(var i=0;i<85;i++){
        let id=f32(i);
        let u=fract(id*0.739+time*0.43);
        let r=0.382-0.288*u;
        let v=r*fxPolar(id*2.409+u*2.73);
        let p=vec3f(v.x,r*0.58*sin(id*15.46),v.y);
        if dot(p-o,rd)<depth {
            color+=mix(red,vec3f(0.82,0.61,1.22),u)*fxStar(p-o,rd,0.0032)*sin(u*3.14159);
        }
    }
    return color;
}
