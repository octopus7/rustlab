fn oval(p: vec3f, r: vec3f) -> f32 {
    let q=p/r;
    let l=length(q);
    return l*(l-1.0)/max(0.00001,length(q/r));
}

fn nearer(hit: vec2f, d: f32, material: f32) -> vec2f {
    return select(hit,vec2f(d,material),d<hit.x);
}

fn bay(t:f32)->f32 {
    return smoothstep(0.06,0.94,0.5+0.5*sin(t*2.16-2.74));
}

fn head(p:vec3f,t:f32)->vec3f {
    return vec3f(abs(p.x),fxRotate(0.29+0.56*bay(t))*(p.yz-vec2f(0.058,0.013)));
}

fn taper(p:vec3f,a:vec3f,b:vec3f,r:f32,s:f32)->f32 {
    let h=clamp(dot(p-a,b-a)/dot(b-a,b-a),0.,1.);
    return length(p-mix(a,b,h))-mix(r,s,h);
}

fn shape(p:vec3f,t:f32)->vec2f {
    let q=head(p,t);
    let local=vec3f(abs(p.x),p.yz);
    let fur=oval(local-vec3f(0,-0.074,-0.067),vec3f(0.171,0.182,0.171));
    var h=vec2f(fur,1.);
    h=nearer(h,oval(q,vec3f(0.157,0.147,0.172)),1);
    let bridge=taper(q,vec3f(0,-0.002,0.074),vec3f(0,0.013,0.263),0.099,0.049);
    h=nearer(h,bridge,2);
    h=nearer(h,oval(q-vec3f(0,0.031,0.293),vec3f(0.052,0.041,0.039)),3);
    let jaw=vec3f(q.x,fxRotate(-0.039-0.47*bay(t))*(q.yz-vec2f(-0.069,0.046)));
    h=nearer(h,taper(jaw,vec3f(0),vec3f(0,0.003,0.21),0.066,0.029),2);
    h=nearer(h,taper(jaw,vec3f(0.022,0.019,0.181),vec3f(0.024,0.059,0.182),0.009,0.001),4);
    let fang=taper(q,vec3f(0.031,-0.031,0.226),vec3f(0.036,-0.082,0.221),0.013,0.001);
    h=nearer(h,fang,4);
    h=nearer(h,taper(q,vec3f(0.041,-0.051,0.179),vec3f(0.044,-0.082,0.175),0.009,0.001),4);
    let eye=vec3f(fxRotate(-0.36)*(q.xy-vec2f(0.084,0.039)),q.z-0.132);
    h=nearer(h,oval(eye,vec3f(0.034,0.016,0.022)),5);
    let brow=taper(q,vec3f(0.055,0.062,0.146),vec3f(0.119,0.092,0.061),0.021,0.014);
    h=nearer(h,brow,2);
    let ear=vec3f(local.x,local.y,local.z*1.43);
    h=nearer(h,taper(ear,vec3f(0.097,0.127,-0.071),vec3f(0.175,0.321,-0.156),0.069,0.002),1);
    h=nearer(h,taper(ear,vec3f(0.11,0.151,-0.039),vec3f(0.171,0.297,-0.143),0.036,0.001),5);
    for(var i=0;i<5;i++){
        let f=f32(i);
        let root=vec3f(0.11,0.071-f*0.048,-0.044);
        let tuft=root+vec3f(0.082+0.037*cos(f*0.78),0.054-f*0.047,-0.195+0.033*f);
        h=nearer(h,taper(local,root,tuft,0.066,0.001),1);
    }
    let ice=taper(local,vec3f(0.083,-0.131,0.021),vec3f(0.107,-0.244,0.025),0.053,0.002);
    h=nearer(h,ice,2);
    return h;
}
fn surfaceNormal(p: vec3f, t: f32) -> vec3f {
    let e=vec2f(0.00047,-0.00047);
    return normalize(e.xyy*shape(p+e.xyy,t).x+e.yyx*shape(p+e.yyx,t).x+
        e.yxy*shape(p+e.yxy,t).x+e.xxx*shape(p+e.xxx,t).x);
}

fn scene(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let rot=fxRotate(0.931+0.194*sin(1.6*time));
    let a=rot*ro.xz;
    let b=rot*rd.xz;
    let o=vec3f(a.x,ro.y-0.314,a.y+0.017);
    let d=vec3f(b.x,rd.y,b.y);
    let blue=vec3f(0.126,0.637,1.13);
    let frost=vec3f(0.63,1.09,1.19);
    let purple=vec3f(0.36,0.138,0.73);
    var col=fxFloor(ro,rd,vec3f(0.028,0.097,0.219),0.404);
    let range=boxRange(o,d,vec3f(-0.273,-0.311,-0.304),vec3f(0.273,0.374,0.369));
    var depth=range.x;
    var dep=10.;
    for(var i=0;i<126 && depth<range.y;i++){
        let p=o+d*depth;
        let h=shape(p,time);
        if h.x<0.00047 {
            let n=surfaceNormal(p,time);
            let rim=pow(1.-clamp(-dot(n,d),0.,1.),2.);
            let light=0.71+0.33*dot(n,normalize(vec3f(-0.38,0.73,0.76)));
            let clouds=fbm3(31.0*p-vec3f(0,2.4*time,-time));
            let fibers=noise3(p*vec3f(163,54,161)+vec3f(0,-4.1*time,0));
            col=mix(vec3f(0.044,0.058,0.229),vec3f(0.119,0.46,0.713),smoothstep(0.24,0.79,clouds))*light;
            col+=blue*(0.16*fibers+0.74*rim);
            if h.y==2 {col=mix(col,frost*light,0.56);}
            if h.y==3 {col=fxBrass(n,d,vec3f(0.038,0.046,0.108));}
            if h.y==4 {col=frost*light;}
            if h.y==5 {
                col=frost*(0.91+0.27*bay(time));
                let q=head(p,time);
                if q.z>0.081 && abs(q.x-0.079)<0.0045 {col=vec3f(0.038,0.25,0.49);}
            }
            col*=0.42+0.58*smoothstep(-0.27,-0.07,p.y);
            dep=depth;
            break;
        }
        depth+=h.x*0.681;
    }
    let lift=0.29+0.56*bay(time);
    let axis=vec3f(0,fxRotate(-lift)*vec2f(-0.32,0.947));
    let mouth=vec3f(0,0.058,0.013)+vec3f(0,fxRotate(-lift)*vec2f(-0.083,0.247));
    for(var i=0;i<4;i++){
        let u=fract(time*0.93+f32(i)*0.25);
        let origin=mouth+axis*0.173*u;
        let z=fxPlane(o-origin,d,axis,0);
        if z>0 && z<dep {
            let r=length(o+d*z-origin);
            let pulse=fxGlow(r-0.023-u*0.129,0.004);
            col+=blue*bay(time)*pulse*(1.-u);
        }
    }
    if dot(mouth-o,d)<dep {col+=frost*bay(time)*fxStar(mouth-o,d,0.017);}
    for(var j=0;j<4;j++){
        let phase=f32(j)*1.570796+time*1.93;
        let footprint=fxPolar(phase)*0.106;
        var start=vec3f(footprint.x,-0.307,footprint.y-0.057);
        var stream=vec3f(0);
        for(var k=1;k<=42;k++){
            let u=f32(k)/42.;
            let xz=fxPolar(phase+7.69*u)*(0.106+0.151*sqrt(u));
            let end=vec3f(xz.x,-0.307+0.34*u*u,xz.y-0.057);
            let tr=fxTrail(o,d,start,end);
            if tr.z<dep {
                let color=mix(blue,purple,u);
                stream=max(stream,color*(0.16*fxGlow(tr.x,0.027)+0.9*fxGlow(tr.x,0.0037))*(1.-u*u));
            }
            start=end;
        }
        col+=stream;
    }
    for(var j=0;j<92;j++){
        let f=f32(j);
        let age=fract(time*0.56+0.618*f);
        let radius=0.119+0.201*age;
        let v=fxPolar(f*7.15+age*5.17)*radius;
        let c=vec3f(v.x,-0.282+age*age*0.516,v.y-0.055);
        let end=c+vec3f(-v.y*0.229,age*0.061,v.x*0.229);
        let tr=fxTrail(o,d,c,end);
        if tr.z<dep {
            let hue=mix(blue,purple,fract(f*0.76));
            let w=0.0019+0.003*fract(f*0.399);
            col+=hue*fxGlow(tr.x,w)*(1.-tr.y)*sin(3.14159*age);
        }
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
