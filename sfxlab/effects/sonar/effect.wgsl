// A song that maps hidden creatures by their first returning echo.
// Every fish has its own orbit, scale and tail stroke.
fn returnSignal(q: vec3f, age: f32) -> f32 {
    let delay=length(q)*2.08;
    let dt=fract(age-delay);
    return 0.291+1.36*exp(-4.2*dt)+0.59*exp(-86.0*dt*dt);
}

fn sounding(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let c=vec3f(0,0.311,0);
    let o=ro-c;
    let ping=fract(time*0.617+0.23);
    let cyan=vec3f(0.063,0.81,1.0);
    let aqua=vec3f(0.093,1.0,0.59);
    let ink=vec3f(0.021,0.22,0.52);
    var rgb=fxFloor(ro,rd,ink*0.38,0.40);
    let floorT=fxPlane(ro,rd,vec3f(0,1,0),0.004);
    if floorT>0.0 {
        let q=ro.xz+rd.xz*floorT;
        let r=length(q);
        let grid=abs(fract(14.0*r)-0.5)/14.0;
        let az=fxFold(q,24.0);
        let w=1.0-smoothstep(0.34,0.43,r);
        let scan=fract(atan2(q.y,q.x)/fxTau-0.67*time);
        rgb+=ink*w*(0.21+exp(-scan*14.0)+0.77*fxGlow(min(abs(az.y),grid),0.0016));
        rgb+=cyan*0.63*w*fxGlow(r-0.475*ping,0.005);
    }
    // A curved wavefront, with faint latitude contours to show its depth.
    for(var i=0;i<2;i++){
        let phase=fract(ping+f32(i)*0.5);
        let r=0.476*phase;
        let t=fxBall(o,rd,r);
        if t.x<t.y {
            let n=normalize(o+t.x*rd);
            let fresnel=pow(1.0-abs(dot(n,rd)),2.5);
            let bands=fxGlow((fract(19.0*n.y)-0.5)*r,0.006);
            let depth=smoothstep(-0.312,-0.266,n.y*r);
            let amp=(1.0-smoothstep(0.59,0.98,phase))*select(1.0,0.32,i==1);
            rgb+=depth*amp*cyan*(0.009+0.53*fresnel+0.046*bands);
        }
    }
    for(var f=0;f<8;f++){
        let id=f32(f);
        let angle=fxTau*id/8.0+time*(0.72+0.063*sin(3.0*id));
        let dir=fxPolar(angle);
        let y=0.171*sin(1.1*time+id*3.74)+0.036*cos(2.0*id+time);
        let pos=vec3f(dir.x,0,dir.y)*(0.262+0.043*cos(id*4.5+time))+vec3f(0,y,0);
        let scale=0.80+0.22*cos(id*2.5);
        let h=(o-pos)/scale;
        if fxRay(h,rd)>0.132 {continue;}
        let body=fxRotate(-angle);
        let incline=fxRotate(-0.56*cos(1.1*time+id*3.74));
        let u=body*h.xz;
        let v=body*rd.xz;
        let a=vec3f(incline*vec2f(u.y,h.y),u.x);
        let b=vec3f(incline*vec2f(v.y,rd.y),v.x);
        let tail=fxRotate(0.55*sin(11.0*time+id));
        var best=10.0;
        var hero=vec3f(0);
        var tint=mix(cyan,aqua,0.51+0.43*sin(id*2.7));
        for(var part=0;part<6;part++){
            var q=a;
            var d=b;
            var axes=vec3f(0.074,0.040,0.028);
            if part==1 || part==2 {
                let side=select(-1.0,1.0,part==1);
                let ang=fxRotate(side*0.92);
                let e=vec3f(tail*(a.xz+vec2f(0.058,0)),a.y).xzy;
                let j=vec3f(tail*b.xz,b.y).xzy;
                q=vec3f(ang*(e.xy+vec2f(0.028,-side*0.017)),e.z);
                d=vec3f(ang*j.xy,j.z);
                axes=vec3f(0.037,0.014,0.007);
            }
            if part==3 {
                q=vec3f(fxRotate(0.61)*(a.xy-vec2f(-0.008,0.038)),a.z);
                d=vec3f(fxRotate(0.61)*b.xy,b.z);
                axes=vec3f(0.033,0.012,0.004);
            }
            if part>3 {
                let side=select(-1.0,1.0,part==4);
                q=a-vec3f(0.042,0.009,side*0.021);
                axes=vec3f(0.007);
            }
            let t=fxBall(q/axes,normalize(d/axes),1.0);
            if t.x<t.y && t.x/length(d/axes)<best {
                best=t.x/length(d/axes);
                let n=normalize((q+best*d)/(axes*axes));
                let rim=pow(1.0-abs(dot(n,d)),1.4);
                let p=a+best*b;
                let mesh=abs(fract(p.xy*vec2f(62,80)+0.5)-0.5);
                let grid=1.0-smoothstep(0.014,0.088,min(mesh.x,mesh.y));
                let ret=returnSignal(o+best*scale*rd,ping);
                hero=tint*ret*(0.221+0.91*rim+0.68*grid);
                if part>=4 {hero=vec3f(1.0,0.74,0.17)*(ret+0.76);}
            }
        }
        rgb+=hero;
        let delta=pos-o;
        rgb+=tint*0.14*returnSignal(pos,ping)*exp(-235.0*pow(fxRay(delta,rd),2.0));
    }
    let core=fxRay(-o,rd);
    rgb+=aqua*(0.27+0.22*exp(-7.0*ping))*fxGlow(core-0.054,0.008);
    rgb+=cyan*fxStar(-o,rd,0.023);
    for(var k=0;k<70;k++){
        let h=f32(k);
        let angle=fxPolar(h*3.89+0.24*time);
        let q=vec3f(angle.x,0,angle.y)*(0.103+0.268*hash21(vec2f(h,4.0)))+
            vec3f(0,0.628*fract(h*0.137+time*0.172)-0.292,0);
        rgb+=aqua*returnSignal(q,ping)*fxGlow(fxRay(q-o,rd),0.0026);
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(sounding(ro,normalize(rd+0.23*(du+dv)),time)
             + sounding(ro,normalize(rd-0.23*(du+dv)),time));
}
