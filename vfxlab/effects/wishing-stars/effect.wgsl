fn wishOrigin(id:f32)->vec3f {
    let p=fxPolar(id*2.39996)*0.221;
    return vec3f(p.x,0.325+0.149*sin(id*4.11),p.y);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let gold=vec3f(1,0.58,0.08);
    let pearl=vec3f(1.0,0.86,0.54);
    let blue=vec3f(0.18,0.68,1.0);
    let ground=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    let tile=(ro+rd*ground).xz;
    var c=fxFloor(ro,rd,vec3f(0.071,0.054,0.181),0.33);
    for(var i=0;i<5;i++){
        let f=f32(i);
        let age=fract(time*0.322-f/5.0);
        let p=wishOrigin(f)+vec3f(0,0.043*sin(age*fxTau),0);
        let u=age-0.585;
        let size=(0.018+0.067*smoothstep(0.09,0.57,age))*(1-smoothstep(0.0,0.16,u));
        let burst=exp(-23*abs(u));
        let hue=mix(gold,blue,smoothstep(0.50,0.61,age));
        let rot=fxRotate(0.52*sin(time*1.6+f)+0.41*f);
        let a=rot*(ro-p).xz;
        let b=rot*rd.xz;
        let o=vec3f(a.x,ro.y-p.y,a.y);
        let d=vec3f(b.x,rd.y,b.y);
        let depth=fxPlane(o,d,vec3f(0,0,1),0.0);
        if depth>0 && size>0.0001 {
            let q=fxRotate(0.29*sin(f+time)-1.571-u*2.16)*(o+d*depth).xy;
            let petal=fxFold(q,5);
            let edge=0.311*(petal.x-size)+0.951*abs(petal.y);
            if edge<0 {
                let side=select(0.46,1.21,petal.y<0.0);
                c+=hue*side+pearl*(1-smoothstep(0.0,size*0.57,length(q)));
            }
            c+=hue*fxGlow(edge,0.0019)*smoothstep(0.0,0.04,size);
        }
        c+=pearl*fxStar(p-ro,rd,0.011)*(burst*1.6+0.23);
        c+=hue*fxGlow(fxRay(p-ro,rd),0.047)*(0.29+burst);
        if ground>0 {
            let r=length(tile-p.xz);
            c+=hue*(exp(-r*18.0)*(0.38+burst)+fxGlow(r-0.119*age,0.003)*0.64*sin(3.14159*age));
        }
        if u>0 {
            for(var j=0;j<55;j++){
                let k=f32(j);
                let seed=hash21(vec2f(k,0.17+f));
                let r=(1.0-exp(-9*u))*(0.064+0.137*seed);
                let spin=k*2.399+2.24*u+0.6*f;
                let dir=vec3f(cos(spin),sin(spin),hash21(vec2f(k,3.4))*2.0-1.0);
                let normal=normalize(dir);
                let tip=p+normal*r-vec3f(0,u*u*0.63,0);
                let tail=tip-normal*0.037*(1-2.4*u);
                let spark=fxTrail(ro,rd,tip,tail);
                let falloff=(1.0-smoothstep(0.02,0.37,u))*smoothstep(0.0,0.051,tip.y);
                c+=mix(blue,pearl,seed)*falloff*fxGlow(spark.x,0.0025)*(1-spark.y);
            }
        }
    }
    return c;
}
