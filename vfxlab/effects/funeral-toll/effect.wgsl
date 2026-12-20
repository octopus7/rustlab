fn unite(a: vec2f, b: vec2f) -> vec2f {
    return select(a,b,b.x<a.x);
}



fn rimRadius(y: f32) -> f32 {
    let v=clamp((0.077-y)/0.254,0,1);
    return 0.127+0.091*pow(v,3.75);
}

fn belfry(p: vec3f, tilt: f32) -> vec2f {
    let r=length(p.xz);
    let y=p.y;
    let wall=r-rimRadius(y);
    let cone=0.54*max(abs(wall)-0.0095,max(-y-0.174,y-0.078));
    let dome=abs(length(vec2f(r,(y-0.078)*1.6))-0.127)-0.0095;
    let cap=max(dome,0.074-y)*0.61;
    let mouth=length(vec2f(r-0.217,y+0.174))-0.019;
    var h=vec2f(min(cap,cone),1);
    h=unite(h,vec2f(mouth,2));
    let trim=length(vec2f(wall-0.012,abs(y+0.018)-0.074))-0.0092;
    let wire=length(vec2f(wall-0.012,abs(y+0.018)-0.059))-0.0033;
    h=unite(h,vec2f(min(trim,wire)*0.68,2));
    let beads=fxFold(p.xz,18.0);
    let stud=length(vec3f(beads.x-0.137,beads.y,y-0.077))-0.008;
    h=unite(h,vec2f(stud,3));
    let domeMark=fxFold(p.xz,9.0);
    let domeTrim=length(vec2f(dome,domeMark.y))-0.0048;
    h=unite(h,vec2f(max(domeTrim,0.085-y)*0.57,2));
    let crown=length(vec2f(r-0.041,y-0.159))-0.013;
    let handle=length(vec2f(length(p.xy-vec2f(0,0.209))-0.054,p.z))-0.014;
    h=unite(h,vec2f(min(crown,handle),2));
    let striker=vec3f(fxRotate(tilt)*(p.xy-vec2f(0,0.095)),p.z);
    let clapper=length(striker+vec3f(0,0.313,0))-0.055;
    let shaft=fxRod(striker,vec3f(0,0.046,0),vec3f(0,-0.303,0))-0.013;
    h=unite(h,vec2f(shaft,1));
    return unite(h,vec2f(clapper,4));
}

// Engraved skulls and two fragile bands of diamond-shaped inlay.
fn engraving(p: vec3f) -> vec2f {
    let q=fxFold(p.xz,9.0);
    let v=vec2f(abs(q.y),p.y+0.011);
    let head=length(v*vec2f(1,1.09))-0.032;
    let jaw=max(v.x-0.022,abs(v.y+0.025)-0.013);
    let eye=length((v-vec2f(0.012,0))*vec2f(0.94,1.26))-0.009;
    let tooth=abs(fract(v.x*99.0)-0.51)-0.13;
    let mouth=max(tooth*0.01,v.y+0.025);
    let mark=max(min(head,jaw),-min(eye,mouth));
    let filigree=abs(fxFold(p.xz,24.0).y)+0.81*abs(p.y+0.124)-0.013;
    return vec2f(mark,filigree);
}

fn toll(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let phase=time*3.27;
    let tilt=0.363*sin(phase);
    let yaw=0.39+0.19*sin(time*1.15);
    let along=vec3f(cos(yaw),0,-sin(yaw));
    let basis=mat3x3f(along*cos(tilt)+vec3f(0,sin(tilt),0),
        vec3f(0,cos(tilt),0)-along*sin(tilt),vec3f(sin(yaw),0,cos(yaw)));
    let center=vec3f(0,0.366,0)+(vec3f(0,1,0)-basis[1])*0.236;
    let o=(ro-center)*basis/0.78;
    let d=rd*basis;
    let cold=vec3f(0.79,0.138,1.24);
    let gold=vec3f(0.57,0.46,0.61);
    let angle=0.479*sin(phase-0.51);
    let heat=pow(abs(sin(phase-0.51)),8.0);
    let span=fxBall(o,d,0.338);
    var color=fxFloor(ro,rd,cold*(0.117+0.084*heat),0.29);
    var depth=9.0;
    var t=span.x;
    for(var j=0;j<118 && t<span.y;j++){
        let p=o+d*t;
        let h=belfry(p,angle);
        if h.x<0.00048 {
            depth=t;
            let e=vec2f(0.00066,-0.00066);
            let n=normalize(e.xyy*belfry(p+e.xyy,angle).x+e.yyx*belfry(p+e.yyx,angle).x
                +e.yxy*belfry(p+e.yxy,angle).x+e.xxx*belfry(p+e.xxx,angle).x);
            let patina=fbm3(p*21.0);
            let pin=noise3(p*161.0);
            let aged=mix(vec3f(0.076,0.037,0.095),vec3f(0.183,0.12,0.27),smoothstep(0.35,0.91,patina));
            let coat=select(aged,gold,h.y>1.5);
            color=fxBrass(n,d,coat)*(0.61+0.41*pin);
            let inside=max(0.0,dot(n,normalize(vec3f(-p.x,0.013,-p.z))));
            color+=cold*(0.27+0.63*heat)*inside*exp(-9.2*abs(p.y+0.165));
            if h.y==1 && length(p.xz)>0.121 {
                let symbols=engraving(p);
                if abs(p.y+0.018)<0.054 {
                    color=mix(color,vec3f(1.06,0.63,0.28)*(0.78+0.21*pin),1.0-smoothstep(-0.001,0.001,symbols.x));
                    color+=cold*fxGlow(symbols.x,0.0014)*(0.51+0.47*heat);
                }
                color+=cold*fxGlow(symbols.y,0.0017);
            }
            if h.y==3 {color=cold*(0.67+0.54*heat);}
            if h.y==4 {color+=cold*(0.34+0.57*heat);}
            break;
        }
        t+=h.x*0.86;
    }
    let floorT=fxPlane(ro,rd,vec3f(0,1,0),0);
    if floorT>0.0 && floorT<depth*0.78 {
        let p=ro+rd*floorT;
        let q=fxFold(fxRotate(0.69*time)*p.xz,6.0);
        let r=length(q.xy);
        let triangle=abs(q.x*0.5+abs(q.y)*0.866-0.163);
        let mark=fxGlow(r-0.319,0.0018)+fxGlow(r-0.333,0.0024)+fxGlow(triangle,0.0018);
        color+=cold*(0.42+0.25*heat)*mark;
    }
    let source=vec3f(fxRotate(-angle)*vec2f(0,-0.313)+vec2f(0,0.095),0);
    let spark=fxRay(source-o,d);
    let seen=smoothstep(-0.055,-0.019,depth-dot(source-o,d));
    color+=cold*seen*(0.47+heat)*fxGlow(spark-0.052,0.005);
    if dot(source-o,d)<depth+0.084 {
        color+=cold*heat*exp(-38.0*pow(fxRay(source-o,d),2.0))*0.33;
    }
    depth*=0.78;
    // Each toll frees a spirit. The train lags behind the head along
    // the same rising helix, curling back into the mouth of the bell.
    for(var k=0;k<7;k++){
        let id=f32(k);
        let u=fract((phase-0.51)/3.14159*0.23+0.618*id);
        let fade=smoothstep(0.0,0.21,u)*(1.0-smoothstep(0.79,1.0,u));
        let a0=id*fxTau/7.0+0.84*time;
        let orbit=(0.074+0.26*sin(2.17*u))*fxPolar(a0);
        let head=vec3f(orbit.x,0.17-0.099*sin(3.14*u)+0.48*u,orbit.y);
        let tint=mix(vec3f(0.2,0.58,1.16),vec3f(1.13,0.32,0.89),0.5+0.5*cos(id));
        let delta=head-ro;
        let r=0.046+0.009*sin(2.77*id);
        let sphere=fxBall(-delta,rd,r);
        var trail=0.0;
        var prev=head;
        for(var m=1;m<=16;m++){
            let s=f32(m)/16.0;
            let a=max(0.0,u-s*0.31);
            let v=(0.074+0.26*sin(2.17*a))*fxPolar(a0-0.69*s);
            let p=vec3f(v.x,0.17-0.099*sin(3.14*a)+0.48*a-0.047*s,v.y);
            let line=fxTrail(ro,rd,prev,p);
            if line.z<depth {
                trail=max(trail,fxGlow(line.x,0.003+0.032*(1.0-s))*(1.0-s));
            }
            prev=p;
        }
        color+=tint*trail*0.43*fade;
        if dot(delta,rd)<depth {
            color+=tint*fxGlow(fxRay(delta,rd),r)*0.24*fade;
        }
        if sphere.y>0 && sphere.x<depth {
            let n=(sphere.x*rd-delta)/r;
            let v=fxRotate(-a0-1.57+0.31*sin(id))*n.xz;
            let face=vec2f(abs(v.x)-0.36,n.y);
            let eyes=length(vec2f(face.x,face.y*0.57))-0.145;
            let mouth=length(vec2f(v.x,(n.y+0.51)*0.84))-0.136;
            let mask=select(1.0,smoothstep(-0.045,0.051,min(eyes,mouth)),v.y<0.0);
            let rim=pow(clamp(1.0+dot(n,rd),0.0,1.0),1.35);
            let body=tint*(0.47+0.61*rim)+vec3f(0.16,0.26,0.31)*(0.86+0.47*n.y);
            color=mix(color,body*mask,fade);
            if fade>0.23 {depth=sphere.x;}
        }
    }
    for(var j=0;j<47;j++){
        let id=f32(j);
        let u=fract(time*0.41+id*0.618);
        let orbit=fxPolar(id*2.14+u*0.87)*(0.18+0.152*u);
        let delta=vec3f(orbit.x,0.136+0.32*u+0.14*cos(3.79*id),orbit.y)-ro;
        if dot(delta,rd)<depth {
            color+=mix(cold,vec3f(1.02,0.54,0.26),u)*fxStar(delta,rd,0.0026)*sin(3.14159*u);
        }
    }
    return color;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let e=0.24*(dpdx(rd)+dpdy(rd));
    return 0.5*(toll(ro,normalize(rd+e),time)+toll(ro,normalize(rd-e),time));
}
