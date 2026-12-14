fn sq(x: f32) -> f32 {
    return x*x;
}

fn radial(a: f32, radius: f32, y: f32) -> vec3f {
    let v = fxPolar(a)*radius;
    return vec3f(v.x,y,v.y);
}


const aqua = vec3f(0.051,0.81,1.0);
const blue = vec3f(0.067,0.19,0.97);
const iris = vec3f(0.54,0.18,1.0);

// Clip against two hexagonal pyramids and a short central girdle.
// Save the entering face normal so each facet has an exact reflection.
fn gem(o: vec3f,d: vec3f,r: f32,h: f32,level: f32,t: f32,old: vec4f) -> vec4f {
    var near=0.0;
    var far=old.w;
    var n=vec3f(0);
    let slope=0.88*r/h;
    for (var i=0;i<6;i++) {
        let a=f32(i)*fxTau/6.0;
        for (var k=-1;k<=1;k++) {
            let face=radial(a,1.0,slope*f32(k));
            let limit=select(r,r*0.86,k==0);
            let dotDir=dot(face,d);
            let dotEye=limit-dot(face,o);
            if (abs(dotDir)<0.00001) {
                if (dotEye<0.0) {return old;}
                continue;
            }
            let hit=dotEye/dotDir;
            if (dotDir<0.0) {
                if (hit>near) {near=hit;n=normalize(face);}
            } else {
                far=min(far,hit);
            }
            if (far<near) {return old;}
        }
    }
    let p=o+d*near;
    let ray=refract(d,n,0.69);
    let v=reflect(d,n);
    let q=p/vec3f(r,h,r);
    let rim=sq(1.0-abs(dot(n,d)));
    let edge=fxFold(q.xz,6.0);
    let crest=abs(edge.x-0.86);
    let line=min(abs(q.y)-0.159,abs(edge.y)-0.44*edge.x);
    let bevel=exp(-sq((abs(edge.y)-0.57*edge.x)/0.026))+exp(-sq((abs(q.y)-0.159)/0.023));
    let shine=pow(max(0.0,dot(v,normalize(vec3f(-0.28,0.41,0.84)))),16.0);
    let facets=0.5+0.5*sin(dot(v,vec3f(3.72,5.39,2.18))+0.71*t);
    let refraction=fbm3((q+ray*0.71)*3.29-vec3f(0,1.46*t,0));
    let charge=level-q.y+0.069*sin(q.x*4.29+3.15*t);
    let color=mix(blue,aqua,facets)*(0.34+0.76*refraction);
    let empty=vec3f(0.061,0.074,0.18)+iris*0.31*refraction;
    var rgb=mix(empty,color,smoothstep(-0.036,0.041,charge));
    rgb+=vec3f(0.61,0.89,1)*(0.39*rim+0.45*bevel+shine);
    rgb+=aqua*(0.73*exp(-sq(charge/0.042))+0.18*exp(-sq(crest/0.045)));
    rgb+=iris*0.19*exp(-sq(line/0.031));
    return vec4f(rgb,near);
}

fn path(f: f32,u: f32,t: f32) -> vec3f {
    let a=f*2.39996+t*0.91+u*2.79;
    let r=3.56-2.83*u*u;
    return radial(a,r,(1.0-u)*(1.96*sin(f*7.31)-0.09)+0.61*sin(4.1*u+f));
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let eye=(ro-fxCenter)*10.0;
    let yaw=fxRotate(0.61*time);
    let phase=fract(time*0.24);
    let rise=0.257*sin(2.16*time);
    let o=vec3f(yaw*eye.xz,eye.y-rise).xzy;
    let d=vec3f(yaw*rd.xz,rd.y).xzy;
    let level=-0.94+2.11*smoothstep(0.0,0.83,phase)-2.11*smoothstep(0.83,1.0,phase);
    var img=vec4f(fxFloor(ro,rd,blue*0.41,0.24),1e4);
    img=gem(o,d,1.29,2.23,level,time,img);
    var light=vec3f(0);
    for (var i=0;i<15;i++) {
        let f=f32(i);
        let u=fract(f*0.54729+time*0.47);
        let center=path(f,u,time);
        let size=(0.161+0.093*hash21(vec2f(f,7.13)))*sin(3.14159*u);
        let tilt=fxRotate(f*2.61+time*2.17);
        let q=eye-center;
        if (size>0.016 && fxRay(q,rd)<size*2.03) {
            img=gem(vec3f(tilt*q.xy,q.z),vec3f(tilt*rd.xy,rd.z),size,size*1.63,1.41,time,img);
        }
        var last=center;
        var tail=vec3f(0);
        for (var j=1;j<=21;j++) {
            let age=f32(j)/21.0;
            let v=max(0.0,u-0.31*age);
            let p=path(f,v,time-age*0.21);
            let line=fxTrail(eye,rd,last,p);
            if (line.z<img.w+size*0.44) {
                let hue=mix(aqua,iris,age);
                tail=max(tail,hue*fxGlow(line.x,0.022+0.039*(1.0-age))*(1.0-age));
            }
            last=p;
        }
        light+=tail*sin(3.14159*u);
        light+=aqua*fxGlow(fxRay(q,rd),size+0.062)*0.23*sin(3.14159*u);
    }
    var rgb=img.rgb+light;
    let flash=exp(-sq((phase-0.84)/0.059));
    let center=vec3f(0,rise,0);
    rgb+=blue*(0.16+0.31*flash)*exp(-sq(fxRay(center-eye,rd)/2.09));
    rgb+=aqua*fxStar(center-eye,rd,0.24)*flash;
    for (var i=0;i<59;i++) {
        let f=f32(i);
        let age=fract(time*0.39+f*0.75487);
        let theta=2.397*f+time*0.91;
        let v=radial(theta,1.57+1.43*hash21(vec2f(f,19.3)),5.71*age-2.74);
        if (dot(v-eye,rd)>img.w) {continue;}
        rgb+=mix(iris,aqua,age)*fxStar(v-eye,rd,0.021+0.011*cos(f))*sin(3.14159*age);
    }
    return rgb;
}
