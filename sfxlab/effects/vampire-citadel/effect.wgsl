fn unite(a: vec2f, b: vec2f) -> vec2f {
    return select(a,b,b.x<a.x);
}



fn tower(p: vec3f, radius: f32, height: f32) -> vec2f {
    let side=fxFold(p.xz,8);
    let wall=max(side.x-radius,p.y-height);
    let roof=max((side.x-radius*1.29+(p.y-height)*0.427)*0.81,height-p.y);
    let molding=max(abs(side.x-radius)-0.009,abs(p.y-height+0.014)-0.01);
    let lower=max(abs(side.x-radius)-0.005,abs(p.y-height*0.67)-0.004);
    let vane=length(p-vec3f(0,height+radius*2.99,0))-0.0067;
    var h=vec2f(wall,1);
    h=unite(h,vec2f(roof,2));
    h=unite(h,vec2f(min(lower,molding),3));
    h=unite(h,vec2f(vane,4));
    let y=p.y-height+0.062;
    let window=max(max(abs(side.y)-0.008,y+abs(side.y)*1.43-0.028),-0.023-y);
    let glass=max(window,abs(side.x-radius)-0.0019);
    return unite(h,vec2f(glass*0.62,5));
}

fn fortress(p: vec3f) -> vec2f {
    var h=tower(p-vec3f(-0.054,0,-0.04),0.066,0.439);
    h=unite(h,tower(p-vec3f(-0.157,0,0.012),0.047,0.366));
    h=unite(h,tower(p-vec3f(0.052,0,-0.021),0.048,0.345));
    h=unite(h,tower(p-vec3f(0.142,0,0.061),0.042,0.253));
    h=unite(h,tower(p-vec3f(-0.12,0,0.122),0.036,0.249));
    h=unite(h,tower(p-vec3f(0.069,0,0.146),0.038,0.222));
    let keep=fxBox(p-vec3f(-0.032,0.19,0.021),vec3f(0.114,0.112,0.092))-0.006;
    let gable=max(max(0.69*abs(p.x+0.032)+p.y-0.396,abs(p.z-0.016)-0.12),0.303-p.y);
    let gate=fxBox(p-vec3f(-0.023,0.14,0.121),vec3f(0.093,0.082,0.052));
    let portal=max(max(abs(p.x+0.022)-0.032,p.y+abs(p.x+0.022)*1.22-0.197),abs(p.z-0.172)-0.004);
    h=unite(h,vec2f(min(keep,gate),1));
    h=unite(h,vec2f(gable*0.74,2));
    h=unite(h,vec2f(portal*0.61,5));
    let arch=length(vec2f(p.x+0.032,p.y-0.259))-0.023;
    h=unite(h,vec2f(max(arch,abs(p.z-0.12)-0.003),5));
    let q=fxFold(p.xz+vec2f(0.016,-0.02),11.0);
    let rock=0.69*(q.x-0.242+abs(p.y-0.064)*0.79);
    h=unite(h,vec2f(max(rock,p.y-0.093),6));
    return h;
}

fn night(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let turn=fxRotate(-0.29+0.117*cos(time*1.02));
    let a=turn*ro.xz;
    let b=turn*rd.xz;
    let o=vec3f(a.x,ro.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let red=vec3f(1.14,0.067,0.066);
    let amber=vec3f(1.19,0.45,0.086);
    let nightBlue=vec3f(0.108,0.112,0.311);
    let moon=vec3f(0.118+0.053*cos(0.69*time),0.444+0.036*sin(0.87*time),-0.181);
    let tangent=fxRay(moon-o,d);
    var color=fxFloor(ro,rd,red*0.136,0.317);
    color+=red*(0.49*fxGlow(tangent-0.153,0.013)+0.21*exp(-15.3*tangent*tangent));
    var depth=9.0;
    let moonRay=fxBall(o-moon,d,0.153);
    if moonRay.y>0 {
        depth=moonRay.x;
        let n=(o+d*depth-moon)/0.153;
        let phase=fxRotate(time*0.119)*n.xz;
        let mare=fbm3(vec3f(phase,n.y)*4.79);
        let ridge=fbm3(n*17.0+vec3f(mare));
        color=red*(0.34+0.74*mare)+amber*0.51*ridge*ridge;
        color+=amber*pow(clamp(1.0+dot(n,d),0,1),1.91);
    }
    let span=boxRange(o,d,vec3f(-0.281,0,-0.261),vec3f(0.229,0.667,0.284));
    var t=span.x;
    for(var k=0;k<152 && t<min(depth,span.y);k++){
        let p=o+d*t;
        let h=fortress(p);
        if h.x<0.00039 {
            depth=t;
            let e=vec2f(0.00063,-0.00063);
            let n=normalize(e.xyy*fortress(p+e.xyy).x+e.yyx*fortress(p+e.yyx).x
                +e.yxy*fortress(p+e.yxy).x+e.xxx*fortress(p+e.xxx).x);
            let key=max(0.0,dot(n,normalize(vec3f(-0.49,0.83,0.41))));
            let light=max(0.0,dot(n,normalize(moon-p)));
            let damage=fbm3(p*58.0);
            let rim=pow(clamp(1.0+dot(n,d),0,1),2.1);
            let wall=vec3f(0.217,0.231,0.356)*(0.41+0.59*key);
            color=wall*(0.57+0.61*damage)+red*light*0.27;
            if h.y==1 {
                let row=floor(55.0*p.y);
                let mortar=min(abs(fract(p.y*55.0)-0.5),abs(fract((p.x+p.z)*29.0+0.5*row)-0.5));
                color*=0.76+0.24*smoothstep(0.0,0.108,mortar);
            }
            if h.y==2 {
                let tile=abs(fract(63.0*p.y)-0.5);
                color=nightBlue*(0.61+0.64*key+0.34*tile)+red*light*0.35;
            }
            if h.y==3 {color=fxBrass(n,d,vec3f(0.21,0.108,0.101));}
            if h.y==4 {color=amber;}
            if h.y==5 {
                let fire=fbm3(p*63.0-vec3f(0,time*3.7,0));
                color=amber*(0.68+0.74*fire)+red*0.32;
                if p.z>0.166 {color*=0.29+0.71*smoothstep(0.074,0.18,abs(fract(p.x*94.0)-0.5));}
                if length(p-vec3f(-0.032,0.259,0.12))<0.028 {
                    let flower=fxFold(p.xy-vec2f(-0.032,0.259),8.0);
                    let tracery=max(0.0,min(abs(flower.y),abs(length(flower.xy)-0.014)));
                    color*=0.19+0.84*smoothstep(0.00065,0.0022,tracery);
                }
            }
            if h.y==6 {color=nightBlue*(0.14+0.81*damage+0.26*key);}
            color+=red*rim*0.39;
            break;
        }
        t+=h.x*0.72;
    }
    // A sliver of cloud drifts over the base, following the shape of the hill.
    let fog=boxRange(o,d,vec3f(-0.41,0,-0.41),vec3f(0.41,0.23,0.41));
    let width=min(fog.y,depth)-fog.x;
    if width>0 {
        let ds=width/39.0;
        for(var k=0;k<39;k++){
            let p=o+d*(fog.x+(f32(k)+0.5)*ds);
            let r=length(p.xz);
            let q=fxRotate(time*0.71+r*4.73)*p.xz;
            let haze=fbm3(vec3f(9.4*q,p.y*14.0-time*0.77));
            let fall=(1.0-smoothstep(0.244,0.402,r))*(1.0-smoothstep(0.048,0.22,p.y));
            color+=mix(nightBlue,vec3f(0.72,0.054,0.174),haze)*smoothstep(0.29,0.81,haze)*fall*ds*5.11;
        }
    }
    // A patrol of bats beats scalloped wings at different frequencies.
    for(var j=0;j<21;j++){
        let id=f32(j);
        let phi=id*2.38+time*(0.87+0.34*sin(id*3.711));
        let orbit=fxPolar(phi)*(0.239+0.116*hash21(vec2f(id,3.71)));
        let bird=vec3f(orbit.x,0.354+0.168*cos(id*1.31)+0.043*cos(2.0*phi),orbit.y);
        let right=normalize(vec3f(orbit.x,0,orbit.y));
        let forward=cross(right,vec3f(0,1,0));
        let flap=0.33+0.93*sin(11.74*time+id);
        let size=0.036+0.034*hash21(vec2f(id,1.17));
        let body=fxBall(o-bird,d,0.158*size);
        if body.y>0.0 && body.x<depth {
            depth=body.x;
            color=vec3f(0.141,0.052,0.173);
        }
        for(var side=0;side<2;side++){
            let s=select(1.0,-1.0,side==1);
            let axis=s*right*cos(flap)+vec3f(0,sin(flap),0);
            let n=cross(axis,forward);
            let z=fxPlane(o-bird,d,n,0);
            if z<0 || z>=depth {continue;}
            let p=(o+z*d-bird)/size;
            let x=dot(p,axis);
            let y=dot(p,forward);
            let cut=0.22*sqrt(max(0.0,1.0-pow(abs(fract(x*3.0)-0.5)*2.0,2.0)));
            let edge=0.34-0.73*(x-0.52)*(x-0.52);
            if x>=0.0 && x<1.0 && y<edge && y>edge-(0.68+0.13*x)*(1.0-x)+cut*(1.0-x) {
                depth=z;
                color=vec3f(0.106,0.039,0.184)+red*0.51*fxGlow(y-edge,0.064);
                color+=vec3f(0.154,0.092,0.38)*fxGlow(abs(fract(x*3.0)-0.5)-0.5,0.064);
            }
        }
    }
    for(var j=0;j<59;j++){
        let id=f32(j);
        let u=fract(time*0.19+id*0.618);
        let ring=fxPolar(id*1.691+u*2.81)*(0.232+0.134*hash21(vec2f(id,1.5)));
        let delta=vec3f(ring.x,0.596*u,ring.y)-o;
        if dot(delta,d)<depth {
            color+=mix(red,amber,u)*fxGlow(fxRay(delta,d),0.0024)*sin(u*3.14159);
        }
    }
    return color;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let e=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(night(ro,normalize(rd+e),time)+night(ro,normalize(rd-e),time));
}
