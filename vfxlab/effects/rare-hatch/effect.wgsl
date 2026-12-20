var<private> born:f32;
var<private> wiggle:mat2x2f;
var<private> flap:mat2x2f;

fn pet(p:vec3f)->vec3f {
    let q=p-vec3f(0,0.138+0.277*born,0.018);
    return vec3f(wiggle*q.xy,q.z);
}

fn halfShell(p:vec3f,top:bool)->f32 {
    let h=p.y-0.248;
    let crack=fxFold(p.xz,11.0);
    let jagged=h-0.66*abs(crack.y)+0.02;
    let shell=length(vec3f(p.x,0.805*h,p.z))+0.079*h-0.182;
    return max(abs(shell)-0.007,select(jagged,-jagged,top))*0.81;
}

fn wingPoint(q:vec3f)->vec3f {
    let wing=flap*vec2f(abs(q.x)-0.093,q.z+0.039);
    return vec3f(wing.x,q.y+0.085,wing.y);
}

fn hatchSurface(p:vec3f)->vec2f {
    let q=pet(p);
    let cap=p-vec3f(0,0.236*born,-0.021*born);
    let lower=halfShell(p,false);
    let upper=halfShell(vec3f(cap.x,cap.y-0.008*born,cap.z)/(1.0-0.136*born),true)*(1.0-0.136*born);
    var hit=vec2f(min(lower,upper),1);
    let r=length(p.xz);
    let nest=length(vec2f(r-0.144,p.y-0.047))-0.037;
    if nest<hit.x {hit=vec2f(nest,2);}
    if born>0.061 {
        let head=length(vec3f(q.x*0.85,q.y,q.z))-0.119;
        let muzzle=length(vec3f(q.x*0.69,(q.y+0.047)*1.17,q.z-0.098))-0.068;
        let neck=fxRod(q,vec3f(0,-0.19,0),vec3f(0,-0.047,-0.021))-0.085;
        let scale=fxRod(q,vec3f(0,-0.19,0.041),vec3f(0,-0.067,0.041))-0.062;
        let arm=fxRod(vec3f(abs(q.x),q.y,q.z),vec3f(0.049,-0.11,0.011),vec3f(0.113,-0.139,0.105))-0.032;
        let paw=min(arm,length(vec3f(abs(q.x)-0.117,q.y+0.143,q.z-0.115))-0.042);
        let limit=min(0.241-p.y,length(p.xz)-0.148);
        let body=max(min(min(head,muzzle),min(neck,paw)),max(0.057-p.y,limit));
        if body<hit.x {hit=vec2f(body,3);}
        if scale<hit.x && p.y>0.07 {hit=vec2f(scale,4);}
        let eyes=length(vec3f(abs(q.x)-0.077,q.y-0.009,q.z-0.094))-0.031;
        if eyes<hit.x && p.y>0.21 {hit=vec2f(eyes,5);}
        let nostril=length(vec3f(abs(q.x)-0.039,q.y+0.024,q.z-0.155))-0.009;
        if nostril<hit.x && p.y>0.239 {hit=vec2f(nostril,6);}
        if born>0.638 {
            let w=wingPoint(q);
            let f=clamp((born-0.638)*3.33,0.0,1.0);
            let bar=fxRod(w,vec3f(0),vec3f(0.192,0.147,0)*f)-0.011;
            let notch=abs(fract(w.x*16.0)-0.5);
            let triangle=max(max(-w.x,w.x-0.212*f),max(w.y-0.78*w.x,w.x*0.27-0.086*f+notch*0.061-w.y));
            let fabric=max(triangle*0.69,abs(w.z-0.015*sin(w.x*23.0))-0.006);
            if max(bar,0.244-p.y)<hit.x {hit=vec2f(max(bar,0.244-p.y),3);}
            if max(fabric,0.246-p.y)<hit.x {hit=vec2f(max(fabric,0.246-p.y),7);}
        }
    }
    return hit;
}

fn hatch(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let gold=vec3f(1.0,0.63,0.18);
    let phase=fract(time*0.211);
    let rise=smoothstep(0.166,0.351,phase)*(1.0-smoothstep(0.778,0.971,phase));
    born=rise*(1.0+0.047*sin(time*7.0));
    wiggle=fxRotate(0.143*sin(time*3.52));
    flap=fxRotate(0.61+0.51*sin(time*8.25));
    let shell=vec3f(0.92,0.82,0.64);
    let jade=vec3f(0.071,0.73,0.48);
    let pink=vec3f(0.92,0.27,0.28);
    let purple=vec3f(0.29,0.19,0.52);
    let turn=fxRotate(0.414*sin(time*1.67)+0.13*sin(30.0*time)*(1.0-rise));
    let eye=ro-vec3f(0);
    let xo=turn*eye.xz;
    let xd=turn*rd.xz;
    let o=vec3f(xo.x,eye.y,xo.y);
    let d=vec3f(xd.x,rd.y,xd.y);
    var col=fxFloor(ro,rd,jade*0.21,0.341);

    let span=boxRange(o,d,vec3f(-0.374,0,-0.378),vec3f(0.374,0.713,0.281));
    var depth=span.x;
    var last=7.0;
    for(var i=0;i<99 && depth<span.y;i++){
        let p=o+d*depth;
        let hit=hatchSurface(p);
        if hit.x<0.00036 {
            last=depth;
            let e=vec2f(0.00055,-0.00055);
            let n=normalize(e.xyy*hatchSurface(p+e.xyy).x+e.yyx*hatchSurface(p+e.yyx).x+
                            e.yxy*hatchSurface(p+e.yxy).x+e.xxx*hatchSurface(p+e.xxx).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.67,0.78,0.48))));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let mat=i32(hit.y);
            col=fxBrass(n,d,gold)+gold*(0.14+0.23*light);
            if mat==1 {
                let cap=p-vec3f(0,0.244*born,-0.021*born);
                let upper=halfShell(p,false)>0.00058;
                let v=select(p,cap/(1.0-0.136*born),upper);
                let q=v-vec3f(0,0.248,0);
                let row=round(11.0*q.y);
                let sector=fxFold(fxRotate(0.298*row)*q.xz,10.0);
                let spot=length(vec2f(sector.y,q.y-0.091*row))-0.026-0.009*cos(sector.z*3.77+row);
                let tint=mix(vec3f(0.028,0.49,0.44),shell,smoothstep(-0.002,0.002,spot));
                let edge=abs(q.y-0.66*abs(fxFold(q.xz,11.0).y)+0.02);
                col=tint*(0.62+0.38*light+0.13*noise3(p*98.0))+rim*0.18*shell;
                col+=gold*fxGlow(edge,0.003)*(0.29+0.29*born);
            }
            if mat==2 {
                let twist=atan2(p.z,p.x)*23.0;
                let braid=atan2(p.y-0.047,length(p.xz)-0.144);
                col=gold*(0.57+0.29*light+0.17*cos(twist+4.0*braid));
            }
            if mat==3 {
                let q=pet(p);
                let blush=length(vec3f(abs(q.x)-0.108,q.y+0.026,q.z-0.092));
                let cheek=mix(jade,pink,0.68*exp(-1563.0*blush*blush));
                col=cheek*(0.62+0.46*light)+fxBrass(n,d,cheek)*0.24;
                let smile=q.y+0.059-4.1*q.x*q.x;
                if q.z>0.137 && abs(q.x)<0.058 && abs(smile)<0.0026 {col*=0.17;}
            }
            if mat==4 {col=shell*(0.67+0.25*light+0.1*cos(186.0*p.y));}
            if mat==5 || mat==6 {
                let gloss=pow(max(0.0,dot(n,normalize(vec3f(-0.39,0.59,0.69)))),18.0);
                col=vec3f(0.031,0.048,0.095)*(0.58+0.61*light+rim)+vec3f(gloss);
            }
            if mat==7 {
                let w=wingPoint(pet(p));
                let rib=abs(fract(w.x*16.0)-0.5);
                col=purple*(1.0+0.38*light)+jade*fxGlow(rib,0.052)*0.67;
            }
            break;
        }
        depth+=hit.x*0.85;
    }
    for(var j=0;j<46;j++){
        let k=f32(j);
        let h=hash21(vec2f(k,9.51));
        let age=fract(time*0.62+h);
        let xz=fxPolar(2.4*k+age)*(0.18+0.177*age);
        let offset=vec3f(xz.x,0.219+age*0.437,xz.y)-o;
        if dot(offset,d)<last {
            col+=mix(jade,gold,h)*fxStar(offset,d,0.0027+0.003*h)*sin(3.14159*age)*rise;
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(hatch(ro,normalize(rd+footprint),time) + hatch(ro,normalize(rd-footprint),time));
}
