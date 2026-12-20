fn bait(t: f32) -> vec3f {
    return vec3f(0.111*sin(t*2.04),0.455+0.044*cos(3.34*t),0.077*cos(t*1.31));
}

fn pursuer(f: f32, t: f32) -> vec3f {
    let s = t-f*0.14-0.24;
    let a = f*2.094395+0.81*sin(s*1.37);
    let radius = 0.206+0.034*cos(4.72*s);
    return vec3f(fxPolar(a)*radius,0.187+0.049*sin(4.93*s)).xzy+bait(s)*vec3f(0.39,0,0.45);
}

fn enemyRay(ro: vec3f, rd: vec3f, t: f32) -> vec3f {
    let baitPos = bait(t);
    let gold = vec3f(1.61,0.755,0.105);
    var rgb = fxFloor(ro,rd,vec3f(0.161,0.039,0.026),0.25);
    var block = 8.0;
    for(var i=0;i<3;i++){
        let f = f32(i);
        let center = pursuer(f,t);
        let gaze = normalize(baitPos-center+vec3f(0,-0.096,0.38));
        let side = normalize(cross(vec3f(0,1,0),gaze));
        let up = cross(gaze,side);
        let body = fxBall(ro-center,rd,0.084);
        if body.x<body.y && body.x<block {
            let n = normalize(ro+rd*body.x-center);
            let face = vec3f(dot(n,side),dot(n,up),dot(n,gaze));
            let x = abs(face.x);
            let brow = 0.11+0.68*(x-0.329);
            let eye = max(length(vec2f(x-0.37,face.y-0.115))-0.325,face.y-brow);
            let snarl = abs(face.y+0.31+x*0.64);
            let red = mix(vec3f(0.72,0.024,0.024),vec3f(0.48,0.047,0.19),f/2.0);
            let key = max(0.0,dot(n,normalize(vec3f(0.37,0.79,0.52))));
            rgb = fxBrass(n,rd,red)*0.36+red*(0.44+0.49*key);
            if face.z>0.0 {
                if eye<0.0 {rgb = gold*1.31;}
                if snarl<0.044 && x<0.29 {rgb = vec3f(0.072,0.004,0.012);}
            }
            block = body.x;
        }
        for(var j=0;j<2;j++){
            let sign = select(-1.0,1.0,j==1);
            let root = center+sign*side*0.052+up*0.046;
            let apex = center+sign*side*0.112+up*0.072-gaze*0.023;
            for(var k=0;k<14;k++){
                let u = f32(k)/14.0;
                let pos = mix(root,apex,u)+up*(0.06*u*(u-1.0));
                let sphere = fxBall(ro-pos,rd,0.024*(1.0-u));
                if sphere.x<sphere.y && sphere.x<block {
                    let axis = normalize(apex-root);
                    let n = normalize(ro+rd*sphere.x-pos);
                    let normal = normalize(n-axis*dot(n,axis)*0.81);
                    rgb=fxBrass(normal,rd,gold)*0.66+gold*0.16;
                    block=sphere.x;
                }
            }
        }
    }
    let shell = fxBall(ro-baitPos,rd,0.068);
    if shell.x<shell.y && shell.x<block {
        let n = normalize(ro+rd*shell.x-baitPos);
        let ring = abs(abs(n.y)-0.417);
        let enamel = fxBrass(n,rd,vec3f(0.19,0.334,0.91));
        rgb = mix(enamel,fxBrass(n,rd,gold),smoothstep(0.323,0.412,abs(n.y)));
        rgb+=gold*fxGlow(ring,0.039);
        block=shell.x;
    }
    var hoop = 1.0;
    for(var k=0;k<16;k++){
        let a = baitPos+vec3f(0,0.083,0);
        let start = a+vec3f(fxPolar(f32(k)*fxTau/16.0)*0.022,0);
        let end = a+vec3f(fxPolar(f32(k+1)*fxTau/16.0)*0.022,0);
        let line = fxTrail(ro,rd,start,end);
        if line.z<block {hoop=min(hoop,line.x);}
    }
    rgb+=gold*fxGlow(hoop,0.0036);
    for(var i=0;i<3;i++){
        let f = f32(i);
        let center = pursuer(f,t);
        for(var k=0;k<3;k++){
            let u = (f32(k)+1.0)*0.14+0.18;
            let link = mix(baitPos,center,u);
            if dot(link-ro,rd)<block {rgb+=gold*fxGlow(fxRay(link-ro,rd),0.0021)*0.48;}
        }
        let phase = fract(2.18*t+f*0.31);
        let start = mix(baitPos,center,0.19+0.55*phase);
        let chord = fxTrail(ro,rd,start,start+(center-baitPos)*0.147);
        if chord.z<block {
            rgb+=gold*fxGlow(chord.x,0.0023)*sin(3.14*phase)*1.34;
        }
        for(var j=1;j<=8;j++){
            let age = f32(j)/9.0;
            let spot = pursuer(f,t-age*0.59)-vec3f(0,0.082*age,0);
            if dot(spot-ro,rd)<block {
                rgb+=vec3f(1.07,0.045,0.011)*fxGlow(fxRay(spot-ro,rd),0.016*(1.0-age))*(1.0-age);
            }
        }
    }
    rgb+=gold*fxStar(baitPos-ro+vec3f(0.031,0.037,0.058),rd,0.011);
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (enemyRay(ro, normalize(rd + diagonal), time)
                + enemyRay(ro, normalize(rd - diagonal), time));
}
