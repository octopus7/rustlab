// A rigid gauntlet cradles the melt. Each digit has three independently
// hinged shells, driven with a phase lag from the floating pool.
fn unite(best:vec2f,d:f32,mat:f32) -> vec2f {
    return select(best,vec2f(d,mat),d<best.x);
}

fn phalanx(p:vec3f,a:vec3f,b:vec3f,width:f32) -> vec2f {
    let axis=b-a;
    let u=dot(p-a,axis)/dot(axis,axis);
    let side=length(p-a-u*axis);
    let shell=max(side-width, (abs(u-0.5)-0.365)*length(axis))-0.002;
    let ring=abs(abs(u-0.5)-0.266)*length(axis);
    let collar=length(vec2f(side-width,ring))-0.004;
    let knuckle=length(p-a)-width*0.946;
    var obj=vec2f(shell,1);
    obj=unite(obj,knuckle,2);
    return unite(obj,collar,3);
}

fn palm(p:vec3f,time:f32) -> vec2f {
    let r=length(p.xz);
    let bracer=max(abs(p.y-0.088)-0.063,r-0.085+0.22*p.y)-0.008;
    let foot=max(abs(p.y-0.028)-0.016,r-0.111)-0.007;
    let trim=length(vec2f(r-0.081,abs(p.y-0.095)-0.046))-0.014;
    let q=p-vec3f(0,0.179,-0.008);
    let breadth=0.149-0.23*clamp(q.z,-0.12,0.13);
    let radial=length(vec2f(q.x/breadth,q.z/0.163));
    let shell=vec2f((radial-0.798)*0.111,abs(q.y-0.026*radial*radial)-0.019);
    let plate=length(max(shell,vec2f(0)))+min(max(shell.x,shell.y),0.0)-0.028;
    var hit=vec2f(min(bracer,plate),1);
    hit=unite(hit,min(foot,trim),3);
    let lip=length(vec2f((radial-0.963)*0.113,q.y-0.064))-0.008;
    let line=length(vec2f((radial-0.963)*0.113,q.y+0.011))-0.007;
    let rim=length(vec2f(length(vec2f(p.x,p.y-0.208))-0.036,p.z-0.163))-0.010;
    hit=unite(hit,min(min(lip,line),rim),3);
    let stone=length(vec2f(p.y-0.208,length(p.xz-vec2f(0,0.168))))-0.033;
    hit=unite(hit,stone,4);
    let flex=0.5+0.5*cos(time*2.49);
    for(var j=0;j<5;j++){
        let k=f32(j)-1.5;
        let grip=0.81*flex+0.19*(0.5+0.5*sin(time*4.1+k*0.8));
        let width=0.034-0.003*abs(k);
        var a=vec3f(k*0.078,0.208,-0.092);
        var b=vec3f(k*0.096,0.265,-0.183+0.018*k*k);
        var c=vec3f(k*(0.106+0.015*grip),0.369-0.017*k*k,
                     -0.217+0.016*k*k-0.017*grip);
        var tip=vec3f(k*(0.089+0.025*grip),0.451-0.018*k*k-0.014*grip,
                       -0.123+0.017*k*k-0.069*grip);
        if j==4 {
            a=vec3f(-0.113,0.195,0.062);
            b=vec3f(-0.205,0.246,0.126);
            c=vec3f(-0.234,0.338,0.108);
            tip=vec3f(-0.186-0.03*grip,0.399,0.058+0.035*grip);
        }
        let d1=phalanx(p,a,b,width*1.07);
        let d2=phalanx(p,b,c,width);
        let d3=phalanx(p,c,tip,width*0.88);
        hit=unite(hit,d1.x,d1.y);
        hit=unite(hit,d2.x,d2.y);
        hit=unite(hit,d3.x,d3.y);
        hit=unite(hit,length(p-tip)-width*0.74,4);
    }
    return hit;
}

fn poolShape(p:vec3f,time:f32) -> f32 {
    let q=fxRotate(0.61*time)*p.xz;
    let field=vec3f(q.x,p.y,q.y);
    let noise=fbm3(field*15.0+vec3f(0,-time,0));
    let h=length(field)-0.123-0.027*(noise-0.5);
    return h*0.63;
}

fn trace(ro:vec3f,rd:vec3f,time:f32) -> vec3f {
    let turn=fxRotate(-0.87+0.14*sin(time*0.91));
    let coord=turn*ro.xz;
    let v=turn*rd.xz;
    let o=fxCenter+0.943*(vec3f(coord.x,ro.y,coord.y)-fxCenter);
    let d=vec3f(v.x,rd.y,v.y);
    let center=vec3f(0.02*sin(time),0.446+0.057*cos(time*2.49),0.021);
    let amber=vec3f(1.0,0.36,0.021);
    let gold=vec3f(1.0,0.67,0.19);
    let cyan=vec3f(0.09,0.66,0.72);
    var col=fxFloor(ro,rd,vec3f(0.103,0.053,0.023),0.26);
    var depth=10.0;
    let zone=boxRange(o,d,vec3f(-0.29,0.0,-0.29),vec3f(0.26,0.48,0.23));
    var t=zone.x;
    for(var i=0;i<96 && t<zone.y;i++){
        let p=o+d*t;
        let obj=palm(p,time);
        if obj.x<0.00042 {
            let e=vec2f(0.00065,-0.00065);
            let n=normalize(e.xyy*palm(p+e.xyy,time).x+e.yyx*palm(p+e.yyx,time).x
                         +e.yxy*palm(p+e.yxy,time).x+e.xxx*palm(p+e.xxx,time).x);
            let tint=select(vec3f(0.54,0.29,0.093),vec3f(0.19,0.25,0.33),obj.y>1.5);
            let metal=select(tint,gold,obj.y>2.5);
            let grain=0.82+0.23*noise3(p*152.0);
            let glow=normalize(center-p);
            let heat=max(0.0,dot(n,glow))*exp(-length(center-p)*2.4);
            let spec=pow(max(0.0,dot(reflect(d,n),glow)),7.0);
            col=fxBrass(n,d,metal)*grain+amber*(heat+0.81*spec);
            if obj.y<1.5 && p.y>0.165 && p.y<0.239 && p.z>0.036 {
                let angle=atan2(p.x,p.z);
                let spiral=0.205+0.021*cos(angle*26.0);
                col+=cyan*fxGlow(p.y-spiral,0.0026)*smoothstep(0.037,0.066,p.z);
            }
            if obj.y>3.5 {
                col=fxBrass(n,d,cyan)*0.86+cyan*0.46;
            }
            depth=t;
            break;
        }
        t+=obj.x*0.83;
    }
    let reach=fxBall(o-center,d,0.145);
    t=reach.x;
    for(var i=0;i<56 && t<min(depth,reach.y);i++){
        let q=o+d*t-center;
        let delta=poolShape(q,time);
        if delta<0.00032 {
            depth=t;
            let e=vec2f(0.00086,-0.00086);
            let n=normalize(e.xyy*poolShape(q+e.xyy,time)+e.yyx*poolShape(q+e.yyx,time)
                         +e.yxy*poolShape(q+e.yxy,time)+e.xxx*poolShape(q+e.xxx,time));
            let tone=fxBrass(n,d,gold);
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),3.0);
            col=tone+amber*(0.21+0.86*rim);
            break;
        }
        t+=delta;
    }
    for(var k=0;k<42;k++){
        let f=f32(k);
        let seed=hash21(vec2f(f,19.41));
        let age=fract(time*(0.51+0.31*seed)+f*0.618);
        let pos=fxPolar(f*0.87+2.7*age)*(0.214-0.117*age);
        let q=mix(vec3f(pos.x,0.151,pos.y),center+vec3f(pos.x,0.039*sin(f),pos.y),age);
        let radius=(0.004+0.011*seed)*smoothstep(0.0,0.16,age);
        let ball=fxBall(o-q,d,radius);
        if ball.x<ball.y && ball.x<depth {
            let n=normalize(o+d*ball.x-q);
            col=fxBrass(n,d,gold)+amber*0.32;
            depth=ball.x;
        }
    }
    for(var k=0;k<17;k++){
        let f=f32(k);
        let a=fxPolar(f*1.829+time*1.47);
        let pos=center+vec3f(a.x*0.167,sin(2.4*time+f)*0.153,a.y*0.147);
        if dot(pos-o,d)<depth {
            col+=gold*fxStar(pos-o,d,0.0021+0.0018*hash21(vec2f(f,4.1)));
        }
    }
    let halo=fxRay(center-o,d);
    col+=amber*0.25*exp(-halo*halo*25.0);
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (trace(ro, normalize(rd + offset), time)
                + trace(ro, normalize(rd - offset), time));
}
