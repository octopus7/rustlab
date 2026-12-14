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
// Closest approach with a tapered, round branch. Intersect a narrow
// cone body, and close its free ends with spherical caps.
fn branch(eye: vec3f, rd: vec3f, a: vec3f, b: vec3f, r1: f32, r2: f32) -> vec4f {
    let len = length(b-a);
    let y = (b-a)/max(0.0001,len);
    let k = (r2-r1)/max(0.0001,len);
    let o = eye-a;
    let h = dot(y,o);
    let dh = dot(y,rd);
    let u = o-h*y;
    let v = rd-dh*y;
    let base = r1+k*h;
    let aa = dot(v,v)-k*k*dh*dh;
    let bb = dot(u,v)-k*dh*base;
    let cc = dot(u,u)-base*base;
    let discr = bb*bb-aa*cc;
    var hit = vec4f(0.0,0.0,0.0,1e4);
    if (discr > 0.0 && abs(aa)>1e-6) {
        let t = (-bb-sqrt(discr))/aa;
        let at = h+t*dh;
        if (t>0.0 && at>=0.0 && at<=len) {
            hit = vec4f(normalize(u+v*t-y*k*(r1+k*at)),t);
        }
    }
    let start = sphere(eye,rd,a,r1);
    if (start.x<start.y && start.x<hit.w) {
        hit = vec4f(normalize(eye+rd*start.x-a),start.x);
    }
    let end = sphere(eye,rd,b,r2);
    if (end.x<end.y && end.x<hit.w) {
        hit = vec4f(normalize(eye+rd*end.x-b),end.x);
    }
    return hit;
}

fn sphere(eye: vec3f, ray: vec3f, center: vec3f, radius: f32) -> vec2f {
    let q = center - eye;
    let h = dot(q, ray);
    let delta = radius*radius - l2(q - ray*h);
    let s = sqrt(max(delta, 0.0));
    return vec2f(h-s, h+s);
}

fn l2(v: vec3f) -> f32 {
    return dot(v, v);
}


const jade = vec3f(0.051,0.74,0.43);
const citrus = vec3f(0.73,0.98,0.19);
const brass = vec3f(0.93,0.59,0.14);
const wood = vec3f(0.33,0.13,0.063);

fn coil(u: f32,t: f32) -> vec3f {
    let w = 0.71*sin(t*1.8);
    let a = 4.96*3.14159*(u-1.0)+1.23+w;
    let r = 0.54+0.73*sq(2.0*u-1.0)+0.14*sin(14.0*u+2.14*t);
    let height = -2.51+4.42*u+0.21*sin(u*8.72-2.54*t);
    return radial(a,r,height);
}

fn width(u: f32) -> f32 {
    return 0.041+0.238*smoothstep(0.0,0.51,u)-0.091*smoothstep(0.71,1.0,u);
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let eye=(ro-fxCenter)*10.0;
    let tilt=fxRotate(-0.28+0.11*sin(time*1.24));
    let o=vec3f(tilt*eye.xy,eye.z);
    let d=vec3f(tilt*rd.xy,rd.z);
    let pulse=fract(time*0.47);
    var img=vec4f(fxFloor(ro,rd,jade*0.33,0.19),1e4);
    let staff=branch(o,d,vec3f(0,-3.49,0),vec3f(0,2.39,0),0.109,0.236);
    if (staff.w<img.w) {
        let p=o+d*staff.w;
        let n=staff.xyz;
        let grain=fbm3(p*vec3f(21.17,2.73,21.17));
        let key=0.61+0.37*n.x+0.28*n.z;
        let piping=abs(abs(p.y)-2.221);
        var rgb=wood*(key+grain)+brass*fxGlow(grain-0.55,0.042)*0.33;
        if (piping<0.16) {rgb=fxBrass(n,d,brass);}
        let rise=exp(-sq((p.y+3.2-5.91*pulse)/0.34));
        img=vec4f(rgb+jade*rise,staff.w);
    }
    let bloom=0.5+0.5*sin(2.14*time);
    for (var i=0;i<8;i++) {
        let a=f32(i)*fxTau/8.0+0.64*time;
        let angle=0.36+0.86*bloom;
        let x=radial(a+1.570796,1,0);
        let y=radial(a,cos(angle),sin(angle));
        let z=cross(x,y);
        let root=vec3f(0,2.36,0);
        let basis=transpose(mat3x3f(x,y,z));
        let p=basis*(o-root-0.61*y);
        let ray=basis*d;
        let leaf=oval(p,ray,vec3f(0.219,0.681,0.068));
        if (leaf.w<img.w) {
            let v=p+ray*leaf.w;
            let vein=exp(-sq(v.x/0.025));
            let hue=mix(jade,citrus,0.43+0.61*v.y);
            let rim=sq(1.0-abs(dot(leaf.xyz,ray)));
            img=vec4f(hue*(0.68+0.29*abs(leaf.z))+brass*(0.81*vein+0.51*rim),leaf.w);
        }
    }
    var last=coil(0.0,time);
    let end=coil(1.0,time);
    let tangent=normalize(end-coil(0.994,time));
    let headAxis=normalize(vec3f(tangent.x,0.069*cos(time*2.78),tangent.z));
    let side=normalize(cross(vec3f(0,1,0),headAxis));
    let up=cross(headAxis,side);
    let head=end+0.29*headAxis;
    for (var i=1;i<=87;i++) {
        let u=f32(i)/87.0;
        let p=coil(u,time);
        let piece=branch(o,d,last,p,width(u-1.0/87.0),width(u));
        if (piece.w<img.w) {
            let q=o+d*piece.w;
            let n=piece.xyz;
            let along=clamp(dot(q-last,p-last)/dot(p-last,p-last),0.0,1.0);
            let v=u+(along-1.0)/87.0;
            let angle=atan2(n.y,dot(normalize(q.xz),n.xz));
            let scales=pow(0.5+0.5*cos(v*443.0+2.61*cos(6.0*angle)),5.0);
            let key=0.57+0.33*n.y-0.24*n.x;
            let belly=smoothstep(0.16,0.71,-n.y);
            let hue=mix(jade,citrus,belly);
            let pulseGlow=exp(-sq((v-pulse)/0.091));
            let spec=pow(max(0.0,dot(reflect(d,n),normalize(vec3f(-0.47,0.68,0.51)))),21.0);
            let color=hue*(key+0.33*scales)+brass*(0.66*belly+0.86*pulseGlow)+vec3f(spec);
            img=vec4f(color,piece.w);
        }
        last=p;
    }
    let frameHead=transpose(mat3x3f(side,up,headAxis));
    let face=oval(frameHead*(o-head),frameHead*d,vec3f(0.39,0.293,0.56));
    if (face.w<img.w) {
        let n=face.xyz;
        let hue=mix(jade,citrus,smoothstep(0.0,0.71,-n.y));
        let rim=sq(1.0-abs(dot(n,frameHead*d)));
        var color=hue*(0.77+0.26*n.y-0.21*n.x)+brass*rim;
        if (abs(n.y+0.18)<0.049 && n.z>0.17) {color=vec3f(0.03,0.093,0.081);}
        img=vec4f(color,face.w);
    }
    for (var i=-1;i<=1;i+=2) {
        let s=f32(i);
        let pos=head+0.285*s*side+0.14*up+0.247*headAxis;
        let eyeHit=oval(o-pos,d,vec3f(0.109));
        if (eyeHit.w<img.w) {
            let n=eyeHit.xyz;
            var rgb=brass+vec3f(0.26);
            let look=normalize(s*side+headAxis+0.19*up);
            if (dot(n,look)>0.69) {rgb=vec3f(0.027,0.021,0.074);}
            rgb+=vec3f(pow(max(0.0,dot(n,normalize(look+up*0.41))),32.0));
            img=vec4f(rgb,eyeHit.w);
        }
    }
    var rgb=img.rgb;
    let tongue=head+headAxis*0.51-up*0.071;
    let reach=0.21+0.09*sin(9.61*time);
    let fork=tongue+headAxis*reach-up*0.081;
    let lineTongue=fxTrail(o,d,tongue,fork);
    if (lineTongue.z<img.w && lineTongue.x<0.025) {rgb=vec3f(1,0.041,0.16);}
    for (var j=-1;j<=1;j+=2) {
        let tip=fork+headAxis*0.121+side*f32(j)*0.066;
        let point=fxTrail(o,d,fork,tip);
        if (point.z<img.w && point.x<0.018) {rgb=vec3f(1,0.041,0.16);}
    }
    let sun=vec3f(0,2.91+0.28*sin(time*3.21),0);
    let light=smoothstep(-0.54,0.14,img.w-dot(sun-o,d));
    rgb+=brass*light*(0.67*fxGlow(fxRay(sun-o,d),0.41)+fxStar(sun-o,d,0.137));
    for (var i=0;i<79;i++) {
        let j=f32(i);
        let age=fract(j*0.75487+time*0.29);
        let r=1.36+1.03*hash21(vec2f(j,65));
        let p=radial(j*2.39996+age*4.73,r,age*6.42-3.11);
        if (dot(p-o,d)>img.w) {continue;}
        let glow=fxGlow(fxRay(p-o,d),0.023+0.024*sq(sin(j)));
        rgb+=mix(jade,citrus,age)*glow*sin(age*3.14159);
    }
    for (var i=0;i<2;i++) {
        let u=fract(time*0.47+0.5*f32(i));
        let y=5.84*u-3.11;
        let r=1.34+0.56*sin(3.14159*u);
        var prev=radial(0,r,y);
        var glow=vec3f(0);
        for (var k=1;k<=49;k++) {
            let a=f32(k)*fxTau/49.0;
            let q=radial(a,r,y+0.18*sin(a*2.0));
            let line=fxTrail(o,d,prev,q);
            if (line.z<img.w) {
                let phi=a+(line.y-1.0)*fxTau/49.0;
                let flare=pow(0.5+0.5*cos(phi-time*3.47),6.0);
                glow=max(glow,mix(jade,brass,flare)*fxGlow(line.x,0.018+0.041*flare));
            }
            prev=q;
        }
        rgb+=glow*sin(u*3.14159);
    }
    let pulsePos=coil(pulse,time);
    rgb+=citrus*0.47*exp(-sq(fxRay(pulsePos-o,d)/0.59))*sin(3.14159*pulse);
    return rgb;
}
