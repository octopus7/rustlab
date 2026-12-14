const plum=vec3f(0.37,0.084,0.99);
const pink=vec3f(1.0,0.151,0.53);
const pearl=vec3f(0.92,0.88,1);

fn net(a:f32,h:f32,t:f32)->vec3f {
    let pulse=0.5+0.5*cos(t*3.27);
    let radial=0.144+0.063*pulse+0.096*pow(abs(2.0*h-1.0),1.65);
    let r=radial*(1.0+0.075*cos(6.0*a+t*2.15));
    let q=fxPolar(a+t*0.73)*r;
    return vec3f(q.x,0.448*(h-0.5)+0.036*sin(a*3.0-t*2.73)*(h-0.5),q.y);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let tilt=fxRotate(0.347+0.319*sin(time*1.52));
    let o=vec3f(tilt*(ro-fxCenter).xy,ro.z);
    let d=vec3f(tilt*rd.xy,rd.z);
    let pulse=0.5+0.5*cos(time*3.27);
    var col=fxFloor(ro,rd,vec3f(0.112,0.048,0.175),0.35);
    let c=vec3f(0.036*sin(4.1*time),0.056*cos(3.47*time),0.034*sin(2.71*time));
    let radius=0.051+0.016*pulse;
    let hit=fxBall(o-c,d,radius);
    var depth=10.0;
    if hit.x<hit.y {
        let n=normalize(o+d*hit.x-c);
        let spin=fxRotate(time*2.33)*n.xz;
        let cloud=fbm3(vec3f(spin*2.91,n.y*2.91+time*1.38));
        let arc=fxGlow(cloud-0.49,0.047);
        col=fxBrass(n,d,plum)+pink*(0.19+0.51*cloud)+pearl*arc*0.76;
        depth=hit.x;
    }
    var light=vec3f(0);
    for(var j=0;j<12;j++) {
        let k=f32(j);
        let a=fxTau*k/12.0;
        for(var i=0;i<2;i++) {
            let signum=2.0*f32(i)-1.0;
            let dye=select(plum,pink,i==1);
            var last=net(a,0.0,time);
            var energy=0.0;
            for(var m=1;m<=27;m++) {
                let h=f32(m)/27.0;
                let p=net(a+signum*h*1.571,h,time);
                let s=fxTrail(o,d,last,p);
                if s.z<depth {
                    let u=h+(s.y-1.0)/27.0;
                    let bright=0.26+0.51*pow(0.5+0.5*cos(12.57*u+signum*time*5.33),2.0);
                    energy=max(energy,bright*fxGlow(s.x,0.00194));
                }
                last=p;
            }
            light+=dye*energy;
            let node=net(a,f32(i),time);
            light+=dye*fxStar(node-o,d,0.0055);
            let next=net(a+fxTau/12.0,f32(i),time);
            let line=fxTrail(o,d,node,next);
            light+=dye*fxGlow(line.x,0.0023)*0.78;
        }
        if j%2==0 {
            var last=c;
            let h=0.5+0.36*cos(time*2.91+k);
            let end=net(a+1.571*h,h,time);
            var dist=1.0;
            for(var m=1;m<=21;m++){
                let f=f32(m)/21.0;
                let q=vec3f(k,time*7.1,f32(m));
                let noise=vec3f(noise3(q),noise3(q.zxy),noise3(q.yzx))-0.5;
                let p=mix(c,end,f)+0.072*noise*sin(f*3.14159);
                let s=fxTrail(o,d,last,p);
                if s.z<depth {dist=min(dist,s.x);}
                last=p;
            }
            light+=pearl*fxGlow(dist,0.0019)+plum*fxGlow(dist,0.0071);
            light+=pearl*fxStar(end-o,d,0.0058);
        }
    }
    for(var j=0;j<43;j++){
        let k=f32(j);
        let h=fract(time*1.19+hash21(vec2f(k,2.17)));
        let q=net(k*2.41+h,0.5+0.42*sin(k),time);
        let p=mix(c,q,h);
        if dot(p-o,d)<depth {
            light+=mix(pink,pearl,h)*fxStar(p-o,d,0.00193)*sin(h*3.14159);
        }
    }
    return col+light;
}
