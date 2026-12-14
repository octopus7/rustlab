fn oval(p: vec3f, r: vec3f) -> f32 {
    let q=p/r;
    let l=length(q);
    return l*(l-1.0)/max(0.00001,length(q/r));
}

fn nearer(hit: vec2f, d: f32, material: f32) -> vec2f {
    return select(hit,vec2f(d,material),d<hit.x);
}

fn paw(t:f32,s:f32)->vec3f {
    let lift=0.061*sin(3.61*t+1.4*s);
    return vec3f(0.215*s,0.016+lift+0.068*s,0.116);
}

fn wand(t:f32)->vec3f {
    return paw(t,1)+vec3f(0.079+0.025*sin(t*3.1),0.171,0.043);
}

fn shape(p:vec3f,t:f32)->vec2f {
    let q=vec3f(abs(p.x),p.yz);
    let head=q-vec3f(0,0.107,0.016);
    var h=vec2f(oval(p-vec3f(0,-0.071,0),vec3f(0.158,0.169,0.129)),1);
    h=nearer(h,oval(p-vec3f(0,-0.083,0.073),vec3f(0.112,0.136,0.074)),2);
    h=nearer(h,oval(head,vec3f(0.176,0.149,0.152)),1);
    let ear=head-vec3f(0.123,0.102,-0.022);
    h=nearer(h,oval(ear,vec3f(0.069,0.071,0.049)),1);
    h=nearer(h,oval(ear-vec3f(0,0,0.026),vec3f(0.044,0.043,0.029)),2);
    h=nearer(h,oval(head-vec3f(0, -0.031,0.146),vec3f(0.083,0.067,0.044)),2);
    h=nearer(h,oval(head-vec3f(0,0.0,0.185),vec3f(0.032,0.022,0.014)),3);
    h=nearer(h,oval(head-vec3f(0.083,0.028,0.127),vec3f(0.018,0.023,0.018)),3);
    let s=select(-1.,1.,p.x>0);
    let hand=paw(t,s);
    h=nearer(h,fxRod(p,vec3f(s*0.109,-0.011,0),hand)-0.049,1);
    h=nearer(h,length(p-hand)-0.061,1);
    h=nearer(h,oval(p-hand-vec3f(0,0,0.051),vec3f(0.041,0.037,0.014)),2);
    let foot=q-vec3f(0.099,-0.193,0.062+0.026*sin(t*3.61+s));
    h=nearer(h,oval(foot,vec3f(0.078,0.079,0.101)),1);
    h=nearer(h,oval(foot-vec3f(0,-0.014,0.084),vec3f(0.049,0.041,0.022)),2);
    let spoon=wand(t);
    let stick=paw(t,1);
    h=nearer(h,fxRod(p,stick-vec3f(0.012,0.061,0),spoon)-0.012,4);
    let honey=vec3f(fxRotate(0.43)*(p.xy-spoon.xy),p.z-spoon.z);
    let flute=0.005*cos(honey.y*281.);
    h=nearer(h,oval(honey,vec3f(0.048,0.063,0.048))+flute,5);
    h=nearer(h,length(p-vec3f(0,-0.122,-0.134))-0.047,1);
    let bow=vec3f(0.09,0.014,0.109);
    h=nearer(h,length(p-bow)-0.031,6);
    h=nearer(h,fxRod(p,bow,bow+vec3f(0.027,-0.112,0.027))-0.018,6);
    h=nearer(h,fxRod(p,bow,bow+vec3f(0.053,-0.077,0.016))-0.014,6);
    let collar=vec3f(p.x,p.y-0.013,p.z*1.09);
    h=nearer(h,length(vec2f(length(collar.xz)-0.143,collar.y))-0.019,6);
    return h;
}
fn surfaceNormal(p: vec3f, t: f32) -> vec3f {
    let e=vec2f(0.00047,-0.00047);
    return normalize(e.xyy*shape(p+e.xyy,t).x+e.yyx*shape(p+e.yyx,t).x+
        e.yxy*shape(p+e.yxy,t).x+e.xxx*shape(p+e.xxx,t).x);
}

fn scene(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let angle=fxRotate(0.11+0.17*cos(time*1.67));
    let a=angle*ro.xz;
    let b=angle*rd.xz;
    let o=vec3f(a.x+0.023,ro.y-0.318-0.021*sin(time*3.61),a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let h=boxRange(o,d,vec3f(-0.31,-0.286,-0.193),vec3f(0.394,0.39,0.244));
    let honey=vec3f(1.18,0.672,0.079);
    let ivory=vec3f(1.0,0.864,0.623);
    let blue=vec3f(0.112,0.72,0.88);
    var col=fxFloor(ro,rd,vec3f(0.182,0.084,0.036),0.346);
    var dep=10.;
    var z=h.x;
    for(var i=0;i<116 && z<h.y;i++){
        let p=o+d*z;
        let m=shape(p,time);
        if m.x<0.00045 {
            let n=surfaceNormal(p,time);
            let key=normalize(vec3f(-0.47,0.76,0.61));
            let light=0.69+0.35*dot(n,key);
            let rim=pow(1.-clamp(-dot(n,d),0.,1.),2.);
            let fur=0.76+0.42*noise3(p*284.0);
            col=vec3f(0.63,0.291,0.092)*light*fur+honey*rim*0.21;
            if m.y==2 {
                col=ivory*light*fur;
                let smile=abs(p.y-0.061-8.8*p.x*p.x);
                if p.z>0.183 && abs(p.x)<0.036 && (smile<0.0031 || (abs(p.x)<0.003 && p.y>0.061)) {
                    col=vec3f(0.21,0.093,0.053);
                }
            }
            if m.y==3 {
                col=vec3f(0.098,0.039,0.028)*light+vec3f(pow(max(0.,dot(reflect(d,n),key)),12.));
            }
            if m.y==4 {col=fxBrass(n,d,honey);}
            if m.y==5 {col=fxBrass(n,d,honey)*0.63+honey*0.57;}
            if m.y==6 {col=blue*light;}
            dep=z;
            break;
        }
        z+=m.x*0.64;
    }
    for(var i=0;i<6;i++){
        let f=f32(i);
        let law=f*1.0472+time*1.67;
        let pos=vec3f(0.366*cos(law),0.091+0.223*sin(law*2.+time*1.61),0.237*sin(law));
        let axis=vec3f(-0.021*sin(law),0,0.017*cos(law));
        let body=fxTrail(o,d,pos-axis,pos+axis);
        if body.z>dep {continue;}
        if body.x<0.0175 {
            let stripe=select(0.09,1.,fract(body.y*2.61)<0.61);
            col=honey*stripe*(1.18-0.41*smoothstep(0.008,0.0175,body.x));
        }
        for(var side=-1.;side<=1.;side+=2.){
            let lift=pos+vec3f(0.032*side*cos(law),0.027+0.014*sin(28.*time+f),0.029*side*sin(law));
            let wing=fxTrail(o,d,pos,lift);
            col+=blue*fxGlow(wing.x,0.008)*wing.y;
        }
        col+=honey*fxGlow(body.x,0.023)*0.28;
    }
    let spoon=wand(time);
    if dot(spoon-o,d)<dep+0.059 {col+=honey*fxStar(spoon-o,d,0.016)*0.47;}
    for(var j=0;j<12;j++){
        let f=f32(j);
        let age=fract(time*0.716+f/12.);
        let drop=wand(time-age/0.716)+vec3f(0.036*cos(f*2.9),-0.046-0.441*age*age,0.043*sin(f*1.33));
        if dot(drop-o,d)>dep {continue;}
        col+=honey*fxGlow(fxRay(drop-o,d),0.011-0.006*age)*(1.-smoothstep(0.79,1.,age));
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
