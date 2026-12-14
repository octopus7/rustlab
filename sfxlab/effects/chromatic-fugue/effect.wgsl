// Four voices fly the same phrase at quarter-turn intervals.
struct PaperHit {
    normal: vec3f,
    depth: f32,
    edge: f32,
}

fn paperTri(o: vec3f,d: vec3f,a: vec3f,b: vec3f,c: vec3f,previous: PaperHit) -> PaperHit {
    let e=b-a;
    let f=c-a;
    let n=cross(e,f);
    let t=fxPlane(o,d,n,dot(a,n));
    if t<0.0 || t>previous.depth {return previous;}
    let p=o+t*d-a;
    let u=dot(cross(p,f),n)/dot(n,n);
    let v=dot(cross(e,p),n)/dot(n,n);
    let edge=min(1.0-u-v,min(u,v));
    if edge<0.0 {return previous;}
    return PaperHit(normalize(n),t,edge);
}

fn melody(angle: f32, time: f32) -> vec3f {
    let v=fxPolar(angle);
    return vec3f(0.231*v.x,0.12*sin(1.95*angle-0.94*time)+0.037*cos(angle),0.231*v.y);
}

fn fugue(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let o=ro-fxCenter;
    var rgb=fxFloor(ro,rd,vec3f(0.116,0.056,0.13),0.365);
    var best=10.0;
    for(var i=0;i<4;i++){
        let k=f32(i);
        let a=0.94*time+k*1.570796;
        let pos=melody(a,time);
        let u=fxRotate(-a)*(o-pos).xz;
        let v=fxRotate(-a)*rd.xz;
        let pitch=fxRotate(-0.40*cos(1.95*a-0.94*time));
        let q=vec3f(pitch*vec2f(u.y,o.y-pos.y),u.x);
        let d=vec3f(pitch*vec2f(v.y,rd.y),v.x);
        if fxRay(q,d)>0.214 {continue;}
        let tint=0.59+0.40*cos(vec3f(0,-2.0944,2.0944)+1.635*k+0.38);
        let flap=0.27+0.67*sin(5.5*time+k*2.3);
        let crest=vec3f(0.002,0.047,0);
        let belly=vec3f(-0.011,-0.026,0);
        let throat=vec3f(0.063,0,0);
        let neck=vec3f(0.112,0.079,0);
        let beak=vec3f(0.157,0.046,0);
        let back=vec3f(-0.066,0,0);
        let tail=vec3f(-0.159,0.068,0);
        var hit=PaperHit(vec3f(0),best,1.0);
        for(var side=0;side<2;side++){
            let signZ=select(-1.0,1.0,side==1);
            let top=vec3f(0.033,0.014,0.021*signZ);
            let hip=vec3f(-0.038,0.009,0.024*signZ);
            let jaw=vec3f(0.104,0.060,0.009*signZ);
            let elbow=vec3f(0.032,0.072*sin(flap)+0.013,signZ*0.084*cos(flap));
            let tip=vec3f(-0.068,0.184*sin(flap)+0.012,signZ*0.182*cos(flap));
            let trailing=vec3f(-0.067,0.086*sin(flap)-0.019,signZ*0.089*cos(flap));
            hit=paperTri(q,d,belly,back,hip,hit);
            hit=paperTri(q,d,belly,hip,top,hit);
            hit=paperTri(q,d,belly,top,throat,hit);
            hit=paperTri(q,d,crest,top,hip,hit);
            hit=paperTri(q,d,crest,hip,back,hit);
            hit=paperTri(q,d,crest,top,throat,hit);
            hit=paperTri(q,d,hip,back,tail,hit);
            hit=paperTri(q,d,hip,top,tip,hit);
            hit=paperTri(q,d,top,elbow,tip,hit);
            hit=paperTri(q,d,hip,trailing,tip,hit);
            hit=paperTri(q,d,throat,top,neck,hit);
            hit=paperTri(q,d,throat,neck,jaw,hit);
            hit=paperTri(q,d,beak,neck,jaw,hit);
        }
        if hit.depth<best {
            let n=faceForward(hit.normal,d,hit.normal);
            let lit=0.47+0.53*dot(n,normalize(vec3f(-0.52,0.84,0.43)));
            let folded=0.19+0.55*smoothstep(0.01,0.062,hit.edge);
            rgb=mix(tint*1.19,mix(tint,vec3f(1.0),lit*0.44)*lit,folded);
            best=hit.depth;
        }
    }
    for(var i=0;i<4;i++){
        let id=f32(i);
        let angle=0.94*time+id*1.570796;
        let tint=0.59+0.40*cos(vec3f(0,-2.0944,2.0944)+1.635*id+0.38);
        for(var row=0;row<5;row++){
            let y=(f32(row)-2.0)*0.012;
            var last=melody(angle-0.225,time)+vec3f(0,y,0);
            var bestTrail=5.0;
            for(var j=1;j<=14;j++){
                let q=f32(j)/14.0;
                let a=angle-0.225-1.24*q;
                let point=melody(a,time)+vec3f(0,y,0);
                let h=fxTrail(o,rd,last,point);
                if h.z<best {
                    bestTrail=min(bestTrail,h.x/(1.0-0.74*q));
                    if j%4==0 && row==(j/4+i)%5 {
                        let tip=point+vec3f(0,0.039,0);
                        let stem=fxTrail(o,rd,point,tip);
                        rgb+=tint*fxGlow(fxRay(point-o,rd),0.0078);
                        rgb+=tint*0.87*fxGlow(stem.x,0.0024);
                    }
                }
                last=point;
            }
            rgb+=tint*0.54*fxGlow(bestTrail,0.0025);
        }
        for(var h=0;h<13;h++){
            let q=fract(0.98*time+f32(h)*0.61803+0.3*id);
            let a=angle-0.43-1.27*q;
            let s=f32(h)*3.9+id;
            let offset=vec3f(fxPolar(s)*0.048,0.076*sin(s+1.17))*sqrt(q);
            let glint=melody(a,time)+offset.xzy-o;
            if dot(glint,rd)<best {
                rgb+=tint*0.85*(1.0-q)*fxStar(glint,rd,0.0034);
            }
        }
        let p=melody(angle,time)-o;
        if dot(p,rd)<best+0.035 {rgb+=tint*0.135*exp(-91.0*pow(fxRay(p,rd),2.0));}
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(fugue(ro,normalize(rd+0.23*(du+dv)),time)
             + fugue(ro,normalize(rd-0.23*(du+dv)),time));
}
