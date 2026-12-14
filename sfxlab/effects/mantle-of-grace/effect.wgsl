const silk=vec3f(0.16,0.061,0.43);
const gold=vec3f(1.0,0.54,0.097);
const thread=vec3f(0.58,0.25,0.97);
const moon=vec3f(0.30,0.78,1.0);

fn drape(p:vec3f,t:f32,closed:f32)->vec4f {
    let r=length(p.xz);
    let v=clamp((0.554-p.y)/0.48,0.0,1.0);
    let a=atan2(p.x,p.z)-0.31*v*sin(1.4*t);
    let phi=a+0.23*cos(1.37*t+4.1*v);
    let pleats=0.036*sin(12.0*phi)+0.016*cos(7.0*phi+2.6*t);
    let shell=0.042+0.18*sqrt(v+0.0001)+v*(0.086+pleats+0.018*cos(1.47*t));
    let opening=(0.29+0.91*v)*(1.0-closed)+0.062;
    let arc=abs(atan2(sin(a),cos(a)));
    let gap=(opening-arc)*r*0.85;
    let fringe=0.062+0.017*cos(12.0*phi)+0.014*cos(3.0*a-3.0*t);
    let edge=max(gap,fringe-p.y);
    let field=max(max(abs(r-shell)-0.0035,edge),p.y-0.554);
    let clasp=length(vec3f(p.x,(p.y-0.556)*1.12,p.z))-0.068;
    return vec4f(min(0.42*field,clasp*0.76),phi,edge,select(0.0,1.0,clasp*0.76<0.42*field));
}

fn mantle(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let phase=fract(t/4.3);
    let closed=smoothstep(0.16,0.41,phase)*(1.0-smoothstep(0.67,0.97,phase));
    let twist=fxRotate(0.36*sin(t*1.27));
    let a=twist*ro.xz;
    let b=twist*rd.xz;
    let o=vec3f(a.x,ro.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let bounds=boxRange(o,d,vec3f(-0.391,0.017,-0.391),vec3f(0.391,0.631,0.391));
    var col=fxFloor(ro,rd,mix(thread,moon,closed)*0.19,0.34);
    var k=bounds.x;
    var depth=7.0;
    let front=vec3f(0.061,0.264,0.245);
    let ripple=(phase-0.396)*1.55;
    for(var i=0;i<164 && k<bounds.y;i++){
        let p=o+d*k;
        let h=drape(p,t,closed);
        if h.x<0.00032 {
            depth=k;
            let e=vec2f(0.00046,-0.00046);
            let n=normalize(e.xyy*drape(p+e.xyy,t,closed).x+e.yyx*drape(p+e.yyx,t,closed).x
                           +e.yxy*drape(p+e.yxy,t,closed).x+e.xxx*drape(p+e.xxx,t,closed).x);
            let shine=pow(1.0-abs(dot(n,d)),2.0);
            let diffuse=0.41+0.51*max(0.0,dot(n,normalize(vec3f(-0.43,0.47,0.45))));
            let angle=12.0*h.y;
            let pattern=vec2f(0.109*asin(sin(angle*0.5)),p.y-0.268);
            let motif=abs(0.27*abs(pattern.y)+abs(pattern.x)-0.053);
            let leaf=abs(length(vec2f(pattern.x,pattern.y*0.41))-0.026);
            let edge=min(abs(h.z+0.009),abs(h.z+0.019));
            let ribbon=abs(abs(p.y-0.422-0.033*cos(angle))-0.007);
            let weave=0.81+0.32*noise3(p*192.0);
            col=silk*diffuse*weave+thread*(0.37*shine+0.04+0.23*closed);
            if edge<0.0024 || min(motif,leaf)<0.0027 || ribbon<0.0026 {
                col=fxBrass(n,d,gold)+0.27*gold;
            }
            if h.w>0.5 {
                let axis=fxFold(fxRotate(0.58*t)*p.xz,8.0);
                let etch=abs(abs(axis.x-0.035)*0.37+abs(axis.y)-0.011);
                col=fxBrass(n,d,gold)+moon*0.33;
                if etch<0.0024 || length(p.xz)<0.018 {col=moon*1.62;}
            }
            let r=length(p-front);
            let pulse=fxGlow(r-ripple,0.016)+0.45*fxGlow(r-ripple+0.044,0.006);
            col+=moon*closed*(0.61*pulse+0.17*fxGlow(h.z,0.005));
            break;
        }
        k+=h.x*0.91;
    }
    let floor=fxPlane(o,d,vec3f(0,1,0),0.013);
    if floor>0.0 && floor<depth {
        let q=(o+d*floor).xz;
        let f=fxFold(fxRotate(-0.71*t)*q,12.0);
        let stitch=abs(abs(f.x-0.161)*0.42+abs(f.y)-0.026);
        col+=gold*fxGlow(stitch,0.0021)*0.57;
        col+=moon*fxGlow(length(q)-0.195,0.0029)*0.32;
    }
    let knot=vec3f(0,0.61,0);
    if dot(knot-o,d)<depth+0.031 {col+=gold*fxStar(knot-o,d,0.0069);}
    for(var i=0;i<55;i++){
        let f=f32(i);
        let u=fract(t*0.37+f*0.618);
        let v=fxPolar(f*2.41+4.3*u)*(0.091+0.277*u);
        let p=vec3f(v.x,0.566-0.518*u,v.y);
        if dot(p-o,d)<depth {
            col+=mix(moon,gold,u)*sin(3.14159*u)*fxGlow(fxRay(p-o,d),0.0025);
        }
    }
    if phase>0.225 && phase<0.73 {
        let rel=phase-0.396;
        let pos=front+vec3f(-0.22*rel,abs(rel)*0.56,0.73*abs(rel));
        if dot(pos-o,d)<depth+0.029 {
            let fade=smoothstep(0.225,0.329,phase)*(1.0-smoothstep(0.56,0.73,phase));
            let pulse=mix(vec3f(0.89,0.048,0.37),moon,smoothstep(-0.015,0.023,rel));
            col+=pulse*fxStar(pos-o,d,0.012+0.011*exp(-abs(rel)*34.0))*fade;
        }
    }
    return col;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let v=(dpdx(rd)-dpdy(rd))*0.24;
    return 0.5*(mantle(ro,normalize(rd+v),time)+mantle(ro,normalize(rd-v),time));
}
