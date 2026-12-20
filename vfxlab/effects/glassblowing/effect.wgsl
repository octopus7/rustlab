// A ray is bent at both interfaces. Trace a second chord at slightly
// different refractive indices to split the coloured filaments at the rim.
fn sky(d:vec3f,t:f32)->vec3f {
    let floorLight=vec3f(1.15,0.25,0.038)*exp(-6.7*abs(d.y+0.47));
    let zenith=vec3f(0.21,0.71,1.03)*smoothstep(0.16,0.94,d.y);
    let cloud=noise3(d*4.1+vec3f(0.13*t,0,0));
    let gold=vec3f(1,0.81,0.46);
    let bar=exp(-69.0*abs(d.x+0.48))*smoothstep(-0.5,0.61,d.z);
    let panel=exp(-139.0*abs(d.y-0.21))*smoothstep(-0.56,0.51,d.x);
    let light=pow(max(0.0,dot(d,normalize(vec3f(-0.71,0.72,0.31)))),50.0);
    return floorLight+zenith*cloud+gold*panel+vec3f(1.7,1.82,1.9)*(light+bar);
}

fn sphere(n:vec3f,d:vec3f,t:f32,eta:f32,cool:f32)->vec3f {
    let inner=refract(d,n,1.0/eta);
    let exitN=normalize(n-inner*2.0*dot(n,inner));
    let outer=refract(inner,-exitN,eta);
    let spin=fxRotate(t*1.1);
    let local=vec3f(spin*n.xz,n.y);
    let terrain=fbm3(local*4.3)+0.046*noise3(local*31.0);
    let wires=fxGlow(abs(terrain-0.52),0.015);
    let wire=wires+0.53*smoothstep(0.49,0.56,terrain);
    let core=length(n-inner*dot(n,inner));
    let fire=vec3f(1.0,0.294,0.034);
    let aqua=0.63+0.43*cos(vec3f(0.0,2.12,4.19)+t*0.41);
    let tint=mix(fire,aqua,cool);
    let shine=sky(outer,t);
    let glow=exp(-core*core*7.3);
    return 0.46*shine+tint*(0.14+wire*0.51+0.41*glow)+fire*glow*(1.14-cool);
}

fn pipe(p:vec3f,t:f32)->vec2f{
    let sector=fxFold(fxRotate(-0.61*t)*p.xz,3.0);
    let q=vec3f(sector.x,p.y,sector.y);
    let stem=fxRod(q,vec3f(0,0.084,0),vec3f(0.194,0.138,0))-0.018;
    let tube=fxRod(q,vec3f(0.194,0.138,0),vec3f(0.194,0.216,0))-0.019;
    let lip=length(vec2f(length(q.xz-vec2f(0.194,0))-0.023,p.y-0.214))-0.012;
    let hub=length(q-vec3f(0,0.098,0))-0.079;
    let r=length(p.xz);
    let base=max(r-0.132,abs(p.y-0.026)-0.019);
    let disk=length(vec2f(r-0.134,p.y-0.041))-0.012;
    let orbit=length(vec2f(r-0.314,p.y-0.091))-0.006;
    let rod=min(min(stem,tube),min(lip,disk));
    let pivot=min(hub,base);
    return vec2f(min(orbit,min(rod,pivot)),select(0.0,1.0,pivot<min(orbit,rod)));
}

fn trace(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let aqua=vec3f(0.074,0.639,0.972);
    let ember=vec3f(1.0,0.241,0.037);
    let gold=vec3f(1.0,0.61,0.138);
    let cool=0.5+0.5*sin(time);
    var col=fxFloor(ro,rd,mix(ember,aqua,cool*0.68)*0.31,0.334);
    var depth=10.0;
    let span=boxRange(ro,rd,vec3f(-0.33,0.001,-0.33),vec3f(0.33,0.28,0.33));
    var t=span.x;
    for(var j=0;j<65 && t<span.y;j++){
        let p=ro+t*rd;
        let h=pipe(p,time);
        if h.x<0.00038 {
            depth=t;
            let e=vec2f(0.00048,-0.00048);
            let n=normalize(e.xyy*pipe(p+e.xyy,time).x+e.yyx*pipe(p+e.yyx,time).x
                           +e.yxy*pipe(p+e.yxy,time).x+e.xxx*pipe(p+e.xxx,time).x);
            let ribs=smoothstep(0.27,0.39,abs(fract(length(p.xz)*33.0+p.y*19.0)-0.5));
            let lacquer=vec3f(0.109,0.186,0.351)+ribs*gold*0.68;
            col=fxBrass(n,rd,mix(gold,lacquer,h.y))+ember*1.3*exp(-abs(p.y-0.221)*33.0);
            break;
        }
        t+=h.x*0.93;
    }
    for(var j=0;j<3;j++) {
        let index=f32(j);
        let axis=fxPolar(0.61*time+index*fxTau/3.0)*0.194;
        let anchor=vec3f(axis.x,0.219,axis.y);
        let pulse=0.5+0.5*sin(2.4*time+index*fxTau/3.0);
        let r=0.066+0.077*pulse;
        let center=anchor+vec3f(0,r+0.174*pow(pulse,2.9),0);
        let delta=anchor-ro;
        if dot(delta,rd)<depth+0.044 {col+=gold*fxStar(delta,rd,0.0087);}
        for(var k=0;k<12;k++) {
            let age=fract(f32(k)*0.618+1.72*time);
            let q=fxPolar(age*11.3+index*2.78)*0.021*(1.0-age);
            let pt=mix(anchor,center-vec3f(0,r,0),age)+vec3f(q.x,0.003,q.y);
            let v=pt-ro;
            if dot(v,rd)<depth {
                col+=mix(gold,aqua,age)*fxGlow(fxRay(v,rd),0.0043)*0.79*pulse;
            }
        }
        let ball=fxBall(ro-center,rd,r);
        let spot=fxRay(center-ro,rd);
        if dot(center-ro,rd)<depth+0.11 {
            col+=mix(ember,aqua,pulse)*0.23*fxGlow(spot-r,0.012);
        }
        if ball.x<ball.y && ball.x<depth {
            depth=ball.x;
            let n=normalize(ro+rd*depth-center);
            let edge=1.0-clamp(-dot(n,rd),0.0,1.0);
            let reflection=sky(reflect(rd,n),time);
            let a=sphere(n,rd,time+index*5.1,1.43,pulse);
            let b=sphere(n,rd,time+index*5.1,1.47,pulse);
            let c=sphere(n,rd,time+index*5.1,1.51,pulse);
            let tint=vec3f(a.r,b.g,c.b);
            col=tint*(1.0-edge*0.35)+reflection*(0.61+0.79*edge);
            col+=mix(gold,vec3f(0.32,1.0,1.05),cool)*pow(edge,2.5);
        }
    }
    for(var i=0;i<54;i++){
        let f=f32(i);
        let age=fract(0.44*time+f*0.61803);
        let seed=hash21(vec2f(f,3.17));
        let q=fxPolar(4.65*f+age*1.67)*(0.19+0.121*seed);
        let point=vec3f(q.x,0.061+age*0.596,q.y);
        let w=(0.004+0.012*seed)*sin(age*3.14159);
        let pearl=fxBall(ro-point,rd,w);
        if pearl.x<pearl.y && pearl.x<depth {
            depth=pearl.x;
            let n=normalize(ro+rd*depth-point);
            let edge=pow(1.0-abs(dot(n,rd)),2.0);
            let refl=reflect(rd,n);
            let key=normalize(fxCenter-point);
            let light=sky(refl,time)*0.37;
            let refire=mix(ember,aqua,cool)*pow(max(0.0,dot(refl,key)),3.0);
            let spec=pow(max(0.0,dot(n,normalize(vec3f(-0.51,0.71,0.43)))),39.0);
            let color=mix(ember,aqua,age)*(0.62+0.76*edge);
            col=mix(col,color+light+refire+vec3f(spec),0.87);
        }
    }
    for(var i=0;i<21;i++){
        let f=f32(i);
        let orbit=0.314*fxPolar(f*fxTau/21.0-time*0.41);
        let v=vec3f(orbit.x,0.098,orbit.y)-ro;
        if dot(v,rd)<depth+0.011 {
            col+=gold*fxStar(v,rd,0.0029)*(0.69+0.3*sin(2.4*time+f));
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (trace(ro, normalize(rd + offset), time)
                + trace(ro, normalize(rd - offset), time));
}
