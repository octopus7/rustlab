fn trailPrint(p: vec2f) -> f32 {
    let toe=(length((p-vec2f(0,0.041))/vec2f(0.051,0.062))-1.0)*0.051;
    let heel=length(max(abs(p-vec2f(0,-0.062))-vec2f(0.027,0.013),vec2f(0)))-0.012;
    return min(toe,heel);
}

fn quietRay(ro:vec3f,rd:vec3f,t:f32) -> vec3f {
    let tint=vec3f(0.447,0.292,1.39);
    var rgb=fxFloor(ro,rd,tint*0.063,0.286);
    for(var i=0;i<5;i++){
        let f=f32(i);
        let x=f-2.0;
        let side=select(-1.0,1.0,i%2==0);
        let age=fract(t*0.417-0.19*f);
        let strength=smoothstep(0.0,0.079,age)*(1.0-smoothstep(0.36,0.94,age));
        let center=vec3f(x*0.123,0.272+x*0.072+side*0.054,side*0.076-0.047*x);
        let across=normalize(vec3f(-0.36+0.12*side,0.0,-1));
        let normal=normalize(vec3f(-0.49+0.11*x,1.0,0.54+0.23*side));
        let forward=normalize(cross(across,normal));
        let acrossPlane=cross(normal,forward);
        for(var layer=0;layer<5;layer++){
            let depth=fxPlane(ro-center,rd,normal,0.003*f32(layer));
            if depth>0.0 {
                let q=ro+rd*depth-center;
                let uv=vec2f(dot(q,acrossPlane),dot(q,forward));
                let distance=trailPrint(uv*1.133);
                let noise=noise3(vec3f(uv*63.0,age*2.7));
                let tread=smoothstep(0.42,0.58,sin(317.0*uv.y+87.0*abs(uv.x)));
                let fade=smoothstep(age-0.231,age+0.183,noise+0.301);
                let shape=(0.21+0.37*tread)*(1.0-smoothstep(-0.001,0.001,distance));
                rgb+=tint*(shape+fxGlow(distance,0.0026))*strength*fade*select(0.124,0.731,layer==4);
            }
        }
        let smoke=fxBall(ro-center,rd,0.182);
        if smoke.x<smoke.y {
            var haze=0.0;
            for(var j=0;j<17;j++){
                let p=ro+rd*(smoke.x+0.021*f32(j))-center;
                let r=length(p.xz);
                let density=fbm3(p*24.0-vec3f(0,age*5.13,0));
                let weight=exp(-r*r*211.0-abs(p.y-0.082*age)*21.0);
                haze+=weight*smoothstep(0.34,0.77,density)*(1.0-smoothstep(0.114,0.171,length(p)));
            }
            rgb+=tint*haze*sin(3.14159*age)*0.177;
        }
        for(var j=0;j<7;j++){
            let k=f32(j);
            let life=fract(k*0.634+age*2.0);
            let p=center+vec3f(fxPolar(f+k*2.41+life)*(0.043+life*0.037),life*0.189).xzy;
            rgb+=vec3f(0.337,0.591,1.16)*fxStar(p-ro,rd,0.0021)*sin(3.14159*life)*strength;
        }
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (quietRay(ro, normalize(rd + diagonal), time)
                + quietRay(ro, normalize(rd - diagonal), time));
}
