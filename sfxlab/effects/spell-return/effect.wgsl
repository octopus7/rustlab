fn returnArc(s: f32, spin: f32) -> vec3f {
    let offset = abs(s);
    let bend = sin(2.62*s);
    return vec3f(-0.044-0.34*offset,0.334+0.24*bend,0.22*s*sin(spin+2.4*offset));
}

fn wardCells(uv: vec2f) -> vec2f {
    let unit = vec2f(1.0,1.73205);
    let b = fract(uv/unit)-0.5;
    let a = fract(uv/unit+0.5)-0.5;
    let p = abs(select(b,a,length(a*unit)<length(b*unit)))*unit;
    let edge = 0.5-max(p.x,dot(p,vec2f(0.5,0.8660254)));
    return vec2f(edge,length(p));
}

fn deflectRay(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let cycle = time*0.674+0.183;
    let phase = fract(cycle)-0.5;
    let hit = vec3f(-0.044,0.334,0);
    let spin = floor(cycle)*2.4+1.3;
    let center = hit + vec3f(0.339,0,0);
    let pulse = exp(-19.0*abs(phase));
    let cool = vec3f(0.058,0.676,1.12);
    let warm = vec3f(1.38,0.059,0.47);
    var col = fxFloor(ro,rd,warm*0.043+cool*(0.069+pulse*0.16),0.28);
    let shell = fxBall(ro-center,rd,0.339);
    if shell.x<shell.y {
        for(var z=0;z<2;z++){
            let dist = select(shell.y,shell.x,z==1);
            let p = ro+rd*dist-center;
            if p.x> -0.109 {continue;}
            let n = p/0.339;
            let q = fxRotate(0.27*time)*p.yz;
            let edge = p.x+0.115;
            let wave = acos(clamp(-n.x,-1.0,1.0));
            let cell = wardCells(q*15.8);
            let flare = fxGlow(wave-4.81*max(phase,0.0),0.057)*exp(-phase*phase*29.0);
            let rim = pow(1.0-abs(dot(n,rd)),2.0);
            let line = fxGlow(cell.x,0.018);
            let seal = fxFold(q,12.0);
            let clasp = max(abs(seal.x-0.299)+abs(seal.y)*0.56-0.012,abs(seal.y)-0.038);
            col*=0.81;
            col+=cool*(0.054+0.43*rim+line*(0.20+1.12*flare)+0.41*flare);
            col+=vec3f(0.49,0.93,1.17)*(fxGlow(edge,0.0036)+0.62*fxGlow(clasp,0.0028));
        }
    }
    let age = phase*1.84;
    let tip = returnArc(age,spin);
    let hue = mix(warm,cool,smoothstep(-0.024,0.037,phase));
    let fade = 1.0-smoothstep(0.338,0.497,abs(phase));
    for(var k=0;k<4;k++){
        var prev = tip;
        let f = f32(k);
        var best = 0.0;
        var tint = hue;
        for(var j=1;j<=24;j++){
            let v = f32(j)/24.0;
            let u = age-0.53*v;
            let axis = returnArc(u,spin);
            let offset = fxPolar(14.0*v+f*2.09-3.0*time)*0.027*sin(3.14159*v);
            let cur = axis+select(vec3f(0),vec3f(0,offset),k<3);
            let strand = fxTrail(ro,rd,prev,cur);
            let width = select(0.011,0.0031,k<3);
            let brightness = fxGlow(strand.x,width)*(1.0-v)*(1.0-smoothstep(0.78,0.982,abs(u)));
            if brightness>best {best=brightness;tint=mix(warm,cool,smoothstep(-0.02,0.02,u));}
            prev = cur;
        }
        col+=tint*best*fade;
    }
    col+=hue*fade*(fxStar(tip-ro,rd,0.012)*1.16+fxGlow(fxRay(tip-ro,rd),0.018)*1.34);
    col+=vec3f(0.57,0.69,0.62)*fade*fxStar(tip-ro,rd,0.0082);
    col+=vec3f(0.64,0.84,1.0)*pulse*(fxStar(hit-ro,rd,0.019)+fxGlow(fxRay(hit-ro,rd),0.028));
    let dt = max(phase,0.0);
    for(var i=0;i<32;i++){
        let a = f32(i)*2.4;
        let drift = vec3f(-0.13-0.66*hash21(vec2f(a,18)),fxPolar(a)*(0.65+0.41*sin(a*4.6)));
        let cur = hit+dt*drift-vec3f(0,dt*dt,0);
        let spark = fxTrail(ro,rd,cur-0.041*drift,cur);
        col+=cool*fxGlow(spark.x,0.0019)*spark.y*smoothstep(0.0,0.039,dt)*(1.0-smoothstep(0.087,0.31,dt));
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (deflectRay(ro, normalize(rd + diagonal), time)
                + deflectRay(ro, normalize(rd - diagonal), time));
}
