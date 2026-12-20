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

const emerald = vec3f(0.071,0.67,0.29);
const leaf = vec3f(0.41,0.92,0.19);
const honey = vec3f(1.0,0.69,0.14);
const coral = vec3f(1.0,0.126,0.31);

// Petal bases pivot around a tangent to the flower's local disk.
fn blade(o: vec3f,d: vec3f,a: vec3f,b: vec3f,w: vec3f,width: f32,color: vec3f,old: vec4f) -> vec4f {
    let axis = normalize(b-a);
    let side = normalize(w-axis*dot(w,axis));
    let n = cross(axis,side);
    let basis = mat3x3f(axis,side,n);
    let p = transpose(basis)*(o-(a+b)*0.5);
    let ray = transpose(basis)*d;
    let size = vec3f(0.54*length(a-b),width,width*0.29);
    let hit = oval(p,ray,size);
    if (hit.w>=old.w) {return old;}
    let q = (p+ray*hit.w)/size;
    let normal = basis*hit.xyz;
    let rim = sq(1.0-abs(dot(normal,d)));
    let streak = 0.51+0.49*cos(17.2*q.y+2.4*q.x);
    let vein = exp(-sq(q.y/0.082))*(0.51-0.49*q.x);
    let key = 0.68+0.29*normal.y-0.11*normal.x+0.073*streak;
    let hue = color*(key+0.091*q.x)+honey*(0.42*rim+0.42*vein);
    return vec4f(hue,hit.w);
}

fn plant(o: vec3f,d: vec3f,j: f32,t: f32,old: vec4f) -> vec4f {
    let r = sqrt(j)*0.724;
    let seed = hash21(vec2f(j,6.2));
    let theta = j*2.39996;
    let root = radial(theta,r,-2.37);
    let age = 0.5+0.5*cos(t*1.89-r*1.71+0.42*(seed-0.5));
    let grow = smoothstep(0.093,0.94,age);
    let height = (1.62+1.21*seed+1.79*exp(-sq(r/1.54)))*(0.69+0.51*grow);
    let mid = root+radial(theta+1.7,0.13,height*0.57);
    let stem = normalize(radial(theta+1.19,0.31-0.16*grow,1));
    let bend = (1.0-grow)*(1.68+0.47*seed)+0.33;
    let facing = radial(theta+0.83,1.0,0.0);
    let wind = 0.12*sin(3.41*t+root.x+root.z);
    let axis = normalize(stem*cos(bend)+facing*sin(bend)+vec3f(wind,0,0));
    let neck = mid+stem*height*0.29;
    let tip = neck+axis*(0.31+0.19*seed);
    var img = old;
    let sprout = mix(vec3f(0.089,0.266,0.132),emerald,grow);
    for (var k=0;k<3;k++) {
        let a = select(select(neck,mid,k==1),root,k==0);
        let b = select(select(tip,neck,k==1),mid,k==0);
        let line = fxTrail(o,d,a,b);
        let w = 0.046-0.006*f32(k);
        if (line.x<w && line.z<img.w) {
            let shine = sqrt(max(0.0,1.0-sq(line.x/w)));
            img=vec4f(sprout*(0.51+0.53*shine),line.z);
        }
    }
    for (var k=0;k<3;k++) {
        let f = f32(k);
        let a = theta+f*2.39996;
        let base = mix(root,mid,0.24+0.34*f);
        let end = base+radial(a,0.53+0.28*seed,-0.21+0.71*grow);
        img=blade(o,d,base,end,radial(a+1.57,1,0),0.152+0.061*seed,mix(sprout,leaf,0.44*grow),img);
    }
    let faceX = normalize(cross(axis,vec3f(0.06,0.21,1)));
    let faceZ = cross(axis,faceX);
    let tint = mix(coral,vec3f(1.0,0.53,0.65),seed);
    let flower = mix(vec3f(0.42,0.097,0.28),tint,grow);
    let size = 0.43+0.26*seed;
    let shape = 1.08-0.83*grow;
    for (var k=0;k<8;k++) {
        let angle = theta+f32(k)*fxTau/8.0;
        let side = faceX*cos(angle)+faceZ*sin(angle);
        let end = tip+(side*cos(shape)+axis*sin(shape))*size;
        img=blade(o,d,tip,end,cross(axis,side),size*0.254,flower,img);
    }
    let hit = oval(o-tip-axis*0.051,d,vec3f(size*0.32));
    if (hit.w<img.w) {
        let pollen = 0.59+0.24*noise3(hit.xyz*7.4)+0.32*grow;
        img=vec4f(honey*pollen+vec3f(0.19*hit.y),hit.w);
    }
    return img;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let eye = (ro-fxCenter)*10.0;
    var img = vec4f(studio(rd),1e4);
    let floorZ = fxPlane(eye,rd,vec3f(0,1,0),-2.37);
    if (floorZ>0.0 && floorZ<60.0) {
        let p = (eye+floorZ*rd).xz;
        let r = length(p);
        let soil = fbm(p*5.21)+0.48*noise2(p*39.6);
        let u = 0.5+0.5*cos(time*1.89-r*1.71);
        let grass = mix(vec3f(0.085,0.126,0.104),emerald,u);
        let light = pow(0.5+0.5*cos(time*1.89-r*1.71+0.72),39.0);
        let falloff = 1.0-smoothstep(2.31,4.29,r);
        let rgb = grass*(0.57*soil+0.11)+leaf*light*1.07;
        img=vec4f(img.rgb+rgb*falloff,floorZ);
    }
    for (var i=0;i<22;i++) {img=plant(eye,rd,f32(i),time,img);}
    var rgb = img.rgb;
    for (var i=0;i<89;i++) {
        let f = f32(i);
        let u = fract(time*0.29+f*0.75487);
        let r = 3.49*hash21(vec2f(f,52.0));
        let p = radial(f*2.39+0.71*u,r,u*5.62-2.07);
        if (dot(p-eye,rd)>img.w) {continue;}
        let wave = 0.54+0.46*cos(time*1.89-r*1.71);
        let w = 0.015+0.029*hash21(vec2f(f,6.4));
        rgb+=mix(leaf,honey,u)*fxStar(p-eye,rd,w)*sin(3.14159*u)*wave;
    }
    for (var i=0;i<44;i++) {
        let f = f32(i);
        let u = fract(time*0.69+f*0.75487);
        let r = 3.46*hash21(vec2f(f,52.0));
        let p = radial(f*1.721,r,u*1.87-2.31);
        let line = fxTrail(eye,rd,p,p+vec3f(0,0.43,0));
        if (line.z>img.w) {continue;}
        let wave = pow(0.5+0.5*cos(time*1.89-r*1.71+0.73),3.0);
        rgb+=leaf*fxGlow(line.x,0.018)*sin(3.14159*u)*wave;
    }
    return rgb;
}
