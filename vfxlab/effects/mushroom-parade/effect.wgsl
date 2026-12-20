fn oval(p: vec3f, r: vec3f) -> f32 {
    let q=p/r;
    let l=length(q);
    return l*(l-1.0)/max(0.00001,length(q/r));
}

fn nearer(hit: vec2f, d: f32, material: f32) -> vec2f {
    return select(hit,vec2f(d,material),d<hit.x);
}

fn shape(p:vec3f,t:f32)->vec2f {
    let stem=vec3f(p.x+0.018*sin(t)*p.y,p.y,p.z);
    var h=vec2f(oval(stem-vec3f(0,0.172,0),vec3f(0.098,0.142,0.083)),1);
    let q=vec3f(abs(p.x),p.yz);
    let cap=vec3f(p.x,fxRotate(0.129*sin(t))*vec2f(p.y-0.291,p.z));
    let ang=atan2(cap.z,cap.x);
    let r=0.181+0.004*cos(6.*ang+t);
    let top=oval(cap,vec3f(r,0.139,r));
    let inner=oval(cap,vec3f(r,0.036,r));
    h=nearer(h,max(top,-cap.y),2);
    h=nearer(h,inner-0.002,3);
    let eye=q-vec3f(0.039,0.186,0.077);
    h=nearer(h,oval(eye,vec3f(0.011,0.021,0.008)),4);
    let cheek=q-vec3f(0.063,0.152,0.061);
    h=nearer(h,oval(cheek,vec3f(0.016,0.008,0.009)),5);
    let side=select(-1.,1.,p.x>0.);
    let phase=t*0.5+1.57*side;
    let shoe=vec3f(0.057,0.027+0.026*cos(phase),0.012+0.043*sin(phase));
    h=nearer(h,fxRod(q,vec3f(0.041,0.092,0),shoe)-0.017,1);
    h=nearer(h,oval(q-shoe,vec3f(0.036,0.028,0.048)),6);
    let arm=fxRod(q,vec3f(0.079,0.151,0),vec3f(0.141,0.174+0.048*cos(phase*2.+side),0.032));
    h=nearer(h,arm-0.018,1);
    return h;
}
fn surfaceNormal(p: vec3f, t: f32) -> vec3f {
    let e=vec2f(0.00047,-0.00047);
    return normalize(e.xyy*shape(p+e.xyy,t).x+e.yyx*shape(p+e.yyx,t).x+
        e.yxy*shape(p+e.yxy,t).x+e.xxx*shape(p+e.xxx,t).x);
}

fn sprite(o:vec3f,d:vec3f,t:f32,size:f32,prev:vec4f,hue:vec3f)->vec4f {
    let orig=o/size;
    let span=boxRange(orig,d,vec3f(-0.196,-0.036,-0.196),vec3f(0.196,0.451,0.196));
    var z=span.x;
    for(var i=0;i<96 && z<min(span.y,prev.w/size);i++){
        let p=orig+d*z;
        let h=shape(p,t);
        if h.x<0.00051 {
            let n=surfaceNormal(p,t);
            let rim=pow(1.0-clamp(-dot(n,d),0,1),2.);
            let lamp=normalize(vec3f(-0.56,0.81,0.61));
            let light=0.78+0.32*dot(n,lamp);
            let ivory=vec3f(1.09,0.891,0.621);
            var c=ivory*light;
            if h.y==1 {
                c*=1.-0.31*smoothstep(0.183,0.286,p.y);
                let smile=abs(p.y-0.133-16.0*p.x*p.x);
                if p.z>0.071 && abs(p.x)<0.023 && smile<0.0038 {c=vec3f(0.24,0.061,0.052);}
            }
            if h.y==2 {
                let q=vec3f(p.x,fxRotate(0.129*sin(t))*vec2f(p.y-0.291,p.z));
                let ring1=length(fxFold(q.xz,9.).xy-vec2f(0.152,0));
                let ring2=length(fxFold(fxRotate(0.248)*q.xz,6.).xy-vec2f(0.093,0));
                let dots=1.-smoothstep(0.016,0.02,min(min(ring1,ring2),length(q.xz)));
                c=mix(hue,ivory,dots)*light+hue*0.19*rim;
                c+=vec3f(0.34*pow(max(0.,dot(reflect(d,n),lamp)),23));
            }
            if h.y==3 {
                let gill=sin(47.0*atan2(p.x,p.z));
                c=mix(ivory,hue,0.27)*(0.89+0.16*gill);
            }
            if h.y==4 {c=fxBrass(n,d,vec3f(0.096,0.042,0.064));}
            if h.y==5 {c=vec3f(1.01,0.25,0.37)*light;}
            if h.y==6 {c=hue*light;}
            return vec4f(c+ivory*rim*0.19,z*size);
        }
        z+=h.x*0.74;
    }
    return prev;
}

fn scene(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let beat=time*6.31;
    let pos=array<vec2f,5>(vec2f(0,-0.131),vec2f(-0.289,-0.018),vec2f(0.296,-0.022),vec2f(-0.109,0.179),vec2f(0.119,0.192));
    let sizes=array<f32,5>(1.13,0.682,0.681,0.491,0.46);
    let caps=array<vec3f,5>(vec3f(0.98,0.142,0.12),vec3f(0.089,0.39,1.01),vec3f(0.097,0.713,0.341),vec3f(0.931,0.49,0.069),vec3f(0.763,0.152,0.81));
    var h=vec4f(fxFloor(ro,rd,vec3f(0.151,0.178,0.09),0.394),10);
    let gold=vec3f(1.09,0.729,0.185);
    for(var i=0;i<5;i++){
        let t=beat+f32(i)*2.133;
        let y=0.029+0.102*pow(0.5+0.5*sin(t),2.);
        let base=vec3f(pos[i].x,y,pos[i].y);
        let rot=fxRotate(0.31*sin(t*0.5)-0.67*pos[i].x);
        let a=rot*(ro-base).xz;
        let d=rot*rd.xz;
        h=sprite(vec3f(a.x,ro.y-y,a.y),vec3f(d.x,rd.y,d.y),t,sizes[i],h,caps[i]);
    }
    var col=h.rgb;
    let soil=fxPlane(ro,rd,vec3f(0,1,0),0.008);
    if soil>0 && soil<h.w {
        let ground=ro.xz+rd.xz*soil;
        let r=length(ground);
        for(var j=0;j<5;j++){
            let t=beat+f32(j)*2.133;
            let distanceToFoot=length(ground-pos[j]);
            let age=fract(t/fxTau+0.25);
            let width=0.131*sizes[j];
            col*=1.0-0.51*exp(-distanceToFoot*distanceToFoot/(width*width));
            col+=caps[j]*fxGlow(distanceToFoot-(0.063+0.21*age)*sizes[j],0.0027)*(1.-age)*(1.-age)*0.78;
        }
        let gem=length(fxFold(fxRotate(time*0.41)*ground,29.).xy-vec2f(0.391,0));
        col+=vec3f(0.69,1.04,0.26)*(fxGlow(gem,0.0063)+0.26*fxGlow(r-0.368,0.0032));
    }
    for(var i=0;i<11;i++){
        let f=f32(i);
        let age=fract(time*0.38+0.618*f);
        let xz=fxPolar(f*1.31+time*0.52)*(0.314+0.05*cos(f*8.41));
        let c=vec3f(xz.x,0.202+age*0.437,xz.y);
        let arm=vec3f(0.008+0.013*sin(beat+f),0.057,0.009);
        let tail=vec3f(0.029,-0.013,0.008);
        let stem=fxTrail(ro,rd,c,c+arm);
        let flag=fxTrail(ro,rd,c+arm,c+arm+tail);
        if stem.z<h.w {
            let ink=fxGlow(fxRay(c-ro,rd),0.011)+fxGlow(min(stem.x,flag.x),0.0033);
            col+=gold*ink*sin(3.14159*age);
        }
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
