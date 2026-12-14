fn vaporPoint(f:f32,t:f32)->vec3f {
    let turn=fxPolar(f*8.94-t*2.69);
    let q=turn*0.059*sin(3.14159*f);
    return vec3f(0.284-0.351*f*f+q.x,0.297+0.281*f,q.y);
}

fn wishLightSurface(p:vec3f)->vec2f {
    let q=p-vec3f(-0.041,0.147,0);
    let y=q.y;
    let r=length(q.xz*vec2f(0.82,1));
    let bowl=length(vec2f(0.54*r,y))-0.087;
    let base=max(r-0.108,abs(y+0.124)-0.013)-0.006;
    let collar=length(vec2f(r-0.082,y+0.093))-0.021;
    let lid=max(length(vec2f(r,1.44*(y-0.024)))-0.129,0.07-y)*0.68;
    let band=length(vec2f(r-0.115,y-0.069))-0.0095;
    let finial=length(q-vec3f(0,0.132,0))-0.024;
    let neck=fxRod(q,vec3f(0,0.091,0),vec3f(0,0.14,0))-0.015;
    let loopR=length(vec2f(q.x+0.205,0.91*(y-0.066)));
    let handle=length(vec2f(loopR-0.081,q.z))-0.013;
    let opening=length(vec2f(length(vec2f(q.x-0.321,q.z))-0.031,y-0.139))-0.009;
    var spout=1.0;
    var a=vec3f(0.116,0,0);
    for(var i=1;i<=6;i++){
        let f=f32(i)/6.0;
        let b=vec3f(0.116+0.206*f,0.132*f*f,0);
        spout=min(spout,fxRod(q,a,b)-0.018-0.033*(1.0-f)*(1.0-f));
        a=b;
    }
    let gold=min(min(base,collar),min(min(handle,spout),min(neck,opening)));
    var hit=vec2f(min(min(bowl,lid),gold),1);
    if band<hit.x {hit=vec2f(band,2);}
    if finial<hit.x {hit=vec2f(finial,3);}
    return hit;
}

fn wishLight(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let gold=vec3f(1.0,0.63,0.18);
    let phase=fract(time*0.218);
    let rise=smoothstep(0.037,0.374,phase)*(1.0-smoothstep(0.782,0.984,phase));
    let magic=vec3f(0.041,0.96,0.76);
    let twilight=vec3f(0.21,0.24,0.99);
    let turn=fxRotate(0.33*sin(time*1.48));
    let eye=ro-vec3f(0);
    let xo=turn*eye.xz;
    let xd=turn*rd.xz;
    let o=vec3f(xo.x,eye.y,xo.y);
    let d=vec3f(xd.x,rd.y,xd.y);
    var col=fxFloor(ro,rd,mix(gold,magic,rise*0.71)*0.22,0.341);

    let span=boxRange(o,d,vec3f(-0.37,0,-0.183),vec3f(0.341,0.351,0.183));
    var depth=span.x;
    var last=7.0;
    for(var i=0;i<86 && depth<span.y;i++){
        let p=o+d*depth;
        let hit=wishLightSurface(p);
        if hit.x<0.00036 {
            last=depth;
            let e=vec2f(0.00055,-0.00055);
            let n=normalize(e.xyy*wishLightSurface(p+e.xyy).x+e.yyx*wishLightSurface(p+e.yyx).x+
                            e.yxy*wishLightSurface(p+e.yxy).x+e.xxx*wishLightSurface(p+e.xxx).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.67,0.78,0.48))));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let mat=i32(hit.y);
            col=fxBrass(n,d,gold)+gold*(0.14+0.23*light);
            let q=p-vec3f(-0.041,0.147,0);
            let r=length(q.xz*vec2f(0.82,1));
            if mat==1 {
                let ring=abs(q.y);
                if r<0.169 && ring<0.056 {
                    let cell=fxFold(q.xz*vec2f(0.82,1),14.0);
                    let inset=abs(cell.y)+0.66*ring-0.025;
                    let inlay=vec3f(0.023,0.211,0.203);
                    if inset<0 {col=fxBrass(n,d,inlay)+magic*(0.17+0.25*rise);}
                    col+=gold*(fxGlow(inset,0.0017)+fxGlow(ring-0.043,0.0018))*0.69;
                }
                col+=magic*0.22*rise*max(0.0,dot(n,normalize(vec3f(0.21,0.386,0)-p)));
            }
            if mat==2 {col=fxBrass(n,d,vec3f(0.76,0.92,0.98))+gold*rim*0.34;}
            if mat==3 {col=fxBrass(n,d,magic)+magic*rise*0.36;}
            break;
        }
        depth+=hit.x*0.86;
    }
    if rise<=0.0001 {return col;}
    var previous=vaporPoint(0.0,time);
    var mist=vec3f(0);
    var filament=0.0;
    for(var i=1;i<=32;i++){
        let f=f32(i)/32.0;
        let next=vaporPoint(f,time);
        let delta=next-o;
        let z=dot(delta,d);
        let r=fxRay(delta,d);
        let width=0.018+0.047*sin(3.14159*f);
        let visible=(1.0-smoothstep(rise-0.12,rise+0.043,f))*(1.0-smoothstep(1.22,2.20,r/width));
        if r<width*2.21 && z<last && visible>0 {
            let point=o+d*z;
            let air=fbm3(point*33.0+vec3f(0.41*time,-time*2.1,f*1.53));
            let density=exp(-pow(r/width,2.0)*1.31)*(0.057+1.13*air*air);
            let line=fxTrail(o,d,previous,next);
            let dye=mix(magic,twilight,f);
            mist+=dye*density*visible*0.207;
            filament=max(filament,fxGlow(line.x,width*0.19)*visible*(0.66+0.27*sin(33.0*f-time*6.0)));
        }
        previous=next;
    }
    col+=mist+magic*filament*0.72;
    let lamp=vaporPoint(0.0,time)-o;
    if dot(lamp,d)<last+0.031 {col+=magic*fxStar(lamp,d,0.014)*rise;}
    let star=vaporPoint(1.0,time)-o;
    let bloom=smoothstep(0.844,1.0,rise);
    col+=gold*fxStar(star,d,0.025)*bloom;
    for(var i=0;i<45;i++){
        let k=f32(i);
        let seed=hash21(vec2f(k,7.12));
        let age=fract(time*0.59+seed);
        let spin=fxPolar(k*2.4+time*2.1+age*7.27);
        let xz=spin*(0.013+0.157*age);
        let delta=vaporPoint(age,time)+vec3f(xz.x,0.037*sin(k*8.7),xz.y)-o;
        let appear=1.0-smoothstep(rise-0.12,rise+0.01,age);
        if dot(delta,d)<last {col+=mix(magic,gold,seed)*fxStar(delta,d,0.0016+0.0034*seed)*sin(3.14159*age)*appear;}
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(wishLight(ro,normalize(rd+footprint),time) + wishLight(ro,normalize(rd-footprint),time));
}
