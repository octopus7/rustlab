fn sq(x: f32) -> f32 {
    return x*x;
}

fn radial(a: f32, radius: f32, y: f32) -> vec3f {
    let v = fxPolar(a)*radius;
    return vec3f(v.x,y,v.y);
}

fn triangle(o: vec3f,d: vec3f,a: vec3f,b: vec3f,c: vec3f) -> vec3f {
    let u=b-a;
    let v=c-a;
    let n=cross(u,v);
    let det=dot(d,n);
    if (abs(det)<0.000001) {return vec3f(-1);}
    let ray=o-a;
    let z=-dot(ray,n)/det;
    let coord=cross(d,ray)/det;
    let h=dot(coord,v);
    let k=-dot(coord,u);
    if (min(h,k)<0.0 || h+k>1.0) {return vec3f(-1);}
    return vec3f(h,k,z);
}


const dusk = vec3f(0.18,0.14,0.32);
const sun = vec3f(1.0,0.48,0.07);
const light = vec3f(1.0,0.92,0.59);
const turquoise = vec3f(0.042,0.81,0.69);

fn vertex(i: f32,k: f32) -> vec3f {
    let h = (i/6.0-0.5)*3.14159265;
    let a = (k+0.146*sign(cos(i*3.14159265)))*fxTau/11.0;
    return radial(a,cos(h),sin(h));
}

fn facet(o: vec3f,d: vec3f,a: vec3f,b: vec3f,c: vec3f,
         id: f32,progress: f32,t: f32,old: vec4f) -> vec4f {
    let normal=normalize((a+b+c)/3.0);
    let seed=hash21(vec2f(id,63.0));
    let u=smoothstep(0.03*seed,0.86+0.14*seed,progress);
    let angle=(0.61+seed*2.83)*u;
    let r=1.96+u*(1.33+0.49*seed);
    let jump=normal*r+vec3f(0,0.44*sin(u*3.14159),0);
    let p=o-jump;
    let spin=fxRotate(angle);
    let roll=fxRotate(angle*1.31);
    let q=vec3f(spin*p.xy,p.z);
    let ray=vec3f(spin*d.xy,d.z);
    let eye=vec3f(roll*q.xz,q.y).xzy;
    let dir=vec3f(roll*ray.xz,ray.y).xzy;
    let size=1.82*(1.0-0.49*u);
    let hit=triangle(eye,dir,(a-normal)*size,(b-normal)*size,(c-normal)*size);
    if (hit.z<0.0 || hit.z>=old.w) {return old;}
    let n=normalize(cross(b-a,c-a));
    let face=select(n,-n,dot(n,dir)>0.0);
    let edge=min(min(hit.x,hit.y),1.0-hit.x-hit.y);
    let shine=pow(max(dot(reflect(dir,face),normalize(vec3f(-0.51,0.67,0.39))),0.0),12.0);
    let key=0.41+0.34*dot(face,normalize(vec3f(-0.61,0.87,0.39)));
    let hue=mix(dusk,turquoise,0.74*u);
    let rim=exp(-sq(edge/0.069));
    let heat=0.52+0.41*seed+0.33*u+0.24*sin(4.41*t+id);
    let color=hue*(0.34+key+0.41*shine)+mix(sun,turquoise,u)*heat*rim+light*shine*0.57;
    return vec4f(color,hit.z);
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let eye=(ro-fxCenter)*10.37;
    let yaw=fxRotate(time*0.47);
    let o=vec3f(yaw*eye.xz,eye.y).xzy;
    let d=vec3f(yaw*rd.xz,rd.y).xzy;
    let phase=fract(time*0.291);
    let open=smoothstep(0.19,0.62,phase)*(1.0-smoothstep(0.68,0.98,phase));
    let shock=exp(-sq((phase-0.47)/0.101));
    let radius=0.79+0.37*open;
    let orb=fxBall(o,d,radius);
    var img=vec4f(fxFloor(ro,rd,sun*(0.19+0.31*open),0.32),1e4);
    if (orb.y>orb.x) {
        let n=normalize(o+d*orb.x);
        let cells=fbm3(n*4.41+vec3f(0,-2.31*time,0));
        let edge=sq(1.0-abs(dot(n,d)));
        let rgb=mix(vec3f(1.0,0.207,0.041),light,0.051+0.68*cells)+sun*edge;
        img=vec4f(rgb,orb.x);
    }
    // Each spherical band separates into independently spinning triangles.
    for (var i=0;i<6;i++) {
        let row=f32(i);
        for (var j=0;j<11;j++) {
            let f=f32(j);
            let a=vertex(row,f);
            let b=vertex(row+1.0,f);
            let c=vertex(row,f+1.0);
            let e=vertex(row+1.0,f+1.0);
            let index=2.0*(row*11.0+f);
            if (i>0) {img=facet(o,d,a,b,c,index,open,time,img);}
            if (i<5) {img=facet(o,d,c,b,e,index+1.0,open,time,img);}
        }
    }
    var rgb=img.rgb;
    let diff=fxRay(o,d);
    rgb+=sun*(0.15+0.37*open)*exp(-sq(diff/(1.38+open)));
    for (var i=0;i<58;i++) {
        let f=f32(i);
        let y=1.0-2.0*(f+0.5)/58.0;
        let v=radial(f*2.39996,sqrt(1.0-y*y),y);
        let seed=hash21(vec2f(f,21));
        let u=fract(phase*3.0+f*0.61803);
        let a=v*(1.11+1.66*u);
        let b=v*(1.56+1.66*u+0.81*seed);
        let streak=fxTrail(o,d,a,b);
        if (streak.z<img.w) {
            let glow=fxGlow(streak.x,0.013+0.031*seed);
            rgb+=mix(sun,light,seed)*glow*open*0.91*sin(3.14159*u);
        }
    }
    let flash=fxStar(-o,d,0.27);
    rgb+=light*flash*shock;
    let ground=fxPlane(o,d,vec3f(0,1,0),-2.68);
    if (ground>0.0 && ground<img.w) {
        let p=o+ground*d;
        let u=clamp((phase-0.26)*2.11,0.0,1.0);
        let ring=fxGlow(length(p.xz)-3.84*u,0.063);
        rgb+=turquoise*ring*sin(u*3.14159);
    }
    for (var i=0;i<67;i++) {
        let f=f32(i);
        let y=1.0-2.0*(f+0.5)/67.0;
        let u=fract(time*0.41+f*0.75487);
        let a=f*2.39996+0.69*u;
        let v=radial(a,sqrt(1.0-y*y),y);
        let p=v*(3.86-u*1.74);
        if (dot(p-o,d)>img.w) {continue;}
        let spark=fxStar(p-o,d,0.026+0.013*cos(f));
        rgb+=mix(sun,turquoise,u)*spark*sin(3.14159*u)*(0.89-0.41*open);
    }
    return rgb;
}
