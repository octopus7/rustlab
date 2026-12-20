fn rustLevel(c: vec2f, t: f32) -> f32 {
    let oxidize = 0.331+0.402*sin(t*1.47-1.85);
    let scatter = hash21(c+11.21);
    return clamp(oxidize+0.42*(scatter-0.5)-0.089*c.y-0.073*c.x,0.0,1.0);
}

fn rustMesh(p: vec3f, t: f32) -> vec3f {
    var best = vec3f(12.0,0,0);
    let q = vec3f(p.x,p.y-0.42*p.x*p.x,p.z-0.87*p.x*p.x+0.049*sin(8.4*p.y+2.3*t));
    for(var j=0;j<2;j++){
        let offset = vec2f(0.5*f32(j),f32(j));
        let pitch = vec2f(0.077,0.037);
        let cell = clamp(round((q.xy/pitch-offset)/vec2f(1,2))*vec2f(1,2)+offset,vec2f(-3,-6)+offset,vec2f(3,6)-offset);
        let c = q-vec3f(pitch*cell,0.0);
        let ring = vec3f(c.x,fxRotate(select(-0.56,0.53,j==1))*c.yz);
        let rust = rustLevel(cell,t);
        let gap = max(0.0,rust-0.821)*6.22;
        let open = 1.0-smoothstep(-0.049,0.049,c.y);
        let wire = 0.0072*(1.0-0.3*rust-gap*open);
        let d = length(vec2f(length(ring.xy)-0.035,ring.z))-wire;
        if d<best.x {best=vec3f(d,rust,cell.y);}
    }
    return best;
}

fn decayRay(ro0: vec3f, rd0: vec3f, t: f32) -> vec3f {
    let turn = fxRotate(0.69*sin(1.2*t-1.95));
    let o = ro0-vec3f(0,0.314,0.01);
    let ro = vec3f(turn*o.xz,o.y).xzy;
    let rd = vec3f(turn*rd0.xz,rd0.y).xzy;
    let range = boxRange(ro,rd,vec3f(-0.31,-0.27,-0.11),vec3f(0.31,0.321,0.19));
    var rgb = fxFloor(ro0,rd0,vec3f(0.096,0.047,0.021),0.256);
    var block = 8.0;
    var d = range.x;
    for(var i=0;i<103;i++){
        if d>range.y {break;}
        let p = ro+rd*d;
        let wire = rustMesh(p,t);
        if wire.x<0.00045 {
            block = d;
            let e = vec2f(0.00048,0.0);
            let n = normalize(vec3f(rustMesh(p+e.xyy,t).x,rustMesh(p+e.yxy,t).x,rustMesh(p+e.yyx,t).x)-wire.x);
            let speck = noise3(p*239.0);
            let patina = 0.6*noise3(p*84.0)+0.4*speck;
            let amount = smoothstep(0.41,0.65,wire.y+0.76*(patina-0.5));
            let steel = fxBrass(n,rd,vec3f(0.43,0.66,0.91));
            let light = 0.35+0.65*max(0.0,dot(n,normalize(vec3f(-0.4,0.73,0.67))));
            let crust = mix(vec3f(0.206,0.037,0.014),vec3f(1.17,0.45,0.083),speck)*light;
            rgb = mix(steel,crust,amount);
            rgb+=vec3f(0.98,0.313,0.021)*amount*(1.0-amount)*3.6;
            break;
        }
        d+=0.64*wire.x;
    }
    for(var i=0;i<57;i++){
        let f = f32(i);
        let x = (hash21(vec2f(f,4))-0.5)*0.49;
        let phase = fract(1.31*t+0.61*f);
        let h = -0.034-0.12*hash21(vec2f(3,f));
        let power = rustLevel(vec2f(x/0.077,h/0.037),t);
        let point = vec3f(x+0.024*sin(t*3.0+f),h-0.17*phase*phase,0.039+0.083*sin(f*2.4));
        if dot(point-ro,rd)<block {
            let spark = fxRay(point-ro,rd);
            rgb+=vec3f(0.91,0.31,0.069)*fxGlow(spark,0.0027)*power*sin(phase*3.14);
        }
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let dx = 0.242 * dpdx(rd);
    let dy = 0.242 * dpdy(rd);
    return 0.25 * (decayRay(ro, normalize(rd + dx + dy), time)
                 + decayRay(ro, normalize(rd + dx - dy), time)
                 + decayRay(ro, normalize(rd - dx + dy), time)
                 + decayRay(ro, normalize(rd - dx - dy), time));
}
