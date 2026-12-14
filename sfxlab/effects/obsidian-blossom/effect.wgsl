fn bloom(t:f32)->f32{
    return 0.14+0.86*smoothstep(-0.77,0.93,sin(1.51*t));
}

fn lamina(p:vec3f,k:f32,t:f32)->vec3f{
    let q=fxRotate(0.33*k+0.27*t)*p.xz;
    let sector=fxFold(q,11.0-2.0*k);
    let a=bloom(t-0.17*k);
    let hinge=1.19-0.86*a+0.224*k;
    let root=vec2f(0.049-k*0.021,0.109+k*0.032);
    let u=fxRotate(-hinge)*(vec2f(sector.x,p.y)-root);
    let len=0.364-0.048*k;
    let f=clamp(u.x/len,0.0,1.0);
    let arch=0.044*f*f-0.029*sin(3.14159*f);
    let width=(0.082-0.008*k)*(1.0-abs(2.0*f-1.0)*0.77-0.23*pow(f,8.0));
    let rib=abs(sector.y);
    let edge=rib-width;
    let shell=abs(u.y-arch-rib*0.51)-0.009*(1.09-0.61*f);
    let tip=abs(u.x-0.5*len)-0.5*len;
    return vec3f(max(max(edge,shell),tip)*0.73,edge,rib);
}

fn blossom(p:vec3f,t:f32)->vec4f{
    var hit=vec4f(2.0,0,0,0);
    for(var i=0;i<3;i++){
        let leaf=lamina(p,f32(i),t);
        if leaf.x<hit.x {hit=vec4f(leaf,f32(i));}
    }
    let bud=length(p-vec3f(0,0.226+0.156*bloom(t),0))-0.076;
    let lower=length((p-vec3f(0,0.069,0))*vec3f(1,2,1))-0.116;
    if bud<hit.x {hit=vec4f(bud,0,0,3);}
    if lower*0.5<hit.x {hit=vec4f(lower*0.5,-1,1,4);}
    return hit;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let rose=vec3f(1.0,0.056,0.29);
    let flame=vec3f(1.0,0.71,0.33);
    let iris=vec3f(0.52,0.11,1.0);
    let core=vec3f(0,0.226+0.156*bloom(time),0);
    let bound=boxRange(ro,rd,vec3f(-0.44,0,-0.44),vec3f(0.44,0.603,0.44));
    var depth=6.0;
    var z=bound.x;
    var col=fxFloor(ro,rd,rose*0.074,0.37);
    let g=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    if g>0.0 {
        let p=ro+rd*g;
        let r=length(p.xz);
        let water=fbm3(p*vec3f(28,0,97)+vec3f(0,0.61*time,0));
        let ripple=cos(91.0*r-5.63*time+6.0*water);
        let reflection=exp(-10.0*r*r);
        col+=mix(rose,iris,water)*water*water*reflection*(0.37+0.34*ripple);
    }
    for(var j=0;j<133 && z<bound.y;j++){
        let p=ro+rd*z;
        let hit=blossom(p,time);
        if hit.x<0.00029 {
            depth=z;
            let e=vec2f(0.00053,-0.00053);
            let n=normalize(e.xyy*blossom(p+e.xyy,time).x+e.yyx*blossom(p+e.yyx,time).x
                +e.yxy*blossom(p+e.yxy,time).x+e.xxx*blossom(p+e.xxx,time).x);
            let r=reflect(rd,n);
            let shine=pow(max(0.0,dot(r,normalize(vec3f(-0.67,0.73,0.59)))),21.0);
            let fres=pow(1.0-abs(dot(n,rd)),3.0);
            let glaze=0.061+0.13*smoothstep(-0.08,0.27,r.y);
            let sky=vec3f(0.39,0.54,0.76)*glaze;
            let beam=exp(-51.0*(r.x-0.19)*(r.x-0.19));
            let falloff=1.0/(1.0+64.0*dot(core-p,core-p));
            let inner=max(0.0,dot(n,normalize(core-p)));
            let color=mix(iris,rose,0.32*min(hit.w,2.0)+0.23);
            let crack=abs(fbm3(p*vec3f(21,37,21))-0.34);
            let flash=pow(0.5+0.5*cos(6.1*time-16.3*p.y),3.0);
            col=sky+vec3f(0.66,0.76,0.99)*(0.67*shine+0.29*beam);
            col+=color*(0.44*fres+0.31*fxGlow(hit.z,0.0021));
            col+=color*(0.54+0.41*flash)*fxGlow(hit.y,0.0024);
            col+=rose*falloff*(1.74*inner+flash*fxGlow(crack,0.023));
            if hit.w==3.0 {
                let molten=fbm3(p*31.0+vec3f(0,-time*2.1,0));
                col=mix(rose,flame,molten+0.34)*(1.37+0.44*flash);
            }
            break;
        }
        z+=max(0.00024,0.64*hit.x);
    }
    if dot(core-ro,rd)<depth+0.078 {
        let glow=fxRay(core-ro,rd)/0.119;
        col+=rose*exp(-glow*glow)*0.92;
    }
    for(var i=0;i<79;i++){
        let k=f32(i);
        let seed=hash21(vec2f(71,k));
        let f=fract(time*(0.43+0.19*seed)+hash21(vec2f(k,9)));
        let side=fxPolar(2.4*k+time+f*2.64)*(0.032+0.27*f*seed);
        let p=vec3f(side.x,0.23+0.491*f,side.y);
        if dot(p-ro,rd)<depth {
            let trail=fxTrail(ro,rd,p-vec3f(-side.y*0.15,0.024*f,side.x*0.15),p);
            col+=mix(rose,flame,seed)*fxGlow(trail.x,0.0017+0.002*seed)*sin(f*3.14159)*trail.y;
        }
    }
    return col;
}
