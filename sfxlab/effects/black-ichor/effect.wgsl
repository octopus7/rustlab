fn fusion(a: f32,b: f32,w: f32) -> f32 {
    let h=max(0.0,w-abs(a-b))/w;
    return min(a,b)-w*h*h*0.25;
}

fn thorn(row: vec3f,axis: vec3f,h: f32) -> f32 {
    let s=dot(row,axis);
    let r=length(row-axis*s);
    let slope=0.058/max(h-0.085,0.052);
    return max(max(s-h,0.094-s),(r-(h-s)*slope)*0.78);
}

fn ichor(p: vec3f,t: f32) -> f32 {
    let rush=0.5+0.5*sin(3.27*t+0.45*sin(5.2*t));
    let sphere=length(p)-0.158+0.005*sin(p.x*41.5-t*2.1)*sin(p.y*39.1+t*3.0);
    var current=sphere;
    // Taper the coronas and stagger their growth along the meridian.
    for(var i=0;i<5;i++){
        let j=f32(i)-2.0;
        let theta=0.55*j;
        let axis=vec3f(cos(theta),sin(theta),0.0);
        let count=12.0-3.0*abs(j);
        let spin=fxRotate(0.41*t+0.237*j);
        let sector=fxFold(spin*p.xz,count);
        let q=vec3f(sector.x,p.y,sector.y);
        let elongate=0.5+0.5*sin(2.14*sector.z+4.77*t+j*2.3);
        let size=0.203+0.095*rush+0.091*elongate;
        let tip=thorn(q,axis,size);
        current=fusion(current,tip,0.037);
    }
    let apex=thorn(vec3f(p.x,abs(p.y),p.z),vec3f(0,1,0),0.255+0.116*rush);
    return fusion(current,apex,0.033)*0.75;
}

fn blackRay(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let lift=0.366+0.012*sin(t*2.1);
    let turn=fxRotate(0.34*sin(1.11*t)+0.26);
    let o=vec3f(turn*(ro.xy-vec2f(0,lift)),ro.z)*1.088;
    let d=vec3f(turn*rd.xy,rd.z);
    let oil=vec3f(0.26,0.036,0.44);
    let red=vec3f(1.0,0.053,0.34);
    let blue=vec3f(0.081,0.48,1.0);
    var color=fxFloor(ro,rd,oil*0.56,0.35);
    if rd.y<0 {
        let flat=(ro-rd*ro.y/rd.y).xz;
        let r=length(flat);
        let ripple=0.271+0.036*sin(t*4.9+0.41*sin(6.0*atan2(flat.y,flat.x)));
        color*=0.24+0.76*smoothstep(0.142,0.23,r);
        color+=red*fxGlow(r-ripple,0.0025)*0.36;
        color+=blue*fxGlow(r-0.21+0.017*cos(t*3.21),0.0019)*0.53;
    }
    let bound=fxBall(o,d,0.421);
    var depth=bound.x;
    var limit=8.0;
    var fog=0.0;
    for(var i=0;i<100 && depth<bound.y;i++){
        let p=o+d*depth;
        let h=ichor(p,t);
        if h<0.00035 {
            let e=vec2f(0.00058,-0.00058);
            let n=normalize(e.xyy*ichor(p+e.xyy,t)+e.yyx*ichor(p+e.yyx,t)
                +e.yxy*ichor(p+e.yxy,t)+e.xxx*ichor(p+e.xxx,t));
            let reflectRay=reflect(d,n);
            let sharp=pow(max(0.0,dot(reflectRay,normalize(vec3f(-0.67,0.48,0.79)))),24.0);
            let lamp=exp(-49.0*pow(abs(reflectRay.x+0.36),2.0))*abs(reflectRay.z);
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.2);
            let occlude=clamp(ichor(p+n*0.061,t)/0.046,0.0,1.0);
            let pulse=exp(-123.0*abs(length(p)-0.222-0.055*sin(2.73*t)));
            let tint=mix(red,blue,0.5+0.5*reflectRay.x);
            color=vec3f(0.019,0.024,0.052)+vec3f(0.72,0.85,1.0)*sharp;
            color+=red*lamp*0.81+blue*pow(abs(reflectRay.y),6.0)*0.72;
            color+=tint*(0.69*rim+0.94*pulse);
            color*=0.34+0.74*occlude;
            limit=depth;
            break;
        }
        let ds=h*0.90;
        fog+=ds*exp(-h*43.0);
        depth+=ds;
    }
    for(var j=0;j<39;j++){
        let f=f32(j);
        let orbit=fxPolar(f*2.4+0.49*t);
        let h=2.0*(f+0.5)/39.0-1.0;
        let v=orbit*sqrt(max(0.0,1.0-h*h));
        let pulse=0.5+0.5*sin(f*4.3+3.7*t);
        let p=vec3f(v.x,h,v.y)*(0.239+0.139*pulse);
        let hit=fxBall(o-p,d,0.003+0.011*pulse);
        if hit.x<hit.y && hit.x<limit {
            let normal=normalize(o-p+hit.x*d);
            let material=mix(red,blue,0.5+0.5*sin(1.3*f));
            color=fxBrass(normal,d,material)*0.7+material*0.35;
            limit=hit.x;
        }
    }
    return color+oil*min(0.47,2.77*fog);
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let dx=dpdx(rd);
    let dy=dpdy(rd);
    return (blackRay(ro,normalize(rd+0.29*dx+0.11*dy),time)
        +blackRay(ro,normalize(rd-0.09*dx-0.32*dy),time)
        +blackRay(ro,normalize(rd-0.31*dx+0.20*dy),time))/3.0;
}
