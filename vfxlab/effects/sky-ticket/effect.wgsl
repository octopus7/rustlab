var<private> beat:f32;
var<private> wingTime:f32;
var<private> loft:f32;

fn coupon(p:vec3f)->vec3f {
    return vec3f(p.x,p.y,p.z-0.023*sin(15.0*p.x+wingTime*0.72));
}

fn quill(p:vec3f)->vec3f {
    let q=fxRotate(-0.14-0.61*beat)*vec2f(abs(p.x)-0.159,p.y-0.014);
    let z=p.z-0.031*beat+0.88*q.x*q.x;
    return vec3f(q,z);
}

fn voyageSurface(p:vec3f)->vec2f {
    let q=coupon(p);
    let border=fxBox(q,vec3f(0.16,0.092,0.003))-0.008;
    let notch=length(vec2f(abs(q.x)-0.171,q.y))-0.024;
    let bites=length(vec2f(abs(q.x)-0.158,abs(q.y)-0.091))-0.027;
    var hit=vec2f(max(border,-min(notch,bites))*0.79,1);
    let hinge=length(vec3f(abs(p.x)-0.158,p.y-0.025,p.z))-0.032;
    if hinge<hit.x {hit=vec2f(hinge,2);}
    let w=quill(p);
    if w.x> -0.046 {
        for(var i=0;i<6;i++){
            let k=f32(i);
            let a=0.47-k*0.184;
            let v=fxRotate(-a)*w.xy;
            let extent=(0.232-0.014*k)*(0.52+0.48*loft);
            let f=clamp(v.x/extent,0.0,1.0);
            let taper=0.031*(1.0-f*f*f);
            let width=abs(v.y+0.022*sin(f*3.14))-taper;
            let plume=max(max(width,max(-v.x,v.x-extent)),abs(w.z+0.004*k+0.31*abs(v.y))-0.008);
            if 0.62*plume<hit.x {hit=vec2f(0.62*plume,3+k);}
        }
    }
    return hit;
}

fn voyage(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let gold=vec3f(1.0,0.63,0.18);
    let phase=fract(time*0.247);
    loft=smoothstep(0.034,0.29,phase)*(1.0-smoothstep(0.76,0.988,phase));
    beat=sin(time*5.16)*0.78;
    wingTime=time;
    let tilt=fxRotate(0.14*sin(2.09*time));
    let sky=vec3f(0.02,0.61,0.47);
    let cream=vec3f(0.97,0.92,0.81);
    let ink=vec3f(0.036,0.127,0.269);
    let turn=fxRotate(0.46+0.27*sin(1.86*time));
    let eye=ro-vec3f(0,0.194+0.21*loft+0.026*beat,0);
    let xo=turn*eye.xz;
    let xd=turn*rd.xz;
    let o=vec3f(tilt*vec2f(xo.x,eye.y),xo.y);
    let d=vec3f(tilt*vec2f(xd.x,rd.y),xd.y);
    var col=fxFloor(ro,rd,sky*(0.29+loft*0.13),0.341);

    let span=boxRange(o,d,vec3f(-0.412,-0.243,-0.16),vec3f(0.412,0.279,0.121));
    var depth=span.x;
    var last=7.0;
    for(var i=0;i<111 && depth<span.y;i++){
        let p=o+d*depth;
        let hit=voyageSurface(p);
        if hit.x<0.00036 {
            last=depth;
            let e=vec2f(0.00055,-0.00055);
            let n=normalize(e.xyy*voyageSurface(p+e.xyy).x+e.yyx*voyageSurface(p+e.yyx).x+
                            e.yxy*voyageSurface(p+e.yxy).x+e.xxx*voyageSurface(p+e.xxx).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.67,0.78,0.48))));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let mat=i32(hit.y);
            col=fxBrass(n,d,gold)+gold*(0.14+0.23*light);
            if mat==1 {
                let q=coupon(p);
                let border=min(0.156-abs(q.x),0.086-abs(q.y));
                let notch=length(vec2f(abs(q.x)-0.169,q.y))-0.036;
                let edge=min(border,notch);
                let raw=0.62+light*0.38+0.14*noise3(p*114.0);
                col=cream*raw;
                if edge<0 {col=sky*raw;}
                col+=gold*fxGlow(edge,0.0023)*0.76;
                let left=q.x*sign(q.z);
                let stub=abs(left-0.075);
                if stub<0.002 && abs(fract(q.y*82.0)-0.5)<0.33 {col=ink;}
                if left>0.087 && left<0.133 && abs(q.y)<0.057 {
                    let sealRow=abs(q.y-0.036*round(q.y/0.036));
                    let stamp=abs(left-0.108)+sealRow*0.84-0.013;
                    if stamp<0.0 {col=select(ink,sky,stamp< -0.005);}
                }
                let seal=vec2f(left+0.037,q.y);
                let ring=abs(length(seal)-0.064);
                let wing=vec2f(seal.x,seal.y-0.009);
                let balloon=length(vec2f(wing.x,0.89*wing.y))-0.034-0.159*wing.y;
                let basket=max(abs(wing.x)-0.012,abs(wing.y+0.05)-0.008);
                let cord=max(abs(abs(wing.x)-0.01)-0.0017,abs(wing.y+0.034)-0.009);
                if min(balloon,min(basket,cord))<0 || ring<0.003 {col=ink;}
                if balloon< -0.003 && abs(wing.x)<0.013 {col=sky;}
                if balloon< -0.003 && abs(abs(wing.x)-0.017)<0.002 {col=gold;}
                col+=gold*fxGlow(ring-0.006,0.0018)*0.62;
            }
            if mat>=3 {
                let w=quill(p);
                let k=f32(mat-3);
                let v=fxRotate(-0.47+0.184*k)*w.xy;
                let extent=(0.232-0.014*k)*(0.52+0.48*loft);
                let f=clamp(v.x/extent,0.0,1.0);
                let u=v.y+0.022*sin(f*3.14);
                let shaft=0.031*(1.0-f*f*f)-abs(u);
                let barb=cos(331.0*(v.x-0.86*abs(u)));
                col=mix(cream,sky,0.11*k+0.13*f)*(0.62+0.39*light+0.039*barb);
                col+=gold*(0.37*fxGlow(u,0.0016)+0.31*fxGlow(shaft,0.0019));
                col+=cream*rim*0.18;
            }
            break;
        }
        depth+=hit.x*0.81;
    }
    for(var i=0;i<69;i++){
        let k=f32(i);
        let h=hash21(vec2f(k,9.0));
        let age=fract(time*0.76+h);
        let dir=fxPolar(2.4*k+age*0.45);
        let extent=dir*(0.075+h*0.218);
        let a=vec3f(extent.x,0.052+0.271*(1.0-age),extent.y);
        let b=a+vec3f(0,0.033+0.061*h,0.031*(1.0-age));
        let line=fxTrail(ro,rd,b,a);
        let dye=mix(sky,gold,h);
        let fade=loft*sin(age*3.14159);
        if line.z<last {col+=dye*fxGlow(line.x,0.0018)*fade*line.y;}
        if dot(a-ro,rd)<last {col+=dye*fxStar(a-ro,rd,0.0023)*fade;}
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(voyage(ro,normalize(rd+footprint),time) + voyage(ro,normalize(rd-footprint),time));
}
