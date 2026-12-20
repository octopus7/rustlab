fn featherBody(p: vec3f) -> vec2f {
    let k=clamp(p.y/0.298,0.0,1.0);
    let x=p.x-0.073*k*k;
    let z=p.z-0.031*sin(4.1*k);
    let width=0.083*pow(max(0.0,sin(3.14159*k)),0.72);
    let vane=max(abs(x)-width*select(1.1,0.84,x>0),max(0.043-p.y,p.y-0.298));
    let barb=fract(21.0*(p.y-0.61*abs(x)));
    let gaps=0.0031-abs(barb-0.52)*0.036+0.065*(abs(x)-0.061);
    let edge=max(max(vane,gaps),abs(z-0.21*abs(x))-0.0036);
    let shaft=max(length(vec2f(x,z))-0.006*(1.0-k*0.767),max(-0.023-p.y,p.y-0.298));
    return vec2f(min(edge,shaft),select(0.0,1.0,shaft<edge));
}

fn gravityForm(p: vec3f,tip: vec3f,r: mat2x2f) -> vec2f {
    let q=p-tip;
    let feather=featherBody(vec3f(r*q.xy,q.z));
    let weight=length(p-vec3f(0,0.109,0))-0.102;
    let collar=length(vec2f(length(p.xz)-0.098,p.y-0.109))-0.011;
    let hook=length(vec2f(length(p.xy-vec2f(0,0.227))-0.023,p.z))-0.006;
    var hit=vec2f(feather.x*0.65,feather.y);
    if weight<hit.x {hit=vec2f(weight,2);}
    let trim=min(collar,hook);
    if trim<hit.x {hit=vec2f(trim,3);}
    return hit;
}

fn tiedRay(ro0: vec3f,rd0: vec3f,t: f32) -> vec3f {
    let spin=fxRotate(0.48*sin(1.49*t-2.34));
    let ro=vec3f(spin*ro0.xz,ro0.y).xzy;
    let rd=vec3f(spin*rd0.xz,rd0.y).xzy;
    let flap=sin(3.1*t);
    let tip=vec3f(0.121*sin(2.4*t),0.351+0.055*flap,0.046*cos(t*2.1));
    let turn=fxRotate(0.363+0.587*sin(2.61*t-0.59));
    let range=boxRange(ro,rd,vec3f(-0.451,0,-0.168),vec3f(0.468,0.762,0.178));
    var rgb=fxFloor(ro0,rd0,vec3f(0.152,0.041,0.066),0.221);
    var block=8.0;
    var d=range.x;
    for(var i=0;i<113;i++){
        if d>range.y {break;}
        let p=ro+rd*d;
        let hit=gravityForm(p,tip,turn);
        if hit.x<0.00046 {
            let e=vec2f(0.00052,0);
            let n=normalize(vec3f(gravityForm(p+e.xyy,tip,turn).x,gravityForm(p+e.yxy,tip,turn).x,gravityForm(p+e.yyx,tip,turn).x)-hit.x);
            let key=0.58+0.49*max(0.0,dot(n,normalize(vec3f(-0.43,0.81,0.61))));
            let q=turn*(p.xy-tip.xy);
            let line=q.x-0.073*q.y*q.y/0.0888;
            let stripe=0.81+0.18*sin(421.0*(q.y-abs(line)*0.61));
            rgb=mix(vec3f(0.037,0.431,0.719),vec3f(0.431,0.969,1.08),smoothstep(0.02,0.298,q.y))*stripe*key;
            if hit.y==1.0 || (hit.y==0.0 && abs(line)<0.0029) {rgb=vec3f(0.79,0.957,1.09);}
            if hit.y==2.0 {rgb=fxBrass(n,rd,vec3f(0.177,0.176,0.216));}
            if hit.y==3.0 {rgb=fxBrass(n,rd,vec3f(1.161,0.557,0.158));}
            block=d;
            break;
        }
        d+=hit.x*0.78;
    }
    let eye=vec3f(0,0.247,0);
    var prev=eye;
    var energy=0.0;
    for(var i=1;i<=24;i++){
        let u=f32(i)/24.0;
        let shift=vec3f(0.047*cos(7.3*t),-0.053,0.031)*(1.0-flap)*sin(u*3.14159)*0.5;
        let pos=mix(eye,tip,u)+shift;
        let strand=fxTrail(ro,rd,prev,pos);
        if strand.z<block {energy=max(energy,fxGlow(strand.x,0.0029));}
        prev=pos;
    }
    rgb+=vec3f(1.27,0.069,0.076)*energy;
    let u=1.0-fract(t*1.63);
    let shift=vec3f(0.047*cos(7.3*t),-0.053,0.031)*(1.0-flap)*sin(u*3.14159)*0.5;
    let pos=mix(eye,tip,u)+shift;
    rgb+=vec3f(1.56,0.61,0.064)*fxStar(pos-ro,rd,0.006)*sin(u*3.14159);
    for(var j=0;j<21;j++){
        let f=f32(j);
        let age=fract(t*0.67+hash21(vec2f(f,5)));
        let wind=fxPolar(2.4*f+age*3.1);
        let origin=vec3f(wind*(0.072+0.146*age),0.177-0.309*age).xzy+tip*vec3f(1.0-age,1.0,1.0-age);
        if dot(origin-ro,rd)<block {
            rgb+=vec3f(0.144,0.803,1.07)*fxStar(origin-ro,rd,0.00221)*sin(age*3.14);
        }
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (tiedRay(ro, normalize(rd + diagonal), time)
                + tiedRay(ro, normalize(rd - diagonal), time));
}
