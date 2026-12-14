// Each streamer terminates on the same moving sphere that refracts the mist.
fn discharge(eye: vec3f, ray: vec3f, tip: vec3f, t: f32, k: f32) -> vec3f {
    let radial = normalize(tip);
    let axis = normalize(cross(radial, vec3f(0,1,0)));
    let side = cross(axis, radial);
    let seed = vec3f(k * 7.37, 1.3*t, -t*3.45);
    let swell = 0.44 + 0.56 * smoothstep(0.24,0.78,noise3(seed));
    let curl = 3.6*t + k*4.2;
    var start = vec3f(0);
    var wire = 1.0;
    var fork = 1.0;
    var branch = vec3f(0);
    for(var n=1; n<=24; n++) {
        let h = f32(n)/24.0;
        let carrier = seed + vec3f(h*13.0,0,0);
        let jitter = vec2f(noise3(carrier),noise3(carrier.zxy + vec3f(17.2))) - 0.5;
        let wave = fxPolar(curl - h*7.7)*0.023 + jitter*0.059;
        let pos = tip*h + (wave.x*axis+wave.y*side)*sin(h*3.141593);
        let stroke = fxTrail(eye,ray,start,pos);
        wire = min(wire,stroke.x);
        if n==12 { branch=pos; }
        if n>12 && n<22 {
            let u=h-0.5;
            let twig=pos + (axis*sin(k*19.5)+side*cos(k*19.5))*u*0.24;
            fork=min(fork,fxTrail(eye,ray,branch,twig).x+u*0.004);
            branch=twig;
        }
        start=pos;
    }
    let reach = fxRay(tip-eye,ray);
    let core = 1.25*exp(-wire*wire/0.0000033);
    let jet = vec3f(0.23,0.23,1.0)*fxGlow(wire,0.004);
    let split = vec3f(0.69,0.10,0.97)*fxGlow(fork,0.00135);
    let corona = vec3f(1.0,0.099,0.47)*(1.32*exp(-reach*reach/0.00021) + 0.49*exp(-reach*reach/0.0015));
    return swell*(core*vec3f(0.86,0.84,1)+jet+split+corona);
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let t=time;
    let center=fxCenter+vec3f(0.01*cos(t),0.021*sin(2.15*t),0.017*sin(t));
    let eye=ro-center;
    let hue=vec3f(0.31,0.13,1.0);
    let r=0.241 + 0.003*cos(t*3.2);
    var color=fxFloor(ro,rd,hue*0.21,0.31);
    let screenRadius=fxRay(eye,rd);
    color+=hue*0.27*fxGlow(screenRadius-r,0.014);
    let power = 0.032 + 0.006*sin(t*6.0);
    color+=mix(vec3f(0.35,0.53,1),vec3f(1,0.74,0.86),exp(-screenRadius*23.0))*fxGlow(screenRadius,power);
    color+=vec3f(0.45,0.86,1)*0.62*fxStar(-eye,rd,0.013);
    if screenRadius>r+0.20 { return color; }
    let entry=fxBall(eye,rd,r);
    if entry.x<entry.y {
        let p=eye+rd*entry.x;
        let n=p/r;
        let rim=pow(1.0-clamp(-dot(n,rd),0.0,1.0),1.9);
        let glint=pow(max(0.0,dot(reflect(rd,n),normalize(vec3f(-0.62,0.77,0.42)))),46.0);
        let fog=fbm3(p*13.0+vec3f(0,-t*1.4,0));
        color+=hue*0.11 + vec3f(0.55,0.61,1.0)*(rim*(0.62+fog*0.4)+glint*0.69);
        color+=vec3f(0.50,0.057,0.74)*(0.19*exp(-abs(fog-0.5)*22.0));
    }
    for(var j=0;j<14;j++) {
        let k=f32(j);
        let y=(k+0.55)/7.0 - 1.0 + 0.049*sin(0.82*t+k*7.5);
        let phi=k*2.39996 + 0.57*t + 0.29*sin(t*0.99+k);
        let circle=fxPolar(phi)*sqrt(max(0.001,1.0-y*y));
        let tip=r*vec3f(circle.x,y,circle.y);
        for(var n=0;n<3;n++){
            let m=f32(n);
            let life=fract(t*(0.71+0.31*hash21(vec2f(k,m)))+0.33*m+0.79*k);
            let direction=normalize(tip+0.058*vec3f(cos(3.2*k+9*m),0,sin(k+4*m)));
            let spark=tip+direction*0.119*life-vec3f(0,0.077*life*life,0);
            let d=fxTrail(eye,rd,spark,spark-direction*0.009).x;
            color+=vec3f(0.96,0.42,0.85)*(1.0-life)*fxGlow(d,0.0019);
        }
        if fxTrail(eye,rd,vec3f(0),tip).x < 0.185 {
            color+=discharge(eye,rd,tip,t,k);
        }
    }
    return color;
}
