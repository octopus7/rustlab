// The magnetic poles precess about the tilted spin axis. The two jets,
// surface bands and closed field lines all move in the same local frame.
fn magnetFrame(p:vec3f,spin:f32) -> vec3f {
    let head=fxRotate(-0.32)*p.xy;
    let orbit=fxRotate(spin)*vec2f(head.x,p.z);
    let pole=fxRotate(0.55)*vec2f(orbit.x,head.y);
    return vec3f(pole,orbit.y);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let eye=ro-fxCenter;
    let spin=time*1.97;
    let o=magnetFrame(eye,spin);
    let d=magnetFrame(rd,spin);
    let radius=0.086;
    let blue=vec3f(0.12,0.49,1);
    let mint=vec3f(0.35,0.99,1);
    let coral=vec3f(0.98,0.16,0.31);
    let dist=fxRay(o,d);
    var c=studio(rd)+blue*fxGlow(dist,0.101)*0.11;
    let core=fxBall(o,d,radius);
    var end=5.0;
    if core.x<core.y {
        end=core.x;
        let surface=(o+d*end)/radius;
        let curl=fxRotate(surface.y*2.65-time*2.5)*surface.xz;
        let gas=fbm3(vec3f(curl*3.8,surface.y*9.5)+vec3f(0,0,time));
        let rim=1.0-clamp(-dot(surface,d),0.0,1.0);
        c=mix(blue*0.34,mint*1.6,smoothstep(0.21,0.69,gas));
        c+=vec3f(0.62,0.78,1)*pow(rim,2.4)+vec3f(0.9)*pow(abs(surface.y),12.0);
    }
    c+=mint*fxGlow(dist-radius,0.0043)*0.60;
    let field=fxBall(o,d,0.425);
    let begin=field.x;
    let finish=min(end,field.y);
    if begin>finish {return c;}
    let step=(finish-begin)/174.0;
    var flux=vec3f(0);
    for(var j=0;j<174;j++){
        let p=o+d*(begin+step*(f32(j)+0.47));
        let h=abs(p.y);
        let r=length(p.xz);
        let jet=0.011+0.032*h+0.035*exp(-24.0*abs(h-radius));
        if r<jet*5.8 && h<0.413 {
            let twist=fxRotate(37.0*p.y+time*5.0)*p.xz;
            let wave=sin(103.0*h-time*17.0);
            let eddy=noise3(vec3f(84.0*twist,(h-time*0.43)*18.0));
            let f=r/jet;
            let brightness=(1.0-smoothstep(0.22,0.405,h))*(0.28+1.54*eddy);
            flux+=(mint*exp(-4.8*f*f)*2.5+blue*exp(-f*f*0.37)*0.45)*brightness;
            flux+=blue*0.53*exp(-12.0*abs(f-1.25-0.28*wave))*brightness;
        }
        if r>0.029 && r<0.35 && h<0.16 {
            // A dipole field line at equatorial distance L follows rho=L*sin(theta)^2.
            let rho=length(p);
            let L=rho*rho*rho/(r*r);
            let sector=fxFold(p.xz,9.0);
            let jitter=0.014*sin(1.71*sector.z+2.3*time);
            let track=abs(L-0.257-0.061*sin(2.8*sector.z)-jitter)*r/rho;
            let wire=length(vec2f(track,sector.y));
            let along=0.38+0.62*pow(0.5+0.5*sin(14.0*atan2(p.y,r)-5.4*time+sector.z),4.0);
            flux+=mix(coral,vec3f(1.0,0.62,0.33),along)*fxGlow(wire,0.0042)*along*1.24;
        }
    }
    c+=flux*step*40.0;
    for(var j=0;j<2;j++){
        let pole=vec3f(0,select(-1.0,1.0,j==0)*radius,0);
        if dot(pole-o,d)<end+0.003 {c+=mint*fxStar(pole-o,d,0.014);}
    }
    return c;
}
