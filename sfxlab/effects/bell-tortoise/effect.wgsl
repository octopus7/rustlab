fn oval(p: vec3f, r: vec3f) -> f32 {
    let q=p/r;
    let l=length(q);
    return l*(l-1.0)/max(0.00001,length(q/r));
}

fn nearer(hit: vec2f, d: f32, material: f32) -> vec2f {
    return select(hit,vec2f(d,material),d<hit.x);
}

fn shape(p:vec3f,t:f32)->vec2f {
    let q=vec3f(abs(p.x),p.yz);
    let r=length(p.xz);
    let y=clamp(p.y,0.,0.177);
    let skirt=0.161+0.069*exp(-22.0*y);
    let bell=max(r-skirt,abs(p.y-0.088)-0.089);
    let dome=length(p-vec3f(0,0.154,0))-0.161;
    var h=vec2f(min(bell*0.68,dome),1.);
    let lip=length(vec2f(r-0.228,p.y))-0.016;
    h=nearer(h,lip,2);
    h=nearer(h,length(vec2f(r-0.165,p.y-0.122))-0.008,2);
    h=nearer(h,length(vec2f(r-0.152,p.y-0.197))-0.01,2);
    let eyelet=length(vec2f(length(p.xy-vec2f(0,0.333))-0.042,p.z))-0.011;
    h=nearer(h,eyelet,1);
    let pendant=vec3f(0.212,-0.091+0.011*cos(t*3.61),0.042*sin(t*3.61));
    h=nearer(h,fxRod(q,vec3f(0.223,0,0),pendant)-0.005,2);
    h=nearer(h,length(q-pendant)-0.026,6);
    h=nearer(h,oval(p-vec3f(0,-0.037,0),vec3f(0.209,0.083,0.204)),3);
    let neck=vec3f(0,-0.009+0.037*sin(t*3.6),0.261);
    h=nearer(h,fxRod(p,vec3f(0,-0.053,0.123),neck)-0.059,3);
    h=nearer(h,oval(p-neck,vec3f(0.099,0.088,0.093)),3);
    let eye=neck+vec3f(0.068,0.022,0.049);
    h=nearer(h,oval(q-eye,vec3f(0.029,0.035,0.033)),5);
    h=nearer(h,oval(q-eye-vec3f(0.008,0.005,0.021),vec3f(0.017,0.024,0.014)),4);
    h=nearer(h,fxRod(p,vec3f(0,-0.046,-0.155),vec3f(0,-0.079,-0.269))-0.023,3);
    for(var j=-1.;j<=1.;j+=2.){
        let phase=3.61*t+j*0.91;
        let root=vec3f(0.133,-0.051,j*0.123);
        let fin=fxRotate(0.31+0.39*cos(phase))*(q.xy-root.xy);
        let offset=fxRotate(-0.21*j+0.17*sin(phase))*vec2f(fin.x,q.z-root.z);
        h=nearer(h,oval(vec3f(offset.x-0.103,fin.y,offset.y),vec3f(0.154,0.026,0.071)),3);
    }
    return h;
}
fn surfaceNormal(p: vec3f, t: f32) -> vec3f {
    let e=vec2f(0.00047,-0.00047);
    return normalize(e.xyy*shape(p+e.xyy,t).x+e.yyx*shape(p+e.yyx,t).x+
        e.yxy*shape(p+e.yxy,t).x+e.xxx*shape(p+e.xxx,t).x);
}

fn scene(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let yaw=fxRotate(-0.389+0.167*sin(1.56*time));
    let a=yaw*ro.xz;
    let b=yaw*rd.xz;
    let y=0.267+0.028*cos(time*3.6);
    let o=vec3f(a.x,ro.y-y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let span=boxRange(o,d,vec3f(-0.432,-0.263,-0.312),vec3f(0.432,0.395,0.377));
    var z=span.x;
    var dep=10.;
    let gold=vec3f(1.14,0.688,0.16);
    let jade=vec3f(0.139,0.971,0.701);
    let bronze=vec3f(0.68,0.339,0.082);
    var col=fxFloor(ro,rd,vec3f(0.169,0.144,0.048),0.383);
    for(var i=0;i<99 && z<span.y;i++){
        let p=o+d*z;
        let h=shape(p,time);
        if h.x<0.00047 {
            let n=surfaceNormal(p,time);
            let light=normalize(vec3f(-0.53,0.79,0.73));
            let shade=0.69+0.37*dot(n,light);
            let rim=pow(1.-clamp(-dot(n,d),0,1),2.);
            let gloss=pow(max(0.,dot(reflect(d,n),light)),23.);
            col=fxBrass(n,d,bronze)+bronze*0.121;
            if h.y==1 {
                let tile=fxFold(p.xz,12.);
                let badge=abs(tile.y)*0.813+abs(p.y-0.071)-0.027;
                let contour=fxGlow(badge,0.0026);
                let arch=fxGlow(p.y-0.218-0.042*pow(abs(tile.y)*29.0,2.),0.003);
                let pulse=0.73+0.29*cos(3.6*time+tile.z*1.57);
                col+=jade*pulse*(contour+arch);
                col+=gold*fxGlow(abs(p.y-0.068)-0.041,0.0026);
            }
            if h.y==2 {col=fxBrass(n,d,gold)+gold*0.24;}
            if h.y==3 {
                let spots=smoothstep(0.693,0.77,noise3(p*46.));
                col=mix(vec3f(0.039,0.422,0.294),vec3f(0.36,0.81,0.37),spots)*shade+jade*rim*0.48;
                let mouth=abs(p.y+0.037-0.037*sin(time*3.6)-5.1*p.x*p.x);
                if p.z>0.323 && abs(p.x)<0.042 && mouth<0.0037 {col=vec3f(0.031,0.118,0.081);}
            }
            if h.y==4 {col=vec3f(0.048,0.031,0.062)+vec3f(1.4*gloss);}
            if h.y==5 {col=gold*shade;}
            if h.y==6 {col=fxBrass(n,d,jade)+jade*0.38;}
            dep=z;
            break;
        }
        z+=h.x*0.72;
    }
    for(var j=0;j<4;j++){
        let age=fract(time*0.573+0.25*f32(j));
        let plane=fxPlane(ro,rd,vec3f(0,1,0),0.021+(1.0-age)*0.069);
        if plane>0 && plane<dep {
            let q=ro.xz+rd.xz*plane;
            let ray=length(q)-0.087-0.32*age;
            let hue=mix(jade,gold,age);
            col+=hue*fxGlow(ray,0.0031)*(1.-age);
        }
    }
    for(var j=0;j<39;j++){
        let f=f32(j);
        let path=fract(f*0.68192+0.34*time);
        let q=fxPolar(f*1.67+0.97*time)*(0.207+0.183*path);
        let delta=vec3f(q.x,0.003+0.31*path,q.y)-o;
        if dot(delta,d)<dep {col+=gold*fxStar(delta,d,0.0038)*sin(3.14*path);}
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
