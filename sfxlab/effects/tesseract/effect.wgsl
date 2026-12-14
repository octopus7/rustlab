// Project a rigid 4-cube after rotations in the XW, YZ and ZW planes.
// With a 4D eye at w=5.4, every vertex remains inside the preview sphere.
fn portalPoint(index:u32,t:f32)->vec4f {
    let bits=vec4u(index,index>>1u,index>>2u,index>>3u)&vec4u(1u);
    let p=vec4f(bits)*2.0-1.0;
    let xw=fxRotate(0.88*t)*p.xw;
    let yz=fxRotate(0.32*t+0.25)*p.yz;
    let zw=fxRotate(0.61*t)*vec2f(yz.y,xw.y);
    let xy=fxRotate(0.43*t)*vec2f(xw.x,yz.x);
    let k=5.4/(5.4-zw.y);
    return vec4f(vec3f(xy,zw.x)*k*0.163,k);
}

fn prism(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let o=ro-fxCenter;
    let rd2=fxRay(o,rd);
    let pink=vec3f(0.98,0.12,0.52);
    let blue=vec3f(0.106,0.64,1.0);
    let opal=vec3f(0.62,0.94,1);
    var color=studio(rd)+vec3f(0.067,0.03,0.16)*exp(-25.0*rd2*rd2);
    var points:array<vec4f,16>;
    for(var i=0u;i<16u;i++){
        points[i]=portalPoint(i,time);
    }
    var nearest=8.0;
    var radiance=vec3f(0);
    for(var i=0u;i<16u;i++){
        let a=points[i];
        let seed=hash21(vec2f(f32(i),1.1));
        let tint=mix(blue,pink,smoothstep(0.77,1.26,a.w));
        let radius=0.0155*a.w;
        let sphere=fxBall(o-a.xyz,rd,radius);
        if sphere.x<sphere.y && sphere.x<nearest {
            nearest=sphere.x;
            let n=normalize(o+rd*nearest-a.xyz);
            let spec=1.0-saturate(-dot(rd,n));
            color=fxBrass(n,rd,vec3f(0.43,0.36,0.72))+tint*0.66+opal*spec*spec;
        }
        let star=pow(0.5+0.5*sin(4.7*time+seed*fxTau),8.0);
        radiance+=tint*fxGlow(fxRay(o-a.xyz,rd),radius)*0.33+opal*fxStar(a.xyz-o,rd,0.005)*star;
        for(var j=0u;j<4u;j++) {
            let other=i^(1u<<j);
            if other<i {continue;}
            let b=points[other];
            let segment=fxTrail(o,rd,a.xyz,b.xyz);
            let along=segment.y;
            let w=mix(a.w,b.w,along);
            let width=w*0.0043;
            let accent=mix(blue,pink,smoothstep(0.72,1.35,w));
            let front=segment.z-sqrt(max(0.0,width*width-segment.x*segment.x));
            if front<nearest && segment.x<width {
                nearest=front;
                let n=normalize(o+rd*front-mix(a.xyz,b.xyz,along));
                let facets=0.52+0.32*cos(14.0*fxTau*along);
                color=fxBrass(n,rd,vec3f(0.21,0.19,0.32))+accent*facets;
            }
            let pulse=fract(0.75*time+f32(j)*0.25+seed);
            let delta=length(vec2f(segment.x,(along-pulse)*0.24));
            let sparks=fxGlow(delta,0.0055)*sin(fxTau*0.5*pulse);
            radiance+=accent*fxGlow(segment.x,width)*0.42+mix(accent,opal,0.63)*sparks;
        }
    }
    let ripple=fract(time*0.57);
    color+=blue*fxGlow(rd2-0.355*ripple,0.007)*sin(ripple*fxTau*0.5)*0.23;
    return color+radiance;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let du=(dpdx(rd)+dpdy(rd))*0.27;
    return 0.5*(prism(ro,normalize(rd-du),time)+prism(ro,normalize(rd+du),time));
}
