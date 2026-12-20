// A tapered spine with a travelling vertical wave. Fins use independent
// hinge angles so the silhouette changes even when seen head-on.
fn swim(p: vec3f, time: f32) -> vec3f {
    let phase = 2.7*time - 8.3*p.x;
    let aft = smoothstep(-0.06,0.39,p.x);
    let wave = (0.014+aft*0.093)*sin(phase);
    return vec3f(p.x, p.y-wave-0.008-p.x*0.09, p.z);
}

fn whaleBody(p: vec3f, time: f32) -> vec2f {
    let q = swim(p,time);
    let x = q.x;
    let z = abs(q.z);
    let back = smoothstep(-0.13,0.35,x);
    let nose = vec3f(min(x+0.135,0.0)*0.59,q.y,0.91*z);
    let head = length(nose)-0.119+0.10*back;
    let body = max(head, x-0.375);
    let eye = length(vec3f(x+0.184,q.y-0.004,z-0.128))-0.014;
    let fin = z - 0.081;
    let swing = 0.39+0.21*sin(time*2.7);
    let wing = length(vec2f((x+0.11-fin*0.79)*0.36,q.y+0.048+fin*swing-0.64*fin*fin))
        - 0.028 + fin*0.095;
    let flipper = max(max(-fin,fin-0.26),wing);
    let fluke = max(z-0.163,length(vec2f(0.41*(x-0.334-0.44*z),q.y-0.46*z*z))-0.021+0.126*z);
    let ridge = max(abs(q.z)-0.014, max(abs(x-0.09-q.y*0.7)*0.55+q.y*0.22-0.030, abs(q.y-0.063)-0.05));
    let skin = min(min(body,ridge),min(flipper,fluke));
    return select(vec2f(skin,1),vec2f(eye,2),eye<skin);
}

fn whaleRay(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let turn=fxRotate(0.46*sin(time*0.69)-0.21);
    let origin=ro-fxCenter-vec3f(0.0,0.032*cos(time*1.8),0.0);
    let u=turn*origin.xz;
    let v=turn*rd.xz;
    let o=vec3f(u.x+0.032,origin.y,u.y)*1.025;
    let d=vec3f(v.x,rd.y,v.y);
    var col=fxFloor(ro,rd,vec3f(0.02,0.14,0.21),0.34);
    let box=fxBall(o,d,0.64);
    var t=box.x;
    var limit=50.0;
    var glow=0.0;
    for(var i=0;i<110 && t<box.y;i++) {
        let p=o+t*d;
        let hit=whaleBody(p,time);
        if hit.x<0.00038 {
            limit=t;
            let e=vec2f(0.00049,-0.00049);
            let n=normalize(e.xyy*whaleBody(p+e.xyy,time).x+e.yyx*whaleBody(p+e.yyx,time).x
                  +e.yxy*whaleBody(p+e.yxy,time).x+e.xxx*whaleBody(p+e.xxx,time).x);
            let q=swim(p,time);
            let edge=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.2);
            let dust=fbm3(q*14.0+vec3f(-time*0.9,0.0,0.0));
            let backlight=max(dot(n,normalize(vec3f(-0.7,0.9,-0.3))),0.0);
            let jaw=q.y+0.033+0.028*smoothstep(-0.20,-0.05,q.x);
            let belly=(1.0-smoothstep(-0.029,-0.026,jaw))*smoothstep(-0.03,0.12,-q.x);
            let pleat=0.5+0.5*sin(312.0*q.z+2.7*sin(q.x*21.0));
            let filigree=pow(0.5+0.5*cos(94.0*q.y+9.6*dust+14.0*q.x),9.0);
            col=mix(vec3f(0.024,0.089,0.42),vec3f(0.50,0.23,0.86),dust*dust);
            col+=vec3f(0.13,0.73,0.93)*(0.51*filigree*dust+0.63*backlight);
            col=mix(col,vec3f(0.47,0.89,0.94)*(0.63+0.31*pleat),belly);
            col+=vec3f(0.31,0.99,1.0)*(edge+0.32*pow(smoothstep(0.69,0.9,noise3(q*170.0)),4.0));
            if abs(q.z)>0.039 && q.y>0.0 {
                let sky=array<vec2f,7>(vec2f(-0.137,0.065),vec2f(-0.095,0.083),
                    vec2f(-0.06,0.042),vec2f(-0.003,0.025),vec2f(0.03,0.047),
                    vec2f(0.082,0.032),vec2f(0.135,0.021));
                var path=1.0;
                for(var k=0;k<6;k++){
                    let vertex=vec3f(sky[k],0);
                    path=min(path,fxRod(vec3f(q.xy,0),vertex,vec3f(sky[k+1],0)));
                    col+=vec3f(1.0,0.89,0.37)*fxGlow(length(sky[k]-q.xy),0.0026);
                }
                col+=vec3f(1.0,0.86,0.55)*(0.37*fxGlow(path,0.0009));
            }
            if hit.y>1.5 {
                let iris=length(vec2f(q.x+0.185,q.y-0.005));
                col=vec3f(0.012,0.028,0.101)+vec3f(1.0,0.76,0.31)*fxGlow(iris-0.010,0.0016);
                col+=vec3f(0.88)*fxGlow(length(q.xy-vec2f(-0.189,0.009)),0.0022);
            }
            break;
        }
        let step=hit.x*0.55;
        glow+=exp(-45.0*abs(hit.x))*step*2.7;
        t+=step;
    }
    col+=vec3f(0.18,0.53,0.89)*glow;
    for(var j=0;j<76;j++){
        let f=f32(j);
        let age=fract(time*0.27+f*0.618034);
        let phase=f*1.789;
        let orbit=fxPolar(phase+age*1.6)*(0.174+0.11*hash21(vec2f(f,8)));
        let point=vec3f(0.86*age-0.41,orbit.x+0.066*sin(4.0*age+time),orbit.y);
        let offset=point-o;
        if dot(offset,d)<limit {
            let lum=sin(3.14159*age);
            let size=0.0014+0.0031*pow(hash21(vec2f(0.7,f)),4.0);
            col+=mix(vec3f(0.16,0.65,0.99),vec3f(1.0,0.84,0.41),step(0.0033,size))*lum*fxStar(offset,d,size);
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(whaleRay(ro,normalize(rd+delta),time)+whaleRay(ro,normalize(rd-delta),time));
}
