fn cloakEdge(a: f32, t: f32) -> f32 {
    return 0.155+0.015*cos(8.0*a+0.71*sin(a*4.0+t*2.4))+0.021*sin(4.0*a+t*2.2);
}

fn cloakRadius(h: f32, a: f32, t: f32) -> f32 {
    let fold = 0.032*cos(8.0*a+0.71*sin(a*4.0+t*2.4));
    let delt = max(0.0,0.475-h);
    return 0.099+0.38*delt+fold*delt*3.1+0.033*exp(-145.0*(h-0.415)*(h-0.415));
}

fn cloakForm(p: vec3f, t: f32) -> vec2f {
    let a = atan2(p.x,p.z);
    let r = length(p.xz);
    let stitch = cloakEdge(a,t);
    let width = cloakRadius(p.y,a,t);
    let slit = 0.38*max(0.0,0.416-p.y)-abs(p.x);
    let cloth = max(max(abs(r-width)-0.006,max(stitch-p.y,p.y-0.486)),min(p.z,slit));
    let collar = max(abs(length(p.xz)-0.109)-0.017,abs(p.y-0.48)-0.025);
    let clasp = length(p-vec3f(0,0.449,0.137))-0.027;
    var res = vec2f(cloth*0.56,0.0);
    if collar<res.x {res=vec2f(collar,1);}
    if clasp<res.x {res=vec2f(clasp,2);}
    return res;
}

fn wetRay(ro0: vec3f, rd0: vec3f, time: f32) -> vec3f {
    let r = fxRotate(0.56*sin(1.15*time-1.19));
    let ro = vec3f(r*ro0.xz,ro0.y-0.062).xzy;
    let rd = vec3f(r*rd0.xz,rd0.y).xzy;
    let tint = vec3f(0.049,0.55,1.19);
    var rgb = fxFloor(ro0,rd0,tint*0.153,0.26);
    let ground = fxPlane(ro,rd,vec3f(0,1,0),-0.062);
    let range = boxRange(ro,rd,vec3f(-0.304,0.10,-0.304),vec3f(0.304,0.51,0.304));
    var d = range.x;
    var block = 8.0;
    for(var j=0;j<92;j++){
        if d>range.y {break;}
        let p = ro+rd*d;
        let obj = cloakForm(p,time);
        if obj.x<0.00056 {
            block = d;
            let e = vec2f(0.00068,0.0);
            let n = normalize(vec3f(cloakForm(p+e.xyy,time).x,cloakForm(p+e.yxy,time).x,cloakForm(p+e.yyx,time).x)-obj.x);
            let angle = atan2(p.x,p.z);
            let h = p.y-cloakEdge(angle,time);
            let light = 0.24+0.62*max(0.0,dot(n,normalize(vec3f(0.51,0.56,0.59))));
            let velvet = vec3f(0.075,0.191,0.524)*light;
            let metal = fxBrass(n,rd,vec3f(1.2,0.65,0.17));
            let wet = noise3(vec3f(p.xz*80.0,p.y*11.0+4.3*time));
            rgb = velvet+0.28*fxBrass(n,rd,vec3f(0.16,0.51,0.9));
            if h<0.012 || abs(h-0.02)<0.0018 || obj.y==1.0 || (p.z>0.05 && abs(p.x)<0.38*max(0.0,0.416-p.y)+0.009) {rgb=metal;}
            rgb += vec3f(0.276,0.64,1.0)*smoothstep(0.69,0.95,wet)*0.72;
            if obj.y==2.0 {rgb=tint*(1.1+1.6*light)+0.37*metal;}
            break;
        }
        d+=obj.x*0.89;
    }
    for(var i=0;i<23;i++){
        let a = 0.58+f32(i)*(fxTau-1.16)/22.0;
        let q = fract(1.51*time+f32(i)*0.618);
        let released = time-q/1.51;
        let h = cloakEdge(a,released);
        let center = fxPolar(1.57079632-a)*cloakRadius(h,a,released);
        let life = min(1.0,q*1.65);
        let y = h-(h+0.062)*life*life;
        let tip = vec3f(center,y).xzy;
        let streak = fxTrail(ro,rd,tip,tip+vec3f(0,0.012+0.022*life,0));
        if streak.z<block && q<0.61 {
            rgb+=tint*fxGlow(streak.x,0.0049)*(1.2-streak.y);
            rgb+=vec3f(0.41,0.85,1.12)*fxStar(tip-ro,rd,0.0027);
        }
        if ground>=0.0 && ground<block && q>0.61 {
            let radius = length(ro.xz+ground*rd.xz-center);
            let age = (q-0.61)/0.39;
            rgb+=tint*0.147*fxGlow(radius-age*0.043,0.0017)*(1.0-age);
            rgb+=tint*fxGlow(radius-age*0.084,0.003)*(1.0-age);
        }
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (wetRay(ro, normalize(rd + diagonal), time)
                + wetRay(ro, normalize(rd - diagonal), time));
}
