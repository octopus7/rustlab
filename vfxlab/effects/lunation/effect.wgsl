// Cratered pearl surfaces illuminated from the corresponding point of
// the synodic cycle. Phase changes are real lighting on world-space spheres.
fn moonSurface(n:vec3f,light:vec3f,rd:vec3f,seed:f32)->vec3f {
    let basin=fbm3(n*3.65+vec3f(seed,0.7,0.5));
    let rough=fbm3(n*28.0+vec3f(9.0*seed));
    let mixpart=smoothstep(0.31,0.61,basin);
    let albedo=mix(vec3f(0.38,0.46,0.66),vec3f(1,0.97,0.89),mixpart)*(0.70+0.49*rough);
    let sun=dot(n,light)+0.13*(rough-0.54);
    let earth=vec3f(0.11,0.21,0.45)*albedo;
    let edge=1.0-clamp(dot(n,-rd),0.0,1.0);
    return mix(earth,albedo*(0.53+0.69*saturate(sun)),smoothstep(-0.045,0.045,sun))+
        vec3f(0.36,0.67,1.0)*pow(edge,2.4);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let eye=ro-fxCenter;
    let orient=fxRotate(0.37*sin(time*0.368));
    let u=orient*eye.xz;
    let v=orient*rd.xz;
    let tilt=fxRotate(0.18+0.26*cos(time*0.79));
    let o=vec3f(u.x,tilt*vec2f(eye.y,u.y));
    let d=vec3f(v.x,tilt*vec2f(rd.y,v.y));
    let gold=vec3f(1.0,0.64,0.24);
    let silver=vec3f(0.33,0.69,1);
    let orbit=0.195*time;
    let phase=1.09*time-0.92;
    let dist=fxRay(o,d);
    var c=studio(rd)+vec3f(0.027,0.066,0.167)*exp(-11.0*dist*dist);
    var nearest=6.0;
    let plane=fxPlane(o,d,vec3f(0,0,1),0.0);
    if plane>0.0 {
        let p=(o+d*plane).xy;
        let r=length(p);
        let th=atan2(p.y,p.x);
        let q=fxRotate(-orbit)*p;
        let seg=fxFold(q,8.0);
        let lines=min(abs(r-0.199),min(abs(r-0.315),abs(r-0.328)));
        let filigree=abs(length(seg.xy-vec2f(0.26,0))-0.054);
        let ticks=fxFold(q,96.0);
        let long=select(0.014,0.037,ticks.z%4.0==0);
        let tooth=length(vec2f(ticks.y,max(0.0,abs(ticks.x-0.337)-long*0.5)));
        let petal=fxFold(fxRotate(orbit*1.26)*p,16.0);
        let inner=abs(length((petal.xy-vec2f(0.124,0))*vec2f(1,2.8))-0.062)*0.54;
        let pulse=0.75+0.25*cos(th*8.0-time);
        let etched=fxGlow(min(lines,filigree),0.0015)+fxGlow(tooth,0.0013)*0.75;
        c+=gold*etched*pulse+silver*fxGlow(inner,0.0014)*0.66;
    }
    for(var j=0;j<=8;j++){
        let angle=f32(j)*fxTau/8.0;
        let center=j==8;
        let circle=fxPolar(angle+orbit);
        let point=select(vec3f(0.26*circle,0.029*sin(angle*3.0+time)),vec3f(0),center);
        let radius=select(0.044,0.121,center);
        let light=vec3f(sin(phase+angle),0.12,cos(phase+angle));
        let hit=fxBall(o-point,d,radius);
        if hit.x<hit.y && hit.x<nearest {
            nearest=hit.x;
            let n=normalize(o+d*nearest-point);
            c=moonSurface(n,normalize(light),d,0.71*f32(j));
        }
        if dot(point-o,d)<nearest+radius {
            c+=silver*fxGlow(fxRay(point-o,d)-radius,0.003)*select(0.21,0.49,center);
        }
    }
    let turn=fxPolar(phase);
    let sun=vec3f(-0.174*turn.y,0.056*turn.x,0.174*turn.x);
    if dot(sun-o,d)<nearest {
        c+=gold*(fxStar(sun-o,d,0.011)+fxGlow(fxRay(sun-o,d),0.014));
    }
    for(var i=0;i<8;i++){
        let a=(f32(i)+0.5)*fxTau/8.0+orbit;
        let p=vec3f(fxPolar(a)*0.318,0.0);
        if dot(p-o,d)<nearest {c+=gold*fxStar(p-o,d,0.0048)*(0.61+0.29*sin(a*5.0+time));}
    }
    return c;
}
