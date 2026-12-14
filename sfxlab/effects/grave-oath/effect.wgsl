fn unite(a: vec2f, b: vec2f) -> vec2f {
    return select(a,b,b.x<a.x);
}

fn smoothMin(a: f32, b: f32, k: f32) -> f32 {
    let u=max(k-abs(a-b),0.0)/k;
    return min(a,b)-0.25*u*u*k;
}

// Carve sockets and a triangular nose from the joined cranium and maxilla.
// The jaw pivots below the temples so the two rows of teeth can part.
fn relic(p: vec3f, cry: f32) -> vec2f {
    let q=vec3f(abs(p.x),p.y,p.z);
    let shell=length((q-vec3f(0,0.064,-0.015))*vec3f(1.01,0.96,1.05))-0.193;
    let cheeks=length((q-vec3f(0.116,-0.036,0.104))*vec3f(0.95,1.1,1.0))-0.056;
    let upper=length((q-vec3f(0,-0.067,0.116))*vec3f(0.94,1,1.17))-0.098;
    let brow=fxRod(q,vec3f(0.022,0.035,0.155),vec3f(0.123,0.072,0.099))-0.027;
    var mask=smoothMin(shell,cheeks,0.045);
    mask=smoothMin(mask,upper,0.041);
    mask=smoothMin(mask,brow,0.022);
    let gaze=q-vec3f(0.084,0.008,0.162);
    let socket=length(vec3f(gaze.x,(gaze.y-0.26*gaze.x)*1.18,gaze.z*0.97))-0.065;
    let nose=max(max(q.x+0.37*(q.y+0.073)-0.027,abs(q.y+0.055)-0.031),abs(q.z-0.184)-0.037);
    mask=-smoothMin(-mask,min(socket,nose),0.009);
    mask=max(mask,-q.y-0.114);
    let pivot=fxRotate(-cry)*(q.yz-vec2f(-0.074,0.015))+vec2f(-0.074,0.015);
    let j=vec3f(q.x,pivot);
    let chin=length((j-vec3f(0,-0.187,0.116))*vec3f(0.76,1.9,1.02))-0.069;
    let lower=fxRod(j,vec3f(0.066,-0.184,0.105),vec3f(0.123,-0.069,0.027))-0.028;
    let jaw=smoothMin(lower,chin,0.036);
    var hit=vec2f(min(mask,jaw)*0.53,1);
    for(var k=0;k<2;k++){
        let t=select(q,j,k==1);
        let tooth=floor(clamp(t.x/0.023,0.0,3.0))+0.5;
        let tx=tooth*0.023;
        let z=0.181-5.9*tx*tx;
        let y=select(-0.119,-0.158,k==1);
        let size=vec3f(0.0106,select(0.021,0.028,tooth==2.5),0.014);
        let fang=fxBox(t-vec3f(tx,y,z),size-0.005)-0.005;
        hit=unite(hit,vec2f(fang,2));
    }
    hit=unite(hit,vec2f(length(gaze+vec3f(0.008,0,0.035))-0.014,3));
    let rim=length(vec2f(length(q.xz)-0.191,q.y-0.127))-0.012;
    let point=fxFold(p.xz,9.0);
    let tip=vec3f(point.x,q.y,point.y)-vec3f(0.192,0.125,0);
    let prong=length(vec2f(tip.x-0.208*tip.y,0.43*tip.z))-0.021+tip.y*0.152;
    let gold=max(-tip.y,prong);
    let opal=length(tip-vec3f(0.024,0.128,0))-0.009;
    hit=unite(hit,vec2f(min(gold*0.8,rim),4));
    return unite(hit,vec2f(opal,3));
}

fn crowned(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let yaw=0.49*sin(1.13*time-1.4);
    let c=vec3f(0,0.343+0.026*cos(2.59*time),0);
    let turn=fxRotate(yaw);
    let xz=turn*(ro-c).xz;
    let v=turn*rd.xz;
    let o=vec3f(xz.x,ro.y-c.y,xz.y);
    let d=vec3f(v.x,rd.y,v.y);
    let jade=vec3f(0.093,1.01,0.61);
    let mint=vec3f(0.53,1.28,0.79);
    let cry=0.058+0.315*pow(0.5+0.5*cos(time*3.63-1.05),2.0);
    var color=fxFloor(ro,rd,jade*0.16,0.312);
    let span=fxBall(o,d,0.47);
    if span.y<0.0 { return color; }
    var t=span.x;
    var depth=span.y;
    var haze=0.0;
    for(var i=0;i<118 && t<span.y;i++){
        let p=o+d*t;
        let hit=relic(p,cry);
        if hit.x<0.00052 {
            depth=t;
            let e=vec2f(0.00068,-0.00068);
            let n=normalize(e.xyy*relic(p+e.xyy,cry).x+e.yyx*relic(p+e.yyx,cry).x
                +e.yxy*relic(p+e.yxy,cry).x+e.xxx*relic(p+e.xxx,cry).x);
            let lit=0.15+0.67*max(0.0,dot(n,normalize(vec3f(-0.42,0.66,0.63))));
            let edge=pow(clamp(1.0+dot(n,d),0,1),2.0);
            let grime=fbm3(p*39.0);
            let grain=noise3(p*153.0);
            let stain=0.63+0.48*grime+0.21*grain;
            let ao=clamp(relic(p+n*0.038,cry).x*51.0,0.21,1.0);
            color=vec3f(0.828,0.736,0.61)*lit*stain*ao+jade*(0.45*edge+0.19*max(0.0,-n.y));
            let socket=length(vec3f(abs(p.x)-0.084,p.y-0.008,p.z-0.162));
            let recess=1.0-smoothstep(0.064,0.083,socket);
            color*=1.0-0.97*recess;
            if hit.y==1.0 && abs(p.x)+0.37*(p.y+0.073)<0.028 && abs(p.y+0.055)<0.032 && p.z>0.145 {color*=0.092;}
            if hit.y==1.0 && p.z>0.12 && p.y>0.04 {
                let gem=abs(p.x)+0.66*abs(p.y-0.081);
                color=mix(color,vec3f(0.081,0.058,0.032),1.0-smoothstep(0.018,0.022,gem));
                color+=mint*fxGlow(gem-0.009,0.0021);
            }
            if hit.y==2.0 {color+=vec3f(0.098,0.067,0.037);}
            if hit.y==3.0 {color=mint;}
            if hit.y==4.0 {color=fxBrass(n,d,vec3f(0.87,0.49,0.13));}
            break;
        }
        haze+=(1.0-smoothstep(0.31,0.46,length(p)))*min(hit.x,span.y-t)*exp(-50.0*hit.x);
        t+=hit.x*0.87;
    }
    // Fire fans out behind the skull and pours up from its open jaw.
    let dt=(depth-span.x)/58.0;
    for(var i=0;i<58;i++){
        let p=o+d*(span.x+(f32(i)+0.5)*dt);
        if p.y< -0.26 || p.y>0.411 {continue;}
        let wind=p*vec3f(9.0,4.3,9.0)-vec3f(0,time*2.7,0);
        let curl=fbm3(wind);
        let soot=fbm3(wind*2.3+vec3f(curl*2.7,0,curl));
        let attenuation=1.0-smoothstep(0.30,0.451,length(p));
        let shell=length((p-vec3f(0,0.071,-0.061))*vec3f(0.96,0.65,1.1));
        let tail=smoothstep(-0.26,-0.03,p.y)*(1.0-smoothstep(0.17,0.4,p.y));
        let fire=(0.34-shell+0.095*tail)*tail*0.86+curl*0.75+soot*0.45;
        let density=attenuation*smoothstep(0.791,1.092,fire)*tail*smoothstep(-0.14,0.05,-p.z);
        color+=mix(vec3f(0.022,0.43,0.49),jade,density)*density*dt*14.0;
    }
    color+=jade*haze*1.27;
    for(var k=0;k<2;k++){
        let v0=vec3f(select(-0.076,0.076,k==0),0.008,0.127)-o;
        let visibility=1.0-smoothstep(0.027,0.096,dot(v0,d)-depth);
        color+=mint*visibility*fxStar(v0,d,0.0072)*(0.44+cry*1.09);
    }
    for(var k=0;k<9;k++){
        let u=fxPolar(f32(k)*fxTau/9.0)*0.216;
        let delta=vec3f(u.x,0.253,u.y)-o;
        if dot(delta,d)<depth+0.018 {
            color+=mint*0.76*fxGlow(fxRay(delta,d),0.0043);
        }
    }
    for(var k=0;k<49;k++){
        let id=f32(k);
        let age=fract(time*0.33+0.317*id);
        let orbit=(0.188+0.16*hash21(vec2f(id,1.2)))*fxPolar(id*2.43+age*2.89);
        let point=vec3f(orbit.x,0.668*age-0.274,orbit.y);
        if dot(point-o,d)<depth {
            color+=jade*sin(age*3.14159)*fxGlow(fxRay(point-o,d),0.0026);
        }
    }
    return color;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(crowned(ro,normalize(rd+e),time)+crowned(ro,normalize(rd-e),time));
}
