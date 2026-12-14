fn sq(x: f32) -> f32 {
    return x*x;
}

fn radial(a: f32, radius: f32, y: f32) -> vec3f {
    let v = fxPolar(a)*radius;
    return vec3f(v.x,y,v.y);
}

// Intersect a world ray with a scaled local sphere. Return its outward
// unit normal and the entry depth, or a large distance on a miss.
fn oval(o: vec3f, d: vec3f, scale: vec3f) -> vec4f {
    let p = o/scale;
    let v = d/scale;
    let t = -dot(p,v)/dot(v,v);
    let q = p+t*v;
    let k = 1.0-dot(q,q);
    if (k<=0.0) {return vec4f(0,0,0,1e4);}
    let z = t-sqrt(k/dot(v,v));
    return vec4f(normalize((p+z*v)/scale),z);
}

const jade=vec3f(0.063,0.91,0.61);
const teal=vec3f(0.041,0.49,0.57);
const gold=vec3f(0.97,0.66,0.121);
const white=vec3f(0.97,1.0,0.81);

fn rayColor(o: vec3f,d: vec3f,i: f32,t: f32) -> vec3f {
    let h=hash21(vec2f(i,13.76));
    let a=i*2.399964+t*0.51;
    let altitude=0.99-1.98*i/106.0;
    let n=radial(a,sqrt(1.0-altitude*altitude),altitude);
    let side=radial(a+1.570796,1.0,0.0);
    let roll=fxRotate(i+1.14*t)*vec2f(1,0);
    let tangent=side*roll.x+cross(n,side)*roll.y;
    let basis=transpose(mat3x3f(tangent,cross(n,tangent),n));
    let phase=fract(t*0.49+0.57-0.293*h);
    let scale=sin(phase*3.14159);
    let expansion=1.0-sq(1.0-phase);
    let radius=0.41+(2.93+0.66*h)*expansion;
    let lengthV=0.98*scale*(1.0-0.56*h);
    let tip=n*radius;
    let base=n*(radius-1.73*lengthV);
    let line=fxTrail(o,d,base,tip);
    let tint=mix(jade,gold,pow(h,3.0));
    var rgb=tint*fxGlow(line.x,0.021+0.018*h)*scale*(0.048+0.19*line.y);
    if(line.x>0.53 || scale<0.01){return rgb;}
    let axis=vec3f(0.081+0.089*h,0.061,0.59+0.129*h)*scale;
    let q=basis*(o-0.48*base-0.52*tip);
    let v=basis*d;
    let gem=oval(q,v,axis);
    if(gem.w<100.0){
        let p=(q+gem.w*v)/axis;
        let edge=abs(p.x)+abs(p.z)*0.91;
        let crease=exp(-sq(p.x/0.059));
        let shiver=pow(abs(dot(gem.xyz,v)),3.0);
        let mask=1.0-smoothstep(0.96,1.07,edge);
        rgb+=(mix(teal,tint,0.53+0.46*p.z)+white*(0.41*crease+0.18*shiver))*mask*scale*0.57;
    }
    let spark=fxStar(tip-o,d,0.012+0.022*h);
    rgb+=white*spark*scale*0.57*(1.0-smoothstep(0.19,0.53,line.x));
    return rgb;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let eye=(ro-fxCenter)*10.0;
    let u=fract(time*0.49+0.424);
    let flash=exp(-sq((u-0.13)/0.061));
    let origin=vec3f(0,0.28*sin(time*3.11),0);
    let o=eye-origin;
    var rgb=fxFloor(ro,rd,teal*(0.21+0.51*flash),0.23);
    let d=fxRay(o,rd);
    let s=0.36+0.44*sq(cos(3.14159*u));
    rgb+=teal*fxGlow(d,s*1.64)*0.46;
    rgb+=jade*fxGlow(d-s,0.071)*0.86+gold*fxGlow(d,s)*0.71;
    rgb+=white*fxStar(-o,rd,0.069+0.219*flash);
    for(var i=0;i<107;i++){
        rgb+=rayColor(o,rd,f32(i),time);
    }
    for(var k=0;k<3;k++){
        let j=f32(k);
        let v=fract(u+j/3.0);
        let tilt=0.39*sin(time*1.33+j*2.094);
        let normal=radial(j*2.094+0.71*time,sin(tilt),cos(tilt));
        let z=fxPlane(o,rd,normal,-2.19+2.49*v);
        if(z<=0.0){continue;}
        let p=o+rd*z;
        let r=length(p-normal*dot(normal,p));
        let ring=r-0.39-3.34*v;
        let wave=atan2(p.z,p.x)*21.0+time*5.21;
        let veil=fxGlow(ring,0.032)+0.49*fxGlow(ring+0.17*sin(wave),0.021);
        rgb+=mix(gold,jade,v)*veil*sin(v*3.14159)*0.73;
    }
    return rgb;
}
