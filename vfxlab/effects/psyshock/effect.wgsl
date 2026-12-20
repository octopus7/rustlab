// A repeating pressure pulse. Track both intersections of the moving shell
// and integrate the plasma inside it, leaving gaps in the leading edge.
fn shockRay(o: vec3f,d: vec3f,r: f32,t: f32) -> vec3f {
    let span=fxBall(o,d,r);
    if span.x>span.y {return vec3f(0);}
    var shell=vec3f(0);
    for(var i=0;i<2;i++) {
        let p=(o+d*span[i])/r;
        let wobble=fbm3(p*4.8+vec3f(0,t*1.62,0));
        let layer=abs(p.y+0.12*sin(6.0*atan2(p.x,p.z)+2.0*t)+0.54*(wobble-0.5));
        let rim=1.0-clamp(abs(dot(p,d)),0.0,1.0);
        let edge=fxGlow(layer,0.018)+0.42*fxGlow(layer-0.084,0.007);
        let glare=pow(rim,2.8)*(1.0+0.8*wobble);
        let brightness=(0.52*edge+glare)*smoothstep(0.24,0.61,wobble)+0.066*rim;
        let pigment=mix(vec3f(0.34,0.07,0.73),vec3f(1.0,0.14,0.32),smoothstep(-0.66,0.34,p.y));
        shell+=pigment*brightness*smoothstep(0.0,0.053,1.0-rim);
    }
    return shell;
}

fn thought(o: vec3f,d: vec3f,t: f32,r: f32) -> vec3f {
    let bounds=fxBall(o,d,r*1.36);
    if bounds.x>bounds.y {return vec3f(0);}
    let ds=(bounds.y-bounds.x)/66.0;
    var c=vec3f(0);
    var tr=1.0;
    for(var i=0;i<66;i++) {
        let p=(o+d*(bounds.x+ds*(f32(i)+0.5)))/r;
        let radius=length(p);
        let twist=fxRotate(-t*1.61+2.41*radius+1.16*p.y)*p.xz;
        let seed=vec3f(twist.x,p.y,twist.y);
        let cloud=fbm3(seed*4.6+vec3f(0,0.89*t,0)) - 0.5;
        let field=0.94-radius+0.76*cloud;
        let flare=exp(-97.0*field*field);
        let heat=smoothstep(-0.05,0.85,field);
        let dye=mix(vec3f(0.47,0.008,0.49),vec3f(1.0,0.09,0.25),heat*1.46);
        let plasma=dye + vec3f(0.47,0.23,0.28)*flare + vec3f(0.79,0.70,1.0)*pow(heat,2.3);
        let density=smoothstep(-0.17,0.36,field)*2.7+0.87*flare;
        let a=1.0-exp(-ds/r*density);
        c+=tr*plasma*a;
        tr*=1.0-a;
    }
    return c;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let o=ro-fxCenter-vec3f(0,0.02,0);
    let age=fract(time*0.58);
    let lift=smoothstep(0.0,0.106,age);
    let pulse=lift*(1.0-smoothstep(0.24,0.84,age));
    let radius=0.104+0.044*pulse+0.021*cos(4.0*time);
    let tint=vec3f(0.97,0.12,0.37);
    var color=fxFloor(ro,rd,tint*(0.11+0.23*pulse),0.36);
    let disk=fxRay(-o,rd);
    color+=vec3f(0.23,0.024,0.21)*exp(-19.0*disk*disk);
    color+=thought(o,rd,time,radius);
    let skew=fxRotate(0.32*sin(1.42*time));
    let q=vec3f(skew*o.xy,o.z);
    let v=vec3f(skew*rd.xy,rd.z);
    for(var i=0;i<2;i++) {
        let offset=fract(age+f32(i)*0.5);
        let r=0.111+0.288*(1.0-exp(-4.2*offset));
        color+=shockRay(q,v,r,time)*smoothstep(0.0,0.05,offset)*(1.0-smoothstep(0.32,1.0,offset));
    }
    for(var j=0;j<104;j++){
        let k=f32(j);
        let h=hash21(vec2f(k,2.5));
        let charge=fract(age+0.098*h+select(0.0,0.50,j%2==0));
        let mid=fxPolar(k*2.4+0.14*time);
        let y=hash21(vec2f(k,6.13))*2.0-1.0;
        let spread=vec3f(mid.x*sqrt(1.0-y*y),y,mid.y*sqrt(1.0-y*y));
        let r=0.131+(0.195+h*0.163)*(1.0-exp(-3.7*charge));
        let p=spread*r;
        let offset=p-q;
        let width=0.0019+0.0026*hash21(vec2f(k,8.92));
        let hit=fxTrail(q,v,p,p-spread*(0.043+0.09*h)*(1.0-charge));
        let brightness=(1.0-hit.y)*sin(3.14159*charge)*(1.0-charge);
        let rgb=mix(tint,vec3f(0.25,0.37,1.0),h);
        if j%3==0 && hit.x<0.025 {
            let forward=normalize(spread-v*dot(spread,v)+vec3f(1e-7));
            let along=dot(offset,forward);
            let normal=cross(forward,v);
            let crosswise=dot(offset,normal);
            let shape=abs(along-0.009)+2.65*abs(crosswise);
            let bevel=select(0.77,1.78,crosswise>0.0);
            color+=rgb*bevel*brightness*(1.0-smoothstep(0.012,0.017,shape));
        }
        if hit.x<0.05 {
            color+=rgb*1.66*fxGlow(hit.x,width)*brightness;
            if j%5==0 {color+=vec3f(1.0,0.44,0.6)*fxStar(offset,v,width)*brightness;}
        }
    }
    return color+0.24*vec3f(1.0,0.41,0.66)*pulse*fxStar(-o,rd,0.037);
}
