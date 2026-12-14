fn hook(i:f32,t:f32)->vec3f {
    return vec3f(0.209*i,0.652-0.073*abs(i)+0.018*sin(t*2.47+i),0.107*cos(2.63*i));
}
fn globe(i:f32,t:f32)->vec3f {
    let len=0.186+0.114*abs(i)+0.058*i;
    let tilt=0.212*sin(2.81*t+i);
    return hook(i,t)+vec3f(len*sin(tilt),-len*cos(tilt),0.048*sin(2.13*t+2.47*i));
}
fn arch(p:vec3f,t:f32)->vec3f {
    let h=clamp(p.y/0.611,0.0,1.0);
    let root=vec3f(-0.273+0.191*h*h-0.111*sin(h*3.14),p.y,-0.126);
    let bark=max(length(p.xz-root.xz)-0.021+0.011*h,max(-p.y,p.y-0.611));
    var m=vec3f(bark,1,0);
    let base=p-vec3f(-0.273,0,-0.126);
    let stone=0.42*(length(base*vec3f(1,2.33,1.17))-0.096);
    if stone<m.x {m=vec3f(stone,7,0);}
    var prev=vec3f(-0.082,0.611,-0.126);
    for(var j=0;j<3;j++){
        let i=f32(j)-1.0;
        let knot=hook(i,t);
        let next=globe(i,t);
        let wood=fxRod(p,prev,knot)-0.012;
        let stalk=fxRod(p,knot,next)-0.004;
        if min(wood,stalk)<m.x {m=vec3f(min(wood,stalk),1,0);}
        prev=knot;
        let lean=(knot.xz-next.xz)/(knot.y-next.y);
        let q=vec3f(p.xz-next.xz-(p.y-next.y)*lean,p.y-next.y).xzy;
        let r=length(q.xz);
        let v=clamp(q.y/0.124,-1.0,1.0);
        let a=atan2(q.z,q.x);
        let shape=0.887+0.103*cos(5.0*a);
        let width=0.108*pow(max(0.00001,1.0-v*v),0.61)*(0.96+0.46*v)*shape;
        let sphere=max(abs(q.y)-0.124,r-width);
        if sphere*0.56<m.x {m=vec3f(sphere*0.56,3+f32(j),a);}
        let cap=length(vec2f(r-0.021,q.y-0.124))-0.008;
        if cap<m.x {m=vec3f(cap,2,0);}
        let local=fxFold(fxRotate(0.9*i)*(p.xz-knot.xz),4.0);
        let x=clamp(local.x/0.104,0.0,1.0);
        let y=knot.y+0.021*sin(4.44*x)+0.016*x*cos(t*3.2+local.z);
        let leaf=max(max(-local.x,local.x-0.104),max(abs(p.y-y)-0.005,abs(local.y)-0.028*sin(3.14*x)));
        if leaf<m.x {m=vec3f(leaf,6,local.y);}
    }
    return m;
}
fn lanterns(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let gold=vec3f(1.0,0.718,0.168);
    let red=vec3f(0.938,0.092,0.018);
    let jade=vec3f(0.14,0.561,0.242);
    var col=fxFloor(ro,rd,red*0.18,0.381);
    let span=boxRange(ro,rd,vec3f(-0.427,0,-0.301),vec3f(0.437,0.742,0.313));
    var z=span.x;
    var stop=4.0;
    for(var k=0;k<141 && z<span.y;k++){
        let p=ro+rd*z;
        let m=arch(p,t);
        if m.x<0.00053 {
            let e=vec2f(0.00068,-0.00068);
            let n=normalize(e.xyy*arch(p+e.xyy,t).x+e.yyx*arch(p+e.yyx,t).x+
                          e.yxy*arch(p+e.yxy,t).x+e.xxx*arch(p+e.xxx,t).x);
            let light=0.37+0.64*max(0.0,dot(n,normalize(vec3f(-0.41,0.77,0.54))));
            let edge=pow(clamp(1.0+dot(n,rd),0.0,1.0),2.21);
            let grain=fbm3(81.0*p);
            col=vec3f(0.493,0.245,0.079)*light*(0.56+0.71*grain);
            if m.y==7.0 {col=mix(vec3f(0.259,0.196,0.289),jade,grain)*light;}
            if m.y==2.0 {col=fxBrass(n,rd,gold);}
            if m.y==6.0 {col=jade*light*(0.61+0.76*grain)+gold*fxGlow(m.z,0.0016)*0.52;}
            if m.y>2.0 && m.y<6.0 {
                let lane=m.y-4.0;
                let q=p-globe(lane,t);
                let rib=pow(max(0.0,cos(5.0*m.z)),14.0);
                let small=pow(abs(cos(12.5*m.z+0.41*sin(q.y*91.0))),18.0);
                let heat=0.73+0.21*sin(4.19*t+lane*2.61)+0.17*grain;
                let kernel=fxGlow(fxRay(q-vec3f(0.016*sin(t*3.21),0.034,0),rd),0.049);
                col=mix(red,gold,0.26+0.24*grain-0.27*edge)*heat;
                col+=gold*heat*(0.56*rib+0.21*small+0.46*kernel);
                col+=red*0.32*light;
            }
            col+=gold*0.19*edge;
            stop=z;
            break;
        }
        z+=m.x*0.49;
    }
    for(var j=0;j<3;j++){
        let f=f32(j)-1.0;
        let center=globe(f,t);
        let r=fxRay(center-ro,rd);
        col+=red*0.29*fxGlow(r,0.092)*(0.78+0.19*cos(4.19*t+2.61*f));
        for(var i=0;i<24;i++){
            let seed=hash21(vec2f(f,f32(i)));
            let age=fract(0.43*t+seed);
            let u=fxPolar(f32(i)*2.39996+t*1.25);
            let d=center+vec3f(u*(0.041+age*0.128),0.236*age-0.146).xzy-ro;
            if dot(d,rd)>stop {continue;}
            col+=gold*fxGlow(fxRay(d,rd),0.002+0.002*seed)*sin(3.14159*age);
        }
    }
    return col;
}
fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let dx=0.22*(dpdx(rd)-dpdy(rd));
    return 0.5*(lanterns(ro,normalize(rd+dx),t)+lanterns(ro,normalize(rd-dx),t));
}
