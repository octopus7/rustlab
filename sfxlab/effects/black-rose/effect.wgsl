fn unite(a: vec2f, b: vec2f) -> vec2f {
    return select(a,b,b.x<a.x);
}



// The corolla consists of six staggered whorls. Each curls away from
// the axis at its own rate, revealing a succession of darker layers.
fn bloom(p: vec3f, open: f32) -> vec2f {
    let r=length(p.xz);
    var hit=vec2f(0.71*(length(vec2f(r,(p.y+0.094)*1.41))-0.084),8);
    for(var j=0;j<6;j++){
        let layer=f32(j);
        let u=layer*0.2;
        let count=4.0+layer;
        let phi=layer*2.3999-1.41*p.y;
        let local=fxFold(fxRotate(phi)*p.xz,count);
        let s=atan2(local.y,local.x)*count/3.141593;
        let length0=0.24-0.078*u-0.039*u*open;
        let a=(p.y+0.121)/length0;
        let v=clamp(a,0,1);
        let base=0.004+0.011*layer;
        let uncurl=0.022+u*(0.089+0.084*open);
        let curvature=0.67*v+0.33*v*v+0.091*sin(5.1*v);
        let edge=base+curvature*uncurl+0.019*pow(v,4.0);
        let twist=0.018*s*(0.37+0.63*v);
        let ridge=0.015*s*s+0.002*sin(5.3*s+v*3.1);
        let contour=r-edge-twist-ridge;
        let tip=1.0-0.216*s*s+0.022*cos(7.71*s+layer);
        let ends=max(-a,a-tip)*length0;
        let shell=max(abs(contour)-0.0034,ends);
        let d=max(shell,(abs(s)-0.972)*max(0.007,r)*3.141593/count);
        hit=unite(hit,vec2f(d*(0.45-0.16*u),layer));
    }
    let core=length((p-vec3f(0,0.004,0))*vec3f(1,0.445,1))-0.041;
    return unite(hit,vec2f(core*0.84,6));
}

fn thorn(p: vec3f) -> vec2f {
    let u=clamp(p.y/0.367,0,1);
    let x=p.x-0.047*sin(3.14159*u);
    let radius=0.013+0.009*u;
    let stem=max(length(vec2f(x,p.z))-radius,abs(p.y-0.1965)-0.1965);
    let k=round(clamp((p.y-0.074)/0.056,0.0,4.0));
    let point=x*cos(3.14159*k);
    let barb=length(vec2f(p.y-0.074-0.056*k-0.42*point,p.z))-0.015+0.25*point;
    var h=vec2f(min(stem,max(barb,-point))*0.62,8);
    for(var j=0;j<2;j++){
        let side=select(1.0,-1.0,j==1);
        let a=side*(p.x-0.043)/0.213;
        let l=clamp(a,0,1);
        let y=0.129+0.056*f32(j)+0.036*sin(3.83*l)+0.084*l;
        let z=p.z-0.073*side*l;
        let vein=abs(z)+0.002*cos(172.0*a);
        let leaf=max(abs(p.y-y-0.53*abs(z))-0.004,vein-0.074*sin(3.141593*l));
        h=unite(h,vec2f(max(leaf,(abs(a-0.5)-0.5)*0.17)*0.51,9));
    }
    return h;
}

fn rose(p: vec3f, basis: mat3x3f, open: f32) -> vec2f {
    let bud=(p-vec3f(0,0.434,0))*basis;
    return unite(bloom(bud,open),thorn(p));
}

fn wilt(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let rotation=fxRotate(0.42*sin(time*0.71));
    let xz=rotation*ro.xz;
    let v=rotation*rd.xz;
    let o=vec3f(xz.x,ro.y,xz.y);
    let d=vec3f(v.x,rd.y,v.y);
    let lift=0.95+0.12*cos(time*1.36);
    let basis=mat3x3f(vec3f(1,0,0),vec3f(0,cos(lift),sin(lift)),vec3f(0,-sin(lift),cos(lift)));
    let open=0.56+0.44*cos(time*1.68-2.63);
    let garnet=vec3f(0.86,0.029,0.136);
    let indigo=vec3f(0.163,0.041,0.46);
    let green=vec3f(0.063,0.41,0.323);
    let span=boxRange(o,d,vec3f(-0.34,0,-0.339),vec3f(0.34,0.761,0.34));
    var color=fxFloor(ro,rd,indigo*0.42,0.32);
    let floorT=fxPlane(o,d,vec3f(0,1,0),0);
    if floorT>0.0 {
        let floorP=o+floorT*d;
        let q=fxFold(fxRotate(time*0.26)*floorP.xz,9);
        let v=length(q.xy);
        let drop=length(vec2f((q.x-0.109)*0.45,q.y))-0.038;
        color+=indigo*0.42*fxGlow(v-0.123,0.028);
        color+=garnet*(0.51*fxGlow(drop,0.002)+0.24*fxGlow(v-0.207,0.0016));
        color+=garnet*0.56*fxGlow(v,0.039);
    }
    var t=span.x;
    var depth=9.0;
    for(var k=0;k<257 && t<span.y;k++){
        let p=o+t*d;
        let hit=rose(p,basis,open);
        if hit.x<0.00037 {
            depth=t;
            let e=vec2f(0.00052,-0.00052);
            let n=normalize(e.xyy*rose(p+e.xyy,basis,open).x+e.yyx*rose(p+e.yyx,basis,open).x
                +e.yxy*rose(p+e.yxy,basis,open).x+e.xxx*rose(p+e.xxx,basis,open).x);
            let rim=pow(clamp(1.0+dot(n,d),0,1),1.2);
            let key=max(0.0,dot(n,normalize(vec3f(-0.43,0.71,0.63))));
            let grain=fbm3(p*49.0);
            let q=(p-vec3f(0,0.434,0))*basis;
            if hit.y<=6 {
                let layer=hit.y;
                let count=4.0+layer;
                let phi=layer*2.3999-1.41*q.y;
                let f=fxFold(fxRotate(phi)*q.xz,count);
                let s=atan2(f.y,f.x)*count/3.141593;
                let y=(q.y+0.121)/(0.24-0.078*layer*0.2-0.039*layer*0.2*open);
                let tip=1.0-0.216*s*s+0.022*cos(7.71*s+layer);
                let vein=pow(0.5+0.5*cos(s*41.0+q.y*19.0+2.3*grain),5.0);
                let shade=mix(indigo,garnet,0.69-0.101*layer);
                color=shade*(0.16+0.57*key+0.19*grain+0.094*vein)*clamp(y,0.2,1.0);
                color+=garnet*(0.24*rim+0.16*smoothstep(0.81,1.0,y));
                color+=vec3f(0.83,0.15,0.41)*fxGlow(tip-y,0.014)*0.39;
                if hit.y==6 {
                    let bud=0.5+0.5*cos(7.0*atan2(q.z,q.x)+127.0*length(q.xz));
                    color=garnet*(0.31+0.37*key+0.4*rim+0.29*bud);
                }
            } else {
                color=green*(0.21+0.46*key+0.21*grain)+indigo*rim;
                if p.y>0.294 && q.y> -0.109 {color=indigo*0.29+garnet*0.26*key;}
                if hit.y==9 {
                    let side=select(1.0,-1.0,p.x>0.043);
                    let a=side*(p.x-0.043)/0.213;
                    let z=p.z-0.073*side*a;
                    let line=abs(fract(a*11.0-abs(z)*17.0)-0.5);
                    color+=vec3f(0.21,0.79,0.49)*(0.49*fxGlow(z,0.0025)+0.23*fxGlow(line,0.044));
                }
            }
            break;
        }
        t+=hit.x*0.94;
    }
    // Falling petals are curved parabolic sheets. Intersect their two roots
    // analytically so the curled rim remains visible from the reverse side.
    for(var j=0;j<13;j++){
        let id=f32(j);
        let age=fract(time*0.22+id*0.618);
        let phase=id*1.597+age*2.47;
        let radius=0.154+0.18*sin(age*1.94)+0.039*sin(id*3.1);
        let mid=vec3f(cos(phase)*radius,0.526-0.48*age,sin(phase)*radius);
        let across=normalize(vec3f(cos(phase),0.53*sin(id*2.34+age*5.1),sin(phase)));
        let axis=normalize(cross(across,vec3f(0,1,0)));
        let tilt=5.46*age+id;
        let along=axis*cos(tilt)+cross(across,axis)*sin(tilt);
        let frame=mat3x3f(across,along,cross(across,along));
        let a=(o-mid)*frame;
        let ray=d*frame;
        let A=ray.x*ray.x*9.0+ray.y*ray.y*3.0;
        let B=18.0*a.x*ray.x+6.0*a.y*ray.y-ray.z;
        let C=9.0*a.x*a.x+3.0*a.y*a.y-a.z;
        let det=B*B-4.0*A*C;
        if det<0.0 || A<0.00001 {continue;}
        for(var k=0;k<2;k++){
            let z=(-B+select(-1.0,1.0,k==1)*sqrt(det))/(2.0*A);
            if z<0.0 || z>depth {continue;}
            let p=a+ray*z;
            let u=p.y/0.041;
            let mask=length(vec2f(p.x/0.033,u+0.17*exp(-20100.0*p.x*p.x)))-0.29*u;
            let fade=smoothstep(0.0,0.21,age)*(1.0-smoothstep(0.84,1.0,age));
            if mask>fade {continue;}
            depth=z;
            let n=normalize(vec3f(-18.0*p.x,-6.0*p.y,1));
            let key=abs(dot(n,ray));
            color=mix(indigo,garnet,0.54+0.34*u)*(0.34+0.52*key);
            color+=vec3f(0.84,0.12,0.36)*fxGlow(mask-fade,0.056)*0.39;
        }
    }
    for(var j=0;j<69;j++){
        let id=f32(j);
        let u=fract(time*0.29+id*0.618);
        let orbit=fxPolar(id*2.23+u*2.91)*(0.217+0.172*hash21(vec2f(id,7.1)));
        let delta=vec3f(orbit.x,0.67*u,orbit.y)-o;
        if dot(delta,d)<depth {
            color+=mix(garnet,vec3f(1.21,0.66,0.39),u)*fxGlow(fxRay(delta,d),0.0029)*sin(3.14159*u);
        }
    }
    return color;
}
fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let e=0.24*(dpdx(rd)+dpdy(rd));
    return 0.5*(wilt(ro,normalize(rd+e),time)+wilt(ro,normalize(rd-e),time));
}
