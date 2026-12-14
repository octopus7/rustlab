fn ell(p:vec3f,r:vec3f)->f32 {
    return (length(p/r)-1.0)*min(r.x,min(r.y,r.z));
}
fn dolphin(p:vec3f,t:f32)->vec2f {
    let x=p.x;
    let bend=0.169*x*x+0.343*sin(2.84*t+x*0.913)*max(0.0,-x);
    let v=vec3f(x,p.y+bend,p.z);
    let q=vec3f(v.xy,abs(v.z));
    let r=clamp(0.914+0.297*x,0.314,1.171);
    let body=ell(v,vec3f(2.236,0.723*r,0.617*r));
    let nose=ell(p-vec3f(2.123,-0.817,0),vec3f(0.761,0.214,0.249));
    let eye=length(q-vec3f(1.379,0.073,0.519))-0.093;
    let fin=ell(vec3f(fxRotate(-0.573)*(p.xy-vec2f(-0.416,0.787)),p.z),vec3f(0.249,0.593,0.084));
    let wing=ell(vec3f(fxRotate(-0.716)*(q.xz-vec2f(0.134,0.917)),v.y+0.196+0.17*q.z),vec3f(0.326,1.049,0.123));
    let fluke=ell(vec3f(fxRotate(-0.617)*(q.xz-vec2f(-2.131,0.561)),q.y),vec3f(0.37,0.941,0.155));
    var m=vec2f(min(min(body,nose),min(fin,min(wing,fluke))),select(1.0,2.0,v.y< -0.311));
    if(eye<m.x){m=vec2f(eye,3.0);}
    return vec2f(m.x*0.57,m.y);
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let yaw=-0.584+0.211*sin(1.381*time);
    let xz=fxRotate(yaw)*ro.xz;
    let ray=fxRotate(yaw)*rd.xz;
    let o=vec3f(xz.x,ro.y,xz.y)*10.48;
    let d=vec3f(ray.x,rd.y,ray.y);
    let arc=0.317*sin(2.141*time);
    let h=4.437+0.417*cos(2.141*time);
    let org=vec3f(fxRotate(arc)*(o.xy-vec2f(0,h)),o.z);
    let dir=vec3f(fxRotate(arc)*d.xy,d.z);
    var col=fxFloor(o,d,vec3f(0.013,0.197,0.393),3.117);
    if(d.y< -0.0001){
        let q=o.xz-d.xz*o.y/d.y;
        let n=fbm(q*3.37+0.391*time);
        let r=length(q*vec2f(0.777,1.374));
        let ring=pow(0.5+0.5*cos(12.738*r+4.317*n-6.17*time),5.0);
        col+=vec3f(0.073,0.694,0.847)*(0.371*n+ring*n)*(1.0-smoothstep(2.591,3.713,r));
    }
    let b=boxRange(org,dir,vec3f(-3.181,-3.317,-1.963),vec3f(3.081,1.647,1.963));
    var s=b.x;
    var end=100.0;
    for(var i=0;i<144 && s<b.y;i++){
        let p=org+dir*s;
        let m=dolphin(p,time);
        if(m.x<0.0024){
            end=s;
            let e=vec2f(0.004,-0.004);
            let n=normalize(e.xyy*dolphin(p+e.xyy,time).x+e.yxy*dolphin(p+e.yxy,time).x+
                e.yyx*dolphin(p+e.yyx,time).x+e.xxx*dolphin(p+e.xxx,time).x);
            let r=reflect(dir,n);
            let spec=pow(max(0.0,dot(r,normalize(vec3f(-0.319,0.623,0.719)))),21.0);
            let rim=pow(clamp(1.0+dot(n,dir),0.0,1.0),2.071);
            let light=0.637+0.364*n.y;
            let lace=exp(-41.0*abs(fbm3(p*3.147+time*0.741)-0.571));
            let tint=select(vec3f(0.019,0.433,0.779),vec3f(0.417,0.869,0.891),m.y>1.5);
            col=tint*light+vec3f(0.537,0.873,1.0)*(rim+spec+0.431*lace+0.361*exp(-17.0*abs(r.y-0.371)));
            if(m.y==3.0){col=vec3f(0.019,0.014,0.051)+spec;}
            break;
        }
        s+=m.x;
    }
    for(var i=0;i<214;i++){
        let k=f32(i);
        let u=fract(time*0.533+0.618034*k);
        let side=select(-1.0,1.0,i%2==0);
        let x=side*(2.817-1.291*u+0.371*sin(k*13.17));
        let y=u*(1.0-u)*(3.271+8.317*hash21(vec2f(k,13.671)));
        let p=vec3f(x,y,0.813*sin(6.147*k));
        let m=fxTrail(o,d,p,p+vec3f(-0.043*side,0.197-0.394*u,0));
        if(m.x<0.537 && m.z<end){
            col+=vec3f(0.193,0.771,1.0)*fxGlow(m.x,0.031)*sin(u*3.14159);
        }
    }
    for(var j=0;j<32;j++){
        let k=f32(j);
        let u=fract(k*0.347+time*0.317);
        let a=k*2.817+u;
        let r=2.737+0.677*sin(7.17*k);
        let p=vec3f(r*cos(a),u*(3.647+2.517*hash21(vec2f(37,k))),0.69*r*sin(a));
        let v=p-o;
        let dist=length(v-d*dot(v,d));
        let rad=(0.047+0.037*cos(k*7.1))*sin(3.14159*u);
        if(dot(v,d)<end && dist<0.351){
            col+=vec3f(0.211,0.899,1.0)*fxGlow(abs(dist-rad),0.011)*sin(3.14159*u);
        }
    }
    return col;
}
