fn surge(t:f32)->f32{
    return 0.5+0.5*sin(1.63*t-0.91);
}
fn wormFrame(p:vec3f,t:f32)->vec3f{
    let a=surge(t);
    let origin=vec3f(0.074*sin(t*1.59),0.151+0.238*a,0.118);
    let u=p-origin;
    let tilt=fxRotate(1.21-0.69*a);
    let q=vec3f(u.x,tilt*u.yz);
    let bend=min(0.0,q.z);
    return vec3f(q.x-0.16*sin(6.4*bend)*bend,q.y+1.27*bend*bend,q.z-0.23*bend*bend);
}
fn maw(p:vec3f,t:f32)->vec2f{
    let q=wormFrame(p,t);
    let r=length(q.xy);
    let a=surge(t);
    let open=0.094+0.094*a;
    let ridges=0.013*cos(69.0*q.z)+0.004*sin(137.0*q.z);
    let width=0.231+0.034*a+0.146*min(0.0,q.z)+ridges;
    let outside=r-width;
    let inner=open+0.28*q.z-r;
    let tube=max(max(outside,inner),q.z);
    let grooves=0.0038*cos(34.0*atan2(q.y,q.x)+4.3*r);
    let lip=length(vec2f(r-open-0.036,q.z))-0.045+grooves;
    var hit=vec2f(min(lip,tube),select(0.0,1.0,lip<tube));
    let throat=max(r-0.167,abs(q.z+0.296)-0.019);
    if throat<hit.x {hit=vec2f(throat,2);}
    for(var j=0;j<3;j++){
        let k=f32(j);
        let fold=fxFold(fxRotate(0.17*k+0.32*sin(2.47*t+k))*q.xy,17.0-2.0*k);
        let root=open-0.026*k;
        let z0=0.011-0.079*k;
        let len=(0.082-0.011*k)*(0.63+0.37*a);
        let f=clamp((root-fold.x)/len,0.0,1.0);
        let angle=0.009*sin(8.71*fold.z+2.0*k);
        let y=fold.y-0.017*f;
        let z=q.z-z0-(0.063+angle)*sin(1.96*f);
        let fang=length(vec3f(fold.x-root+len*f,y,z))-(0.011+0.008*a)*(1.05-f);
        if fang<hit.x {hit=vec2f(fang*0.76,3);}
    }
    let petal=fxFold(q.xy,9.0);
    let scale=length(vec3f(petal.x-width,petal.y*0.76,q.z*0.49+0.036))-0.036;
    if scale<hit.x {hit=vec2f(scale,4);}
    return hit;
}
fn carapace(p:vec3f,rd:vec3f,n:vec3f,id:f32,t:f32)->vec3f{
    let q=wormFrame(p,t);
    let v=fbm3(q*vec3f(39,38,66));
    let grit=noise3(q*191.0);
    let sun=max(0.0,dot(n,normalize(vec3f(-0.59,0.87,0.32))));
    let lit=(0.38+0.73*sun)*(0.84+0.23*grit);
    let red=vec3f(1.0,0.19,0.041);
    let gold=vec3f(1.0,0.69,0.16);
    let r=length(q.xy);
    var col=mix(vec3f(0.21,0.084,0.039),vec3f(0.71,0.39,0.17),v)*lit;
    if id==1.0 {col=vec3f(0.37,0.074,0.051)*lit*(0.73+0.81*v);}
    if id==2.0 {col=vec3f(0.081,0.017,0.017);}
    if id==3.0 {col=vec3f(0.94,0.83,0.61)*lit;}
    if id==4.0 {col*=0.65;
        let mark=fxFold(q.xy,9.0);
        col+=gold*fxGlow(length(vec2f(mark.y,q.z+0.061))-0.013,0.0037);
    }
    let heat=exp(-11.4*r)*surge(t);
    col+=red*heat*1.46+gold*pow(heat,3.0);
    let ring=fxGlow(fract(q.z*11.0)-0.5,0.024);
    if id==0.0 {col+=red*ring*(0.51+0.37*cos(t*6.6+q.z*31.0));}
    return col;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let t=time;
    let box=boxRange(ro,rd,vec3f(-0.426,0,-0.743),vec3f(0.426,0.78,0.41));
    var z=box.x;
    var col=studio(rd);
    var depth=6.0;
    let sand=vec3f(0.94,0.51,0.21);
    let g=fxPlane(ro,rd,vec3f(0,1,0),0.021);
    if g>0.0 {
        let p=ro+g*rd;
        let r=length(p.xz);
        let grit=fbm3(p*47.0);
        let ridge=cos(94.0*r-9.6*t+3.2*grit);
        col+=sand*(1.0-smoothstep(0.17,0.53,r))*(0.36+0.46*grit+0.086*ridge);
        depth=g;
    }
    for(var i=0;i<154 && z<min(depth,box.y);i++){
        let p=ro+rd*z;
        let hit=maw(p,t);
        if hit.x<0.00032 {
            let e=vec2f(0.00067,-0.00067);
            let n=normalize(e.xyy*maw(p+e.xyy,t).x+e.yyx*maw(p+e.yyx,t).x
                +e.yxy*maw(p+e.yxy,t).x+e.xxx*maw(p+e.xxx,t).x);
            col=carapace(p,rd,n,hit.y,t);
            depth=z;
            break;
        }
        z+=0.46*hit.x;
    }
    for(var j=0;j<139;j++){
        let k=f32(j);
        let seed=hash21(vec2f(k,23));
        let f=fract(0.91*t+hash21(vec2f(8,k)));
        let dir=fxPolar(k*2.39996);
        let xz=dir*(0.19+0.223*f+0.052*seed);
        let h=0.014+f*(1.0-f)*seed*(0.47+0.94*surge(t));
        let delta=vec3f(xz.x,h,xz.y)-ro;
        if dot(delta,rd)>depth {continue;}
        let dist=fxRay(delta,rd);
        let fade=sin(f*3.14159);
        col+=sand*fxGlow(dist,0.0024+0.002*seed)*fade;
        col=mix(col,sand*0.74,exp(-dist*28.0)*0.21*fade);
    }
    return col;
}
