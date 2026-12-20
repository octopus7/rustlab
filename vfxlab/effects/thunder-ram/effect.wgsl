const coat=vec3f(0.066,0.12,0.23);
const gold=vec3f(0.99,0.54,0.117);
const sky=vec3f(0.14,0.63,1);

fn beast(p:vec3f)->vec2f {
    let x=abs(p.x);
    let q=vec3f(x,p.y,p.z);
    let forehead=length(vec3f(p.x,p.y*0.87,p.z))-0.147;
    let face=length(vec3f(p.x,(p.y+0.077)*0.61,(p.z-0.081)*0.813))-0.101;
    let muzzle=length(vec3f(p.x*0.85,p.y+0.166,p.z-0.184))-0.062;
    let nose=length(vec3f(p.x*0.54,p.y+0.153,p.z-0.237))-0.027;
    let nostril=length((q-vec3f(0.027,-0.147,0.26))*vec3f(0.84,1,1))-0.0077;
    let cheek=fxRod(q,vec3f(0.079,-0.014,0.07),vec3f(0.121,-0.09,-0.018))-0.057;
    let chin=fxRod(q,vec3f(0.021,-0.159,0.124),vec3f(0.01,-0.269,0.033))-(0.045+p.y*0.119);
    let earFrame=fxRotate(-0.49)*vec2f(x-0.189,p.y-0.049);
    let ear=length(vec3f(earFrame.x*0.41,earFrame.y,p.z+0.09))-0.048;
    var hit=vec2f(min(min(forehead,face),min(ear,min(cheek,chin))),1);
    if muzzle<hit.x {hit=vec2f(muzzle,2);}
    if nose<hit.x {hit=vec2f(nose,3);}
    if nostril<hit.x {hit=vec2f(nostril,4);}
    let brow=fxRod(q,vec3f(0.043,0.032,0.146),vec3f(0.123,0.066,0.082))-0.021;
    let temple=length(vec3f(x-0.096,p.y-0.101,p.z+0.014))-0.069;
    if min(brow,temple)<hit.x {hit=vec2f(min(brow,temple),5);}
    let eyeFrame=fxRotate(-0.36)*vec2f(x-0.091,p.y-0.013);
    let eye=length(vec3f(eyeFrame.x*0.61,eyeFrame.y,p.z-0.125+0.4*eyeFrame.x))-0.022;
    if eye<hit.x {hit=vec2f(eye,6);}
    return hit;
}

fn horn(h:f32,side:f32)->vec3f {
    let theta=2.83-h*6.21;
    let radius=0.149-0.082*h;
    let x=side*(0.223+radius*cos(theta));
    return vec3f(x,0.063+radius*sin(theta),-0.042+0.204*h);
}

fn ramRay(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let yaw=fxRotate(0.71*sin(t*1.31+0.079));
    let lean=fxRotate(-0.116-0.158*cos(t*3.07));
    let a=yaw*ro.xz;
    let b=yaw*rd.xz;
    let o=vec3f(a.x,lean*vec2f(ro.y-0.336-0.019*cos(t*3.07),a.y));
    let d=vec3f(b.x,lean*vec2f(rd.y,b.y));
    var col=fxFloor(ro,rd,vec3f(0.061,0.107,0.184),0.29);
    var depth=10.0;
    let range=boxRange(o,d,vec3f(-0.332,-0.304,-0.172),vec3f(0.332,0.227,0.28));
    var z=range.x;
    for(var i=0;i<94 && z<range.y;i++){
        let p=o+d*z;
        let hit=beast(p);
        if hit.x<0.00039 {
            let e=vec2f(0.00046,-0.00046);
            let n=normalize(e.xyy*beast(p+e.xyy).x+e.yyx*beast(p+e.yyx).x
                          +e.yxy*beast(p+e.yxy).x+e.xxx*beast(p+e.xxx).x);
            let pattern=fbm3(p*vec3f(167.0,37.0,134.0));
            let leather=coat*(0.99+0.51*n.y+0.51*pattern);
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.5);
            col=leather+sky*rim*0.64;
            if hit.y==2.0 {
                col=leather*1.83+0.29*sky*rim;
                let mouth=abs(p.y+0.192+0.18*abs(p.x));
                col*=0.23+0.77*smoothstep(0.0008,0.0034,mouth);
            }
            if hit.y==3.0 {col=fxBrass(n,d,coat*0.71)*0.58+coat*0.37;}
            if hit.y==4.0 {col=vec3f(0.012);}
            if hit.y==5.0 {col=fxBrass(n,d,gold);}
            if hit.y==6.0 {col=sky*(1.61+0.36*n.z)*(0.31+0.69*smoothstep(0.0015,0.0041,abs(p.y-0.011)));}
            if hit.y==1.0 && p.z>0.063 {
                let mark=abs(abs(p.x)+abs(p.y-0.068)*0.46-0.036);
                col+=gold*fxGlow(mark,0.0029);
                let blaze=abs(abs(p.x)-0.018-0.12*p.y);
                col+=sky*exp(-24.0*abs(p.y+0.033))*fxGlow(blaze,0.0027);
            }
            depth=z;
            break;
        }
        z+=hit.x*0.78;
    }
    for(var j=0;j<2;j++) {
        let side=2.0*f32(j)-1.0;
        var prior=horn(0.0,side);
        for(var m=1;m<=57;m++){
            let h=f32(m)/57.0;
            let p=horn(h,side);
            let s=fxTrail(o,d,prior,p);
            let u=h+(s.y-1.0)/57.0;
            let ridges=pow(0.5+0.5*cos(u*fxTau*23.0),5.0);
            let radius=(0.059-0.055*u)*(1.0-0.136*ridges);
            if s.x<radius {
                let near=s.z-sqrt(max(0.0,radius*radius-s.x*s.x));
                if near<depth {
                    let n=normalize(o+d*near-mix(prior,p,s.y));
                    let pulse=0.5+0.5*sin(16.1*u-6.1*t);
                    col=fxBrass(n,d,gold)*(0.96-0.36*ridges)+gold*0.21;
                    col+=sky*ridges*(0.27+0.71*pulse);
                    depth=near;
                }
            }
            prior=p;
        }
        let eye=vec3f(side*0.096,0.011,0.145);
        if dot(eye-o,d)<depth+0.012 {col+=sky*fxStar(eye-o,d,0.0081);}
        if dot(prior-o,d)<depth+0.012 {col+=sky*fxStar(prior-o,d,0.011);}
    }
    var a0=horn(1,-1);
    var distance=1.0;
    for(var j=1;j<=37;j++) {
        let h=f32(j)/37.0;
        let m=vec3f(t*9.1,f32(j),4);
        let q=mix(horn(1,-1),horn(1,1),h)
             +sin(h*3.14159)*vec3f(0.053*(noise3(m)-0.5),0.131+0.081*(noise3(m.zxy)-0.5),0.073);
        let s=fxTrail(o,d,a0,q);
        if s.z<depth {distance=min(distance,s.x);}
        a0=q;
    }
    for(var j=0;j<47;j++) {
        let k=f32(j);
        let h=fract(t*1.13+hash21(vec2f(1.48,k)));
        let side=select(-1.0,1.0,j%2==0);
        let base=horn(hash21(vec2f(k,0.77)),side);
        let p=base+vec3f(0.103*side*sin(k)*h,-0.293*h,0.028+0.114*cos(k)*h);
        if dot(p-o,d)<depth {col+=mix(gold,sky,0.5+0.5*cos(k))*fxStar(p-o,d,0.0021)*sin(3.14159*h);}
    }
    return col+sky*fxGlow(distance,0.0064)+vec3f(1)*fxGlow(distance,0.0021);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let r=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(ramRay(ro,normalize(rd+r),time)+ramRay(ro,normalize(rd-r),time));
}
