var<private> unveil:f32;
var<private> wobble:mat2x2f;

fn cloche(p:vec3f)->vec3f {
    let q=p-vec3f(-0.041*unveil,0.071+0.303*unveil,-0.032*unveil);
    return vec3f(wobble*q.xy,q.z);
}

fn feastSurface(p:vec3f)->vec2f {
    let q=cloche(p);
    let y=p.y;
    let r=length(p.xz);
    let dome=max(abs(length(vec3f(q.x,max(q.y-0.043,0.0)*1.15,q.z))-0.241)-0.006,-q.y)*0.76;
    let band=length(vec2f(length(q.xz)-0.241,q.y))-0.012;
    let ornament=length(vec2f(length(q.xz)-0.056,q.y-0.246))-0.013;
    let handle=length(vec2f(length(vec2f(q.x,q.y-0.281))-0.039,q.z))-0.011;
    let dish=max(r-0.28,abs(y-0.049)-0.013)-0.006;
    let edge=length(vec2f(r-0.282,y-0.057))-0.012;
    let foot=length(vec2f(r-0.21,y-0.023))-0.021;
    let base=max(abs(y-0.132)-0.058,r-0.166)-0.006;
    let jam=max(abs(y-0.129)-0.011,r-0.171)-0.004;
    let folds=fxFold(p.xz,14.0);
    let swirl=length(vec3f(folds.x-0.141,(y-0.201)*1.14,folds.y))-0.032;
    let sugar=max(r-0.173,abs(y-0.19)-0.009)-0.006;
    let drip=length(vec3f(folds.x-0.17,folds.y,y-clamp(y,0.161+0.013*sin(4.27*folds.z),0.194)))-0.01;
    var hit=vec2f(dome,1);
    let gold=min(min(band,ornament),min(handle,edge));
    if gold<hit.x {hit=vec2f(gold,2);}
    if min(foot,dish)<hit.x {hit=vec2f(min(foot,dish),3);}
    if base<hit.x {hit=vec2f(base,4);}
    if jam<hit.x {hit=vec2f(jam,5);}
    let cream=min(swirl*0.86,min(sugar,drip));
    if cream<hit.x {hit=vec2f(cream,6);}
    let fruit=fxFold(p.xz,6.0);
    let cherry=length(vec3f(fruit.x-0.085,y-0.223,fruit.y))-0.029;
    let middle=length(vec3f(p.x,(y-0.218)*0.87,p.z))-0.042;
    if min(cherry,middle)<hit.x {hit=vec2f(min(cherry,middle),7);}
    let sprig=fxRod(vec3f(fruit.x,y,fruit.y),vec3f(0.085,0.235,0),vec3f(0.06,0.271,0.02))-0.0036;
    if sprig<hit.x {hit=vec2f(sprig,8);}
    return hit;
}

fn feast(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let gold=vec3f(1.0,0.63,0.18);
    let phase=fract(time*0.226);
    let rise=smoothstep(0.102,0.392,phase)*(1.0-smoothstep(0.732,0.95,phase));
    unveil=rise*(1.0+0.027*sin(time*4.38));
    wobble=fxRotate(-0.226*unveil);
    let crimson=vec3f(0.94,0.039,0.089);
    let silver=vec3f(0.69,0.83,0.94);
    let cream=vec3f(1.0,0.91,0.74);
    let turn=fxRotate(0.38*sin(time*1.63));
    let eye=ro-vec3f(0);
    let xo=turn*eye.xz;
    let xd=turn*rd.xz;
    let o=vec3f(xo.x,eye.y,xo.y);
    let d=vec3f(xd.x,rd.y,xd.y);
    var col=fxFloor(ro,rd,mix(silver,crimson,0.67*rise)*0.215,0.341);

    let span=boxRange(o,d,vec3f(-0.35,0,-0.329),vec3f(0.331,0.743,0.329));
    var depth=span.x;
    var last=7.0;
    for(var i=0;i<122 && depth<span.y;i++){
        let p=o+d*depth;
        let hit=feastSurface(p);
        if hit.x<0.00036 {
            last=depth;
            let e=vec2f(0.00055,-0.00055);
            let n=normalize(e.xyy*feastSurface(p+e.xyy).x+e.yyx*feastSurface(p+e.yyx).x+
                            e.yxy*feastSurface(p+e.yxy).x+e.xxx*feastSurface(p+e.xxx).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.67,0.78,0.48))));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let mat=i32(hit.y);
            col=fxBrass(n,d,gold)+gold*(0.14+0.23*light);
            let q=cloche(p);
            let r=length(p.xz);
            if mat==1 {
                let dome=fxFold(q.xz,20.0);
                let reflections=0.38*rise*pow(max(0.0,-n.y),1.7);
                let strip=abs(dome.y)-0.014;
                col=fxBrass(n,d,silver)*0.89+silver*(0.076+0.16*light);
                col+=crimson*reflections;
                let etch=abs(q.y-0.057)+0.69*abs(dome.y);
                col+=gold*(0.53*fxGlow(etch-0.021,0.0016)+0.64*fxGlow(abs(q.y-0.055)-0.027,0.0016));
                col*=1.0-0.14*exp(-84.0*abs(strip));
            }
            if mat==3 {
                col=cream*(0.57+0.49*light)+0.24*fxBrass(n,d,silver);
                col+=gold*fxGlow(r-0.256,0.002);
                col*=0.38+0.62*smoothstep(0.162,0.23,r);
            }
            if mat==4 {
                let grain=noise3(p*213.0);
                col=vec3f(0.87,0.42,0.134)*(0.66+0.43*light+0.44*grain);
                if abs(p.y-0.131)<0.023 {col=cream*(0.73+0.27*light);}
            }
            if mat==5 || mat==7 {col=fxBrass(n,d,crimson)+crimson*(0.39+0.21*light);}
            if mat==6 {col=cream*(0.69+0.38*light+0.19*rim);}
            if mat==8 {col=vec3f(0.12,0.48,0.16)*(0.61+0.48*light);}
            if mat>=4 {col*=0.57+0.43*rise;}
            break;
        }
        depth+=hit.x*0.87;
    }
    for(var j=0;j<41;j++){
        let k=f32(j);
        let h=hash21(vec2f(k,9.6));
        let age=fract(time*0.63+h);
        let dir=fxPolar(2.4*k+age*1.53);
        let xz=dir*(0.116+0.246*age);
        let delta=vec3f(xz.x,0.146+age*(0.172+0.194*h),xz.y)-o;
        if dot(delta,d)<last {
            let color=mix(crimson,gold,h);
            col+=color*fxStar(delta,d,0.0023+0.0037*h)*sin(3.14159*age)*rise;
        }
    }
    let glint=vec3f(-0.067*unveil,0.282+0.302*unveil,0.111)-o;
    if dot(glint,d)<last+0.083 {col+=silver*fxStar(glint,d,0.013)*(0.45+0.35*sin(time*4.17));}
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(feast(ro,normalize(rd+footprint),time) + feast(ro,normalize(rd-footprint),time));
}
