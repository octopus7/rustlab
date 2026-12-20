var<private> openShop:f32;
var<private> cartTurn:mat2x2f;

fn wares(p:vec3f)->vec3f {
    let item=clamp(round(p.x/0.092),-2.0,2.0);
    return vec3f(p.x-item*0.092,p.y-0.281-0.0012*cos(3.71*item),p.z-0.076);
}

fn shopSurface(p:vec3f)->vec2f {
    let x=abs(p.x);
    let y=p.y;
    let z=abs(p.z);
    let shelf=fxBox(p-vec3f(0,0.182,0),vec3f(0.233,0.048,0.112))-0.008;
    let bar=fxBox(p-vec3f(0,0.233,0),vec3f(0.251,0.008,0.129))-0.005;
    let post=fxBox(vec3f(x-0.224,y-0.359,p.z+0.087),vec3f(0.011,0.143,0.012))-0.003;
    let crown=fxBox(p-vec3f(0,0.505,-0.087),vec3f(0.277,0.012,0.014));
    var hit=vec2f(min(min(shelf,bar),min(post,crown)),1);
    let wheel=vec2f(x-0.165,y-0.111);
    let spoke=fxFold(cartTurn*wheel,8.0);
    let hub=length(vec3f(wheel,z-0.136))-0.025;
    let rim=length(vec2f(length(wheel)-0.097,z-0.134))-0.012;
    let rod=fxBox(vec3f(spoke.x-0.047,spoke.y,z-0.134),vec3f(0.046,0.006,0.007))-0.002;
    let axle=fxRod(vec3f(x,y,z),vec3f(0.165,0.111,0),vec3f(0.165,0.111,0.151))-0.022;
    let brass=min(min(hub,rim),axle);
    if brass<hit.x {hit=vec2f(brass,2);}
    if rod<hit.x {hit=vec2f(rod,1);}
    let width=0.082+0.203*openShop;
    let t=(p.z+0.105)/width;
    let height=0.511+0.038*sin(t*3.14)-0.062*t*t;
    let canopy=max(max(abs(y-height)-0.008,x-0.292),max(-p.z-0.105,p.z+0.105-width))*0.51;
    let pleat=p.x-0.065*round(p.x/0.065);
    let fold=max(max(abs(p.z+0.105-width)-0.007,x-0.292),max(y-0.449,0.409-y+11.0*pleat*pleat));
    let cloth=min(canopy,fold);
    if cloth<hit.x {hit=vec2f(cloth,3);}
    let q=wares(p);
    let body=length(q)-0.034;
    let neck=max(length(q.xz)-0.012,abs(q.y-0.034)-0.023);
    let cork=max(length(q.xz)-0.017,abs(q.y-0.061)-0.006);
    let vial=min(body,neck);
    if vial<hit.x {hit=vec2f(vial,4);}
    if cork<hit.x {hit=vec2f(cork,2);}
    let cord=fxRod(vec3f(x,y,p.z),vec3f(0.266,0.502,-0.084),vec3f(0.266,0.415,-0.084))-0.004;
    let lamp=length(vec3f(x-0.266,0.69*(y-0.389),p.z+0.084))-0.031;
    if cord<hit.x {hit=vec2f(cord,2);}
    if lamp<hit.x {hit=vec2f(lamp,5);}
    return hit;
}

fn shop(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let gold=vec3f(1.0,0.63,0.18);
    let phase=fract(time*0.221);
    openShop=smoothstep(0.106,0.338,phase)*(1.0-smoothstep(0.72,0.923,phase));
    let roll=0.084*sin(phase*fxTau)*(1.0-openShop);
    cartTurn=fxRotate(roll*10.0);
    let silk=vec3f(0.89,0.074,0.153);
    let oak=vec3f(0.61,0.285,0.074);
    let turn=fxRotate(0.29+0.239*sin(time*1.307));
    let eye=ro-vec3f(roll,0,0);
    let xo=turn*eye.xz;
    let xd=turn*rd.xz;
    let o=vec3f(xo.x,eye.y,xo.y);
    let d=vec3f(xd.x,rd.y,xd.y);
    var col=fxFloor(ro,rd,mix(oak,silk,0.46)*0.25,0.341);

    let span=boxRange(o,d,vec3f(-0.327,0,-0.167),vec3f(0.327,0.605,0.216));
    var depth=span.x;
    var last=7.0;
    for(var i=0;i<141 && depth<span.y;i++){
        let p=o+d*depth;
        let hit=shopSurface(p);
        if hit.x<0.00036 {
            last=depth;
            let e=vec2f(0.00055,-0.00055);
            let n=normalize(e.xyy*shopSurface(p+e.xyy).x+e.yyx*shopSurface(p+e.yyx).x+
                            e.yxy*shopSurface(p+e.yxy).x+e.xxx*shopSurface(p+e.xxx).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.67,0.78,0.48))));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let mat=i32(hit.y);
            col=fxBrass(n,d,gold)+gold*(0.14+0.23*light);
            if mat==1 {
                let grain=fbm3(vec3f(14,140,128)*p);
                col=oak*(0.49+0.43*light+0.36*grain);
                col+=gold*(fxGlow(p.y-0.231,0.002)+fxGlow(p.y-0.148,0.0017))*0.57;
            }
            if mat==3 {
                let k=round(p.x/0.065);
                let shade=select(silk,vec3f(1,0.86,0.61),abs(k)%2.0>0.5);
                col=shade*(0.72+0.36*light+0.086*noise3(p*197.0));
                if p.y<0.449 {
                    let u=p.x-0.065*k;
                    col+=gold*fxGlow(p.y-0.416-11.0*u*u,0.0017);
                }
            }
            if mat==4 {
                let q=wares(p);
                let k=round(p.x/0.092);
                let tint=0.52+0.48*cos(1.254*k+vec3f(0,2.094,4.189));
                col=fxBrass(n,d,tint)*0.73+tint*(0.19+0.34*openShop+0.36*rim);
                col+=gold*fxGlow(q.y-0.008,0.0013)*0.56;
            }
            if mat==5 {
                col=gold*(0.83+0.61*openShop+0.19*light);
                col*=1.0-0.47*fxGlow(abs(p.y-0.389)-0.029,0.0029);
            }
            break;
        }
        depth+=hit.x*0.84;
    }
    for(var i=0;i<2;i++){
        let side=f32(i)*2.0-1.0;
        let v=vec3f(side*0.266,0.389,-0.084)-o;
        if dot(v,d)<last+0.051 {col+=gold*fxStar(v,d,0.014)*openShop;}
    }
    for(var j=0;j<37;j++){
        let k=f32(j);
        let h=hash21(vec2f(k,5.37));
        let age=fract(time*0.46+h);
        let v=fxPolar(2.399*k+age*1.59);
        let delta=vec3f(v.x*0.361,0.086+0.489*age,v.y*0.219)-o;
        if dot(delta,d)<last {col+=gold*fxStar(delta,d,0.0023+0.0027*h)*openShop*sin(3.14159*age);}
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(shop(ro,normalize(rd+footprint),time) + shop(ro,normalize(rd-footprint),time));
}
