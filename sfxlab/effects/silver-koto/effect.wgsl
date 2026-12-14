// Thirteen silk strings rest on staggered ivory bridges above a paulownia soundboard.
fn bridge(index: f32) -> f32 {
    return -0.198+0.0286*index+0.026*sin(0.73*index);
}

fn kotoBoard(q: vec3f) -> vec2f {
    let p=vec3f(q.x,q.y+0.19*q.x*q.x+0.42*q.z*q.z,q.z);
    let top=0.91*fxBox(p-vec3f(0,-0.042,0),vec3f(0.354,0.034,0.149))-0.009;
    var h=vec2f(top,1);
    let rim=fxBox(vec3f(p.x,p.y+0.018,abs(p.z)-0.155),vec3f(0.348,0.004,0.004))-0.003;
    let band=fxBox(vec3f(abs(p.x)-0.289,p.y+0.041,p.z),vec3f(0.009,0.041,0.154))-0.004;
    let runner=fxBox(vec3f(abs(p.x)-0.311,p.y-0.012,p.z),vec3f(0.006,0.014,0.15))-0.003;
    if min(min(band,runner),rim)<h.x {h=vec2f(min(min(band,runner),rim),2);}
    let foot=fxBox(vec3f(abs(q.x)-0.268,q.y+0.111,q.z),vec3f(0.021,0.034,0.128))-0.004;
    if foot<h.x {h=vec2f(foot,3);}
    let center=round(p.z/0.022+6.0);
    for(var j=-1;j<=1;j++){
        let index=clamp(center+f32(j),0.0,12.0);
        let z=q.z-(index-6.0)*0.022;
        let hardware=length(vec3f(abs(p.x)-0.336,p.y-0.006,z))-0.008;
        if hardware<h.x {h=vec2f(hardware,2);}
        let u=vec3f(q.x-bridge(index),q.y,z);
        let hgt=0.056;
        let saddle=fxRod(u,vec3f(0,-0.008,0),vec3f(0,hgt,0))-0.005;
        let legs=fxRod(vec3f(abs(u.x),u.yz),vec3f(0,hgt,0),vec3f(0.026,-0.019,0))-0.005;
        if min(saddle,legs)<h.x {h=vec2f(min(saddle,legs),4);}
    }
    return h;
}

fn silkRay(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let spin=fxRotate(0.48*sin(0.86*time));
    let lean=fxRotate(-0.36-0.095*cos(1.31*time));
    let local=ro-vec3f(0,0.235+0.019*sin(time*2.22),0);
    let a=vec3f(spin*local.xz,local.y).xzy;
    let b=vec3f(spin*rd.xz,rd.y).xzy;
    let o=vec3f(a.x,lean*a.yz);
    let d=vec3f(b.x,lean*b.yz);
    let gold=vec3f(1.0,0.668,0.21);
    let rose=vec3f(1.0,0.212,0.365);
    let ivory=vec3f(1.0,0.892,0.73);
    var color=fxFloor(ro,rd,vec3f(0.21,0.073,0.064),0.345);
    let box=boxRange(o,d,vec3f(-0.37,-0.152,-0.169),vec3f(0.37,0.072,0.169));
    var t=box.x;
    var depth=10.0;
    for(var i=0;i<121 && t<box.y;i++){
        let p=o+d*t;
        let h=kotoBoard(p);
        if h.x<0.00038 {
            let e=vec2f(0.00043,-0.00043);
            let n=normalize(e.xxx*kotoBoard(p+e.xxx).x+e.xyy*kotoBoard(p+e.xyy).x+
                e.yxy*kotoBoard(p+e.yxy).x+e.yyx*kotoBoard(p+e.yyx).x);
            let lit=0.64+0.36*dot(n,normalize(vec3f(-0.42,0.85,0.47)));
            let grain=0.76+0.45*noise3(p*vec3f(18,184,231));
            color=vec3f(0.52,0.159,0.053)*grain*lit;
            if h.y==1.0 {
                let fringe=fxFold(vec2f(fract(p.x*8.6+0.5)-0.5,(p.y+0.064)*9.0),5.0);
                let petal=length((fringe.xy-vec2f(0.099,0))*vec2f(0.77,1.0));
                if abs(p.z)>0.142 && petal<0.061 {color=gold*lit;}
                if abs(p.x)>0.29 {color*=vec3f(0.34,0.25,0.18);}
            }
            if h.y==2.0 {color=fxBrass(n,d,gold);}
            if h.y==3.0 {color=fxBrass(n,d,vec3f(0.202,0.044,0.019));}
            if h.y==4.0 {color=ivory*lit;}
            depth=t;
            break;
        }
        t+=min(0.017,h.x*0.79);
    }
    for(var i=0;i<13;i++){
        let k=f32(i);
        let age=fract((time*4.73-k*5.0)/13.0);
        let z=(k-6.0)*0.022;
        let high=vec3f(bridge(k),0.06,z);
        let low=vec3f(-0.311,0.011-0.42*z*z,z);
        let right=vec3f(0.311,low.y,z);
        let pulse=exp(-8.0*age);
        var near=8.0;
        let left=fxTrail(o,d,low,high);
        if left.z<depth {near=left.x;}
        var prior=high;
        for(var j=1;j<=14;j++){
            let u=f32(j)/14.0;
            let point=mix(high,right,u)+vec3f(0,0.015*sin(103.0*age)*pulse*sin(u*3.14159),0);
            let h=fxTrail(o,d,prior,point);
            if h.z<depth {near=min(near,h.x);}
            prior=point;
        }
        color+=(ivory*0.37+rose*1.25*pulse)*fxGlow(near,0.00148+0.0025*pulse);
        if dot(high-o,d)<depth+0.015 {color+=rose*pulse*fxStar(high-o,d,0.0077);}
        let blossom=high+vec3f(0.074*sin(7.3*age+k),0.417*age,0.105*sin(4.8*age+2.3*k));
        let normal=normalize(vec3f(sin(5.1*age+k),0.72,0.85+0.64*cos(6.7*age+k)));
        let h=fxPlane(o,d,normal,dot(normal,blossom));
        if h>0.0 && h<depth {
            let x=normalize(cross(normal,vec3f(1,0,0)));
            let y=cross(normal,x);
            let v=o+d*h-blossom;
            let uv=fxRotate(time*2.62+k)*vec2f(dot(v,x),dot(v,y));
            let f=fxFold(uv,5.0);
            let dist=length((f.xy-vec2f(0.019,0))*vec2f(0.731,1.0));
            let petal=(1.0-smoothstep(0.009,0.012,dist));
            color+=((rose+0.066)*petal+gold*fxGlow(length(uv),0.007))*sqrt(1.0-age);
        }
        if dot(blossom-o,d)<depth {
            color+=rose*(1.0-age)*0.31*fxGlow(fxRay(blossom-o,d),0.024);
            color+=gold*(1.0-age)*fxStar(blossom-o,d,0.0025);
        }
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let du=dpdx(rd);
    let dv=dpdy(rd);
    return 0.5*(silkRay(ro,normalize(rd+0.23*(du+dv)),time)
             + silkRay(ro,normalize(rd-0.23*(du+dv)),time));
}
