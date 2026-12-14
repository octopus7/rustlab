// Each wedge is a rigid block sliding along its own radial line. Local
// coordinates are folded across the span, not the viewing plane.
fn stepPhase(id:f32,t:f32)->f32 {
    if id<=2.0 {return 1.0;}
    let u=fract(t*0.208-id*0.062+0.132);
    return smoothstep(0.021,0.29,u)*(1.0-smoothstep(0.72,0.976,u));
}

fn stoneArch(p:vec3f,t:f32)->vec3f{
    let root=vec3f(abs(p.x)-0.321,p.y,p.z);
    var pier=fxBox(root-vec3f(0,0.092,0),vec3f(0.044,0.072,0.110))-0.004;
    pier=min(pier,fxBox(root-vec3f(0,0.018,0),vec3f(0.060,0.016,0.132))-0.003);
    pier=min(pier,fxBox(root-vec3f(0,0.162,0),vec3f(0.061,0.015,0.132))-0.003);
    let post=fxBox(vec3f(root.xy,abs(root.z)-0.094)-vec3f(0,0.270,0),vec3f(0.026,0.102,0.025))-0.003;
    let lamp=vec3f(root.x,root.y-0.413,abs(root.z)-0.094);
    let finial=dot(abs(lamp),vec3f(0.78,0.57,0.78))-0.026;
    let trim=min(fxBox(root-vec3f(0,0.132,0),vec3f(0.052,0.005,0.116))-0.002,
        fxBox(vec3f(root.xy,abs(root.z)-0.094)-vec3f(0,0.358,0),vec3f(0.035,0.009,0.035))-0.003);
    var shape=vec3f(min(pier,post),1.0,0.0);
    if trim<shape.x {shape=vec3f(trim,2,0);}
    if finial<shape.x {shape=vec3f(finial,3,0);}

    // Check adjacent sectors explicitly as a half-formed bridge has gaps.
    for(var j=0;j<7;j++){
        let k=f32(j);
        let pulse=stepPhase(6.0-k,t);
        let s=fxRotate(k*0.215)*(vec2f(abs(p.x),p.y-0.153));
        let r=0.304+(1.0-pulse)*(0.102+0.022*sin(1.65*k+t*3.1));
        let depth=select(0.034,0.050,j==0);
        let z=p.z + (1.0-pulse)*0.086*cos(3.7*k+t*1.6);
        let surface=abs(s.x)-0.102*s.y;
        let cube=max(max(surface,abs(s.y-r)-depth),abs(z)-0.111);
        let edging=max(max(abs(s.x)-0.097*s.y,abs(s.y-r-0.020)-0.0033),abs(z)-0.114);
        if cube<shape.x {shape=vec3f(cube,4,k);}
        if edging<shape.x {shape=vec3f(edging,2,k);}
    }
    return shape;
}

fn span(o:vec3f,d:vec3f,t:f32)->vec3f{
    let twist=fxRotate(-0.31);
    let u=twist*o.xz;
    let v=twist*d.xz;
    let ro=vec3f(u.x,o.y,u.y)*1.064;
    let rd=vec3f(v.x,d.y,v.y);
    let range=boxRange(ro,rd,vec3f(-0.53,0.0,-0.24),vec3f(0.53,0.71,0.24));
    let aqua=vec3f(0.19,0.91,1.0);
    let brass=vec3f(1.0,0.65,0.21);
    var color=fxFloor(o,d,aqua*0.125,0.34);
    let plane=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    if plane>0.0 {
        let f=(ro+plane*rd).xz;
        let ring=exp(-11.0*dot(f,f));
        let reach=smoothstep(0.27,0.35,abs(f.x));
        let streak=pow(0.5+0.5*sin(97.0*f.y+16.0*fbm3(vec3f(f*12.4,-t*0.7))-3.7*t),6.0);
        color+=aqua*ring*streak*0.34*(1.0-reach);
    }
    var limit=4.0;
    var l=range.x;
    for(var i=0;i<121 && l<range.y;i++){
        let p=ro+rd*l;
        let sd=stoneArch(p,t);
        if sd.x<0.00027 {
            limit=l;
            let e=vec2f(0.00052,-0.00052);
            let n=normalize(e.xyy*stoneArch(p+e.xyy,t).x + e.yyx*stoneArch(p+e.yyx,t).x
                +e.yxy*stoneArch(p+e.yxy,t).x + e.xxx*stoneArch(p+e.xxx,t).x);
            let g=fbm3(p*vec3f(39.0,64.0,28.0));
            let grain=noise3(p*370.0);
            let sun=0.41+0.55*max(0.0,dot(n,normalize(vec3f(-0.23,0.82,0.41))));
            let shadow=0.34+0.47*smoothstep(0.07,0.50,p.y);
            let stone=vec3f(0.62,0.69,0.81)*(0.45+0.78*g+0.16*grain);
            color=stone*sun*shadow;
            if sd.y==1.0 {
                let jamb=abs(abs(p.x)-0.321);
                let pillar=step(0.181,p.y);
                let fluting=abs(abs(jamb-0.012)-0.007);
                let rune=abs(jamb+0.24*abs(p.y-0.266)-0.014);
                let reveal=smoothstep(0.101,0.116,abs(p.z));
                color+=brass*0.63*reveal*pillar*fxGlow(rune,0.0014);
                color+=brass*0.17*fxGlow(fluting,0.0016)*(1.0-pillar);
            }
            if sd.y==2.0 {color=fxBrass(n,rd,brass);}
            if sd.y==3.0 {color=aqua*0.34+fxBrass(n,rd,aqua);}
            if sd.y==4.0 {
                let s=fxRotate(sd.z*0.215)*(vec2f(abs(p.x),p.y-0.153));
                let state=stepPhase(6.0-sd.z,t);
                let r=0.304+(1.0-state)*(0.102+0.022*sin(1.65*sd.z+t*3.1));
                let glyph=abs(abs(s.x)+abs(s.y-r+0.005)-0.013);
                let endcap=abs(p.z+(1.0-state)*0.086*cos(3.7*sd.z+t*1.6));
                color+=aqua*fxGlow(glyph,0.0018)*smoothstep(0.102,0.108,endcap);
                let top=smoothstep(0.029,0.033,s.y-r);
                let centerline=abs(abs(s.x)+0.55*abs(endcap)-0.024);
                let strip=abs(abs(endcap)-0.081);
                let pattern=min(strip,min(abs(strip-0.009),centerline));
                color+=top*fxGlow(pattern,0.0016)*mix(brass,aqua,state)*0.79;
                color+=aqua*0.224*abs(sin(state*3.14159));
                color+=aqua*max(0.0,dot(n,normalize(vec3f(0,0.14,0)-p)))*0.34;
            }
            break;
        }
        l+=sd.x*0.86;
    }
    for(var i=0;i<4;i++){
        let p=vec3f(select(-0.321,0.321,i%2==0),0.413,select(-0.094,0.094,i<2))-ro;
        if dot(p,rd)<limit+0.064 {color+=aqua*fxStar(p,rd,0.009)*0.68;}
    }
    for(var i=0;i<64;i++){
        let k=f32(i);
        let age=fract(0.69*t+0.618*k);
        let x=0.52*(hash21(vec2f(k,3.8))-0.5);
        let y=0.13+sqrt(0.27*0.27-x*x);
        let q=vec3f(x,age*y,0.103*sin(0.7*k+age*4.1));
        let tr=fxTrail(ro,rd,q,q-vec3f(0.0,0.032*age,0));
        if tr.z<limit {color+=mix(brass,aqua,age)*fxGlow(tr.x,0.0019)*sin(3.14159*age);}
    }
    return color;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let offset=0.23*(dpdx(rd)+dpdy(rd));
    return 0.5*(span(ro,normalize(rd+offset),time)+span(ro,normalize(rd-offset),time));
}
