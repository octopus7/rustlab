// Two roses trace the partners' turns in red and ivory satin.
fn partner(t: f32, side: f32) -> vec3f {
    let a=2.34*t+1.59;
    let r=0.177+0.065*sin(3.19*t);
    return vec3f(r*cos(a)*side,0.328+0.142*sin(2.0*a+side*0.51),r*sin(a)*side);
}

fn blossom(p: vec3f) -> f32 {
    var h=0.39;
    for(var i=0;i<4;i++){
        let k=f32(i);
        let q=fxFold(fxRotate(k*1.46)*p.xy,5.0+k);
        let r=0.031+0.019*k;
        let v=vec3f(q.x-r,q.y,p.z-0.027+0.015*k);
        let l=length(v*vec3f(1,1.07,0.74));
        let petal=max(0.69*abs(l-0.034-0.002*k)-0.003,0.48*(v.z-0.016-0.72*v.x));
        h=min(h,petal);
    }
    let leaves=fxFold(p.xy,5.0);
    let calyx=length(vec3f((leaves.x-0.048)*0.46,leaves.y,1.38*(p.z+0.083-0.21*leaves.x)))-0.026;
    return min(min(calyx*0.69,h),length(p-vec3f(0,0,0.047))-0.014);
}

fn tangoRay(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let red=vec3f(1,0.041,0.098);
    let cream=vec3f(1,0.714,0.359);
    var rgb=fxFloor(ro,rd,red*0.138,0.341);
    var depth=10.0;
    for(var i=0;i<2;i++){
        let side=2.0*f32(i)-1.0;
        let tint=select(red,cream,i==1);
        let center=partner(time,side);
        let turn=fxRotate(side*time*1.32);
        let lean=fxRotate(0.59+0.38*sin(2.4*time+side));
        let q=ro-center;
        let a=vec3f(q.x,lean*q.yz);
        let b=vec3f(rd.x,lean*rd.yz);
        let o=vec3f(turn*a.xy,a.z);
        let d=vec3f(turn*b.xy,b.z);
        let range=fxBall(o,d,0.157);
        var t=range.x;
        for(var j=0;j<99 && t<min(depth,range.y);j++){
            let p=o+t*d;
            let h=blossom(p);
            if h<0.00035 {
                let e=vec2f(0.00044,-0.00044);
                let n=normalize(e.xxx*blossom(p+e.xxx)+e.xyy*blossom(p+e.xyy)+e.yxy*blossom(p+e.yxy)+e.yyx*blossom(p+e.yyx));
                let lit=0.53+0.46*dot(n,normalize(vec3f(-0.48,0.76,0.61)));
                rgb=tint*lit+vec3f(0.36,0.163,0.071)*pow(1.0-abs(dot(n,d)),2.59);
                if p.z< -0.061 {rgb=vec3f(0.092,0.437,0.114)*lit;}
                depth=t;
                break;
            }
            t+=h*0.89;
        }
    }
    for(var i=0;i<2;i++){
        let side=2.0*f32(i)-1.0;
        let tint=select(red,cream,i==1);
        for(var row=0;row<9;row++){
            let k=(f32(row)-4.0)*0.009;
            var prior=partner(time,side);
            var near=10.0;
            var strength=0.0;
            for(var j=1;j<=47;j++){
                let u=f32(j)/47.0;
                let p=partner(time-u*1.51,side)+k*vec3f(sin(u*10.0),cos(u*12.0),sin(u*7.0));
                let h=fxTrail(ro,rd,prior,p);
                if h.z<depth && h.x<near {near=h.x;strength=1.0-u;}
                prior=p;
            }
            rgb+=tint*strength*select(0.248,0.89,abs(k)>0.031)*fxGlow(near,0.0037);
        }
        for(var j=0;j<29;j++){
            let k=f32(j);
            let u=fract(time*0.72+k*0.61803);
            let p=partner(time-u*1.39,side)+vec3f(cos(k),-1.43*u,sin(k))*0.096;
            if dot(p-ro,rd)<depth {rgb+=cream*(1.0-u)*fxStar(p-ro,rd,0.0039);}
        }
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(tangoRay(ro,normalize(rd+0.23*(du+dv)),time)
             + tangoRay(ro,normalize(rd-0.23*(du+dv)),time));
}
