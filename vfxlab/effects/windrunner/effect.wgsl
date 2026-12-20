// Side profile faces -X. The front legs lead the stride and the hocks
// fold back under the haunches before pushing away from the ground.
fn gallop(t:f32)->vec2f {
    return vec2f(0.012*sin(t),0.019*cos(t*2.0));
}

fn shell(p:vec3f,stretch:vec3f)->f32 {
    return (length(p/stretch)-1.0)*min(min(stretch.x,stretch.y),stretch.z);
}

fn blend(a:f32,b:f32,r:f32)->f32 {
    let h=clamp(0.5+0.5*(b-a)/r,0.0,1.0);
    return mix(b,a,h)-r*h*(1.0-h);
}

fn limb(p:vec3f,a:vec3f,b:vec3f,r:f32,s:f32)->f32 {
    let v=b-a;
    let u=dot(p-a,v)/dot(v,v);
    // Minimize over the family of spheres, so transitions to both rounded
    // ends are tangent even for a thick shoulder tapering to a narrow shin.
    let slope=(s-r)/length(v);
    let across=length(p-a-v*u);
    let h=clamp(u+slope*across/sqrt(max(1e-8,dot(v,v)*(1.0-slope*slope))),0.0,1.0);
    return length(p-a-h*v)-mix(r,s,h);
}

fn steed(p:vec3f,t:f32)->vec2f {
    let chest=vec3f(-0.110,0.339,0.0);
    let rump=vec3f(0.126,0.333,0.0);
    var coat=shell(p-vec3f(-0.029,0.333,0.0),vec3f(0.158,0.077,0.065));
    coat=blend(coat,shell(p-chest,vec3f(0.077,0.096,0.074)),0.024);
    coat=blend(coat,shell(p-rump,vec3f(0.082,0.089,0.076)),0.041);
    coat=blend(coat,shell(p-vec3f(0.058,0.349,0),vec3f(0.138,0.047,0.046)),0.039);
    let nod=0.016*sin(t+1.9);
    let poll=vec3f(-0.222,0.515+nod,0.0);
    let throat=vec3f(-0.186,0.482+nod,0.0);
    coat=blend(coat,limb(p,chest+vec3f(0.003,0.043,0),throat,0.073,0.043),0.026);
    coat=blend(coat,limb(p,throat,poll,0.042,0.028),0.027);
    let cheek=poll+vec3f(-0.010,-0.024,0.0);
    let muzzle=poll+vec3f(-0.082,-0.074+nod*0.46,0);
    coat=blend(coat,limb(p,cheek,muzzle,0.041,0.020),0.016);
    coat=blend(coat,limb(p,poll+vec3f(-0.014,0.007,0),muzzle+vec3f(-0.007,0.011,0),0.025,0.017),0.014);
    coat=blend(coat,shell(p-muzzle,vec3f(0.027,0.023,0.032)),0.011);
    let r=vec3f(p.xy,abs(p.z));
    let ear=poll+vec3f(0.017,0.059,0.026);
    let pinna=limb(r,poll+vec3f(0.003,0.012,0.018),ear,0.012,0.0027);
    coat=blend(coat,pinna,0.006);
    var hoof=1.0;
    if p.y<0.409 {
        for(var j=0;j<2;j++) {
            let side=f32(j)*2.0-1.0;
            let phase=t+side*0.64;
            let knee=vec3f(-0.146-0.106*cos(phase),0.184+0.036*sin(phase)+0.032*abs(cos(phase)),0.042*side);
            let fetlock=vec3f(-0.134-0.151*cos(phase)+0.048*max(0.0,sin(phase)),
                               0.067+0.067*max(0.0,sin(phase))+0.053*abs(cos(phase)),0.041*side);
            let elbow=vec3f(-0.094,0.283,0.040*side);
            let shoulder=chest+vec3f(-0.017*cos(phase),0.003,0.034*side);
            var fore=limb(p,shoulder,elbow,0.040,0.028);
            fore=blend(fore,limb(p,elbow,knee,0.022,0.014),0.017);
            fore=blend(fore,limb(p,knee,fetlock,0.012,0.010),0.008);
            let toe=fetlock+vec3f(-0.015*cos(phase-0.7)-0.008,-0.022,0);
            fore=min(fore,limb(p,fetlock,toe,0.012,0.015));
            hoof=min(hoof,limb(p,toe,toe+vec3f(-0.007,-0.011,0),0.013,0.017));
            let h=phase-0.98;
            let stifle=vec3f(0.094+0.049*cos(h),0.248+0.022*sin(h),0.043*side);
            let hock=vec3f(0.193+0.092*cos(h),0.173+0.049*sin(h),0.064*side);
            let rear=vec3f(0.152+0.147*cos(h),0.062+0.052*abs(cos(h))+0.048*max(sin(h),0.0),0.071*side);
            var back=limb(p,rump+vec3f(0.008,0,0.028*side),stifle,0.048,0.030);
            back=blend(back,limb(p,stifle,hock,0.027,0.017),0.019);
            back=blend(back,limb(p,hock,rear,0.013,0.010),0.008);
            let foot=rear+vec3f(-0.013+0.024*cos(h),-0.028,0);
            back=min(back,limb(p,rear,foot,0.011,0.015));
            hoof=min(hoof,limb(p,foot,foot+vec3f(-0.004,-0.009,0),0.013,0.017));
            coat=blend(coat,min(fore,back),0.015);
        }
    }
    let eye=length(r-(poll+vec3f(-0.027,-0.006,0.034)))-0.008;
    let nostril=length(r-(muzzle+vec3f(-0.012,0.007,0.026)))-0.0065;
    var hit=vec2f(coat,1);
    if eye<hit.x {hit=vec2f(eye,2);}
    if min(hoof,nostril)<hit.x {hit=vec2f(min(hoof,nostril),3);}
    return hit;
}

fn mane(p0:vec3f,rd:vec3f,t:f32,limit:f32)->vec3f {
    var col=vec3f(0);
    for(var j=0;j<27;j++){
        let k=f32(j);
        let hair=j<15;
        let s=select((k-15.0)/11.0,k/14.0,hair);
        let neck=vec3f(-0.205+s*0.13,0.54+0.016*sin(t+1.9)-0.109*s,0.017*sin(k*6.14));
        let tail=vec3f(0.163,0.378-0.029*s,0.029*(s-0.5));
        let root=select(tail,neck,hair);
        var a=root;
        var closest=1.0;
        var along=0.0;
        for(var i=1;i<=19;i++){
            let u=f32(i)/19.0;
            let wave=sin(6.2*u-t*0.71+4.7*s);
            let arch=select(-0.061*u,0.182*u*(1.0-u),hair);
            let b=root+vec3f(u*(0.25+0.036*hash21(vec2f(k,1.7))),arch+0.066*u*wave,
                                u*0.069*cos(t*0.57-4.0*u+3.8*s));
            let d=fxTrail(p0,rd,a,b);
            if d.z<limit && d.x<closest {closest=d.x; along=u;}
            a=b;
        }
        let color=mix(vec3f(0.06,0.59,0.87),vec3f(0.33,1.0,0.85),s);
        col+=color*(1.04-along)*fxGlow(closest,0.0034+0.0026*(1.0-along))*0.54;
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let t=time*7.8 + 2.41;
    let rotation=fxRotate(0.27*cos(time));
    let a=rotation*ro.xz;
    let b=rotation*rd.xz;
    let o=vec3f(a.x,ro.y,a.y)-vec3f(gallop(t),0)+vec3f(0.022,0,0);
    let d=vec3f(b.x,rd.y,b.y);
    let span=boxRange(o,d,vec3f(-0.371,-0.025,-0.112),vec3f(0.368,0.66,0.112));
    var march=span.x;
    var limit=25.0;
    var col=fxFloor(ro,rd,vec3f(0.02,0.13,0.14),0.35);
    for(var i=0;i<98 && march<span.y;i++){
        let p=o+march*d;
        let hit=steed(p,t);
        if hit.x<0.00035 {
            let e=vec2f(0.0005,-0.0005);
            let n=normalize(e.xyy*steed(p+e.xyy,t).x+e.yyx*steed(p+e.yyx,t).x
                 +e.yxy*steed(p+e.yxy,t).x+e.xxx*steed(p+e.xxx,t).x);
            let rim=pow(max(0.0,1.0+dot(d,n)),1.8);
            let flow=fbm3(p*18.0-vec3f(t*0.69,0,0));
            let light=max(dot(n,normalize(vec3f(-0.44,0.83,0.42))),0.0);
            col=vec3f(0.013,0.13,0.33)+vec3f(0.09,0.64,0.83)*(light+flow*0.41);
            col+=vec3f(0.46,1.0,0.77)*(rim+0.2*exp(-39.0*abs(flow-0.51)));
            if hit.y>1.5 {let iris=(p.xy-vec2f(-0.249,0.509+0.016*sin(t+1.9)))*vec2f(1,1.2);
                let disk=length(iris);
                col=vec3f(0.015,0.065,0.13)+vec3f(1,0.78,0.32)*fxGlow(disk-0.0062,0.0018);
                col+=vec3f(1.0)*fxGlow(length(iris-vec2f(-0.002,0.002)),0.0014);
            }
            if hit.y>2.5 {col=fxBrass(n,d,vec3f(0.19,0.46,0.6))+vec3f(0.02,0.13,0.18);}
            if p.y<0.262 {
                col*=1.0-0.44*smoothstep(-0.01,0.033,p.z*d.z)*(1.0-smoothstep(0.16,0.262,p.y));
            }
            if p.x>0.03 && abs(p.z)>0.047 && p.y>0.30 {
                let q=p.xy-vec2f(0.13,0.358);
                let crescent=max(length(q)-0.026,0.025-length(q-vec2f(0.011,0.008)));
                col=mix(col,vec3f(0.99,0.82,0.42),1.0-smoothstep(-0.001,0.001,crescent));
                col+=vec3f(0.81,0.92,0.53)*fxGlow(dot(abs(q-vec2f(0.017,0.009)),vec2f(1.4,1)),0.005);
            }
            limit=march;
            break;
        }
        march+=hit.x*0.82;
    }
    col+=mane(o,d,t,limit);
    for(var j=0;j<64;j++){
        let k=f32(j);
        let u=fract(time*1.46+k*0.618);
        let q=vec3f(0.81*u-0.394,0.032+0.45*pow(hash21(vec2f(k,6)),3.0),0.141*cos(k*1.4));
        let pos=fxTrail(o,d,q,q+vec3f(0.067,0.006*sin(k+t),0));
        if pos.z<limit {
            col+=vec3f(0.22,0.92,1)*sin(3.14159*u)*(1.0-pos.y)*fxGlow(pos.x,0.0018)*0.6;
        }
    }
    return col;
}
