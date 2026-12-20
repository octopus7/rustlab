// An icosahedron has 20 triangular face planes. Each up vector points to a
// vertex in that face. Opposite engravings add up to 21.
struct Face {
    n: vec3f,
    up: vec3f,
    value: i32,
}

const faces=array<Face,20>(
    Face(vec3f(-0.0000000, 0.0000000, 1.0000000), vec3f(0.0000000, 1.0000000, 0.0000000), 20),
    Face(vec3f(0.5773503, 0.3333333, 0.7453560), vec3f(0.6454972, 0.3726780, -0.6666667), 7),
    Face(vec3f(0.3568221, 0.8726780, 0.3333333), vec3f(0.9341724, -0.3333333, -0.1273220), 12),
    Face(vec3f(0.9341724, -0.1273220, 0.3333333), vec3f(0.1784110, 0.9756837, -0.1273220), 6),
    Face(vec3f(-0.0000000, -0.6666667, 0.7453560), vec3f(0.0000000, -0.7453560, -0.6666667), 11),
    Face(vec3f(-0.5773503, -0.7453560, 0.3333333), vec3f(0.7557613, -0.6423503, -0.1273220), 13),
    Face(vec3f(0.5773503, -0.7453560, 0.3333333), vec3f(-0.7557613, -0.6423503, -0.1273220), 18),
    Face(vec3f(-0.5773503, 0.3333333, 0.7453560), vec3f(-0.6454972, 0.3726780, -0.6666667), 5),
    Face(vec3f(-0.9341724, -0.1273220, 0.3333333), vec3f(-0.1784110, 0.9756837, -0.1273220), 17),
    Face(vec3f(-0.3568221, 0.8726780, 0.3333333), vec3f(-0.9341724, -0.3333333, -0.1273220), 2),
    Face(vec3f(-0.9341724, 0.1273220, -0.3333333), vec3f(0.3568221, 0.3333333, -0.8726780), 15),
    Face(vec3f(-0.5773503, 0.7453560, -0.3333333), vec3f(-0.1102641, -0.4756837, -0.8726780), 3),
    Face(vec3f(0.5773503, 0.7453560, -0.3333333), vec3f(0.1102641, -0.4756837, -0.8726780), 8),
    Face(vec3f(0.9341724, 0.1273220, -0.3333333), vec3f(-0.3568221, 0.3333333, -0.8726780), 4),
    Face(vec3f(0.0000000, 0.6666667, -0.7453560), vec3f(0.8660254, -0.3726780, -0.3333333), 10),
    Face(vec3f(-0.3568221, -0.8726780, -0.3333333), vec3f(0.4670862, 0.1423503, -0.8726780), 9),
    Face(vec3f(0.3568221, -0.8726780, -0.3333333), vec3f(-0.4670862, 0.1423503, -0.8726780), 19),
    Face(vec3f(-0.5773503, -0.3333333, -0.7453560), vec3f(0.7557613, -0.5636610, -0.3333333), 14),
    Face(vec3f(0.5773503, -0.3333333, -0.7453560), vec3f(-0.7557613, -0.5636610, -0.3333333), 16),
    Face(vec3f(0.0000000, 0.0000000, -1.0000000), vec3f(-0.0000000, -1.0000000, 0.0000000), 1)
);

fn stroke(p: vec2f, a: vec2f, b: vec2f) -> f32 {
    let v=b-a;
    return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.0,1.0));
}

fn digit(p: vec2f, k: i32) -> f32 {
    if k==0 {
        return abs(length(vec2f(p.x,max(abs(p.y)-0.38,0.0)))-0.58);
    }
    if k==1 {
        return min(min(stroke(p,vec2f(-0.43,0.57),vec2f(0.08,0.94)),stroke(p,vec2f(0.08,0.94),vec2f(0.08,-0.92))),
                   stroke(p,vec2f(-0.41,-0.92),vec2f(0.50,-0.92)));
    }
    if k==2 {
        let arc=max(abs(length(p-vec2f(0,0.39))-0.57), -0.71*p.x-p.y+0.23);
        let slash=stroke(p,vec2f(0.46,0.036),vec2f(-0.58,-0.92));
        let foot=stroke(p,vec2f(-0.58,-0.92),vec2f(0.61,-0.92));
        return min(min(arc,slash),foot);
    }
    if k==3 {
        let q=vec2f(p.x,abs(p.y));
        return min(max(abs(length(q-vec2f(0.058,0.47))-0.47),-0.30-q.x),
                   stroke(q,vec2f(-0.48,0.78),vec2f(-0.26,0.83)));
    }
    if k==4 {
        return min(min(stroke(p,vec2f(0.35,0.95),vec2f(-0.63,-0.32)),stroke(p,vec2f(0.35,0.95),vec2f(0.35,-0.97))),
                stroke(p,vec2f(-0.63,-0.32),vec2f(0.6,-0.32)));
    }
    if k==5 {
        let arc=max(abs(length(p-vec2f(-0.023,-0.41))-0.54),-p.x-0.5);
        return min(arc,min(stroke(p,vec2f(-0.46,0.94),vec2f(0.50,0.94)),
                    stroke(p,vec2f(-0.46,0.94),vec2f(-0.51,-0.08))));
    }
    if k==6 || k==9 {
        let q=select(p,-p,k==9);
        return min(abs(length(q-vec2f(0,-0.40))-0.56),stroke(q,vec2f(-0.48,-0.12),vec2f(0.23,0.96)));
    }
    if k==7 {
        return min(stroke(p,vec2f(-0.6,0.92),vec2f(0.57,0.92)),stroke(p,vec2f(0.57,0.92),vec2f(-0.42,-0.94)));
    }
    return abs(length(vec2f(p.x,abs(p.y)-0.475))-0.48);
}

fn dieSkin(uv: vec2f,k: i32, n: vec3f,d: vec3f, p: vec3f, t: f32, luck: f32) -> vec3f {
    // UV is in face-inradius units, so the three edges can use one bevel.
    let edge=1.0-max(-uv.y,dot(vec2f(abs(uv.x),uv.y),vec2f(0.8660254,0.5)));
    let glow=0.57+0.43*sin(t*5.2+f32(k));
    let digits=uv/0.414;
    var mark=digit(digits,k%10);
    if k>9 {
        mark=min(digit(digits+vec2f(0.79,0.0),k/10),digit(digits-vec2f(0.79,0.0),k%10));
    }
    if k==6 || k==9 {
        mark=min(mark,stroke(digits,vec2f(-0.51,-1.42),vec2f(0.51,-1.42)));
    }
    let ray=fxFold(vec2f(uv.y,uv.x),3.0);
    let star=abs(abs(ray.x-1.24)*0.54+abs(ray.y)-0.091);
    let inlay=min(abs(edge-0.15),star);
    let gold=vec3f(1.0,0.62,0.12);
    let dust=fbm3(p*23.0+vec3f(0,0,0.39*t));
    let opal=mix(vec3f(0.025,0.032,0.19),vec3f(0.36,0.09,0.69),smoothstep(0.24,0.77,dust));
    let base=fxBrass(n,d,opal)*(0.49+0.63*dust)+opal*0.30;
    let carved=fxBrass(n,d,gold)*0.72+gold*0.38;
    let bevel=1.0-smoothstep(0.03,0.066,edge);
    var col=mix(base,carved,bevel);
    col+=vec3f(0.57,0.41,0.89)*0.42*fxGlow(inlay,0.013);
    col+=vec3f(0.18,0.29,0.79)*pow(max(0.0,1.0-abs(dust-0.49)*20.0),1.4)*0.47;
    let gild=select(vec3f(0.90,0.69,0.52),vec3f(1.0,0.84,0.38),k==20);
    col=mix(col,gild,1.0-smoothstep(0.061,0.103,mark));
    let strength=select(0.12,0.87*luck,k==20);
    col+=gild*fxGlow(mark,0.08)*(strength+0.047*glow);
    return col;
}

fn throwDie(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let age=fract(time*0.22);
    let spin=smoothstep(0.05,0.382,age);
    let win=smoothstep(0.29,0.38,age)*(1.0-smoothstep(0.83,0.98,age));
    let bounce=sin(spin*3.14159);
    let hop=0.286+0.128*bounce+0.031*sin(6.2831853*age*3.0);
    let center=vec3f(0,hop,0);
    let tumble=fxRotate(2.0*fxTau*spin+0.18+0.14*sin(time*2.37));
    let roll=fxRotate(3.0*fxTau*spin-0.06+0.24*sin(time*1.43));
    let eye=ro-center;
    let a=roll*eye.xz;
    let b=roll*rd.xz;
    let o=vec3f(a.x,tumble*vec2f(eye.y,a.y));
    let d=vec3f(b.x,tumble*vec2f(rd.y,b.y));
    let gold=vec3f(1.0,0.51,0.085);
    var color=fxFloor(ro,rd,vec3f(0.24,0.065,0.37),0.354);
    let ground=fxPlane(ro,rd,vec3f(0,1,0),0);
    if ground>0.0 {
        let groundP=(ro+ground*rd).xz;
        let r=length(groundP);
        let radius=0.19+0.14*smoothstep(0.28,0.57,age);
        color*=1.0-0.86*exp(-r*r*35.0);
        color+=gold*win*(fxGlow(r-radius,0.003)+0.37*fxGlow(r-radius*0.92,0.002));
        let rune=fxFold(fxRotate(time*0.63)*groundP,20.0);
        let tick=abs(rune.y)+max(0.0,abs(radius-0.016-rune.x)-0.018);
        color+=gold*win*fxGlow(tick,0.0027);
    }
    let ir=0.205;
    var near=-1.0;
    var far=8.0;
    var face=0;
    for(var i=0;i<20;i++){
        let n=faces[i].n;
        let nd=dot(n,d);
        let denom=select(nd,0.000001,abs(nd)<0.000001);
        let depth=(ir-dot(n,o))/denom;
        if nd<0.0 && depth>near {near=depth;face=i;}
        if nd>=0.0 {far=min(far,depth);}
    }
    var end=8.0;
    if near < far && near>0.0 {
        let p=o+near*d;
        let f=faces[face];
        let side=cross(f.up,f.n);
        let uv=vec2f(dot(p,side),dot(p,f.up))/0.078303;
        color=dieSkin(uv,f.value,f.n,d,p,time,win);
        end=near;
    }
    let pink=vec3f(0.81,0.18,0.92);
    for(var j=0;j<64;j++) {
        let f=f32(j);
        let seed=hash21(vec2f(f,7));
        let t=fract(time*(0.34+0.39*seed)+f*0.618034);
        let radial=fxPolar(f*2.39996+1.7*t);
        let pos=radial*(0.27+0.17*t);
        let p=vec3f(pos.x,0.039+(0.42+0.25*seed)*t,pos.y);
        let drift=vec3f(radial.x,2.3,radial.y)*0.022;
        let trail=fxTrail(ro,rd,p,p-drift);
        if trail.z<end && trail.x<0.09 {
            let tint=mix(gold,pink,seed);
            let power=sin(3.14159*t)*(0.34+0.80*win+0.47*bounce);
            color+=tint*power*(fxStar(p-ro,rd,0.0018+0.0028*seed)+0.58*fxGlow(trail.x,0.0019)*(1.0-trail.y));
        }
    }
    // A pair of short gold wakes trace the tumbling corners.
    if bounce>0.01 {
        for(var j=0;j<2;j++){
            var start=vec3f(0.0);
            for(var k=0;k<=13;k++){
                let s=f32(k)/13.0;
                let angle=spin*fxTau*2.0 + 3.14159*f32(j)-s*3.1;
                let tip=center+vec3f(cos(angle)*0.32,sin(angle)*0.26,sin(angle)*0.18);
                if k>0 {
                    let hit=fxTrail(ro,rd,start,tip);
                    if hit.z<end {color+=gold*fxGlow(hit.x,0.0033)*bounce*(1.0-s);}
                } else if dot(tip-ro,rd)<end {
                    color+=gold*fxStar(tip-ro,rd,0.006)*bounce;
                }
                start=tip;
            }
        }
    }
    return color;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let dx = dpdx(rd);
    let dy = dpdy(rd);
    return (throwDie(ro,normalize(rd+dx*0.30+dy*0.21),time)
          + throwDie(ro,normalize(rd-dx*0.25+dy*0.26),time)
          + throwDie(ro,normalize(rd-dx*0.02-dy*0.37),time))/3.0;
}
