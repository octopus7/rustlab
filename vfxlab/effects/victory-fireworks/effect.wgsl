fn turret(p:vec3f)->vec3f {
    let k=fxFold(p.xz,6.0);
    return vec3f(k.x-0.173,p.y,k.y);
}

// Light trails decelerate on their way out and sag as the sparks fade.
fn bloomEnd(u:vec3f,age:f32,r:f32)->vec3f {
    return r*(u*(1.0-exp(-4.4*age))-vec3f(0,0.94*age*age,0));
}

fn jubileeSurface(p:vec3f)->vec2f {
    let q=turret(p);
    let r=length(q.xz);
    let a=length(p.xz);
    let base=max(a-0.244,abs(p.y-0.022)-0.017)-0.005;
    let ring=max(abs(fxFold(fxRotate(0.523599)*p.xz,6.0).x-0.15)-0.014,p.y-0.103);
    let tower=max(r-0.041,p.y-0.161);
    let skirt=max(r-0.047,abs(p.y-0.152)-0.011);
    let cap=max(r+0.54*(p.y-0.165)-0.054,0.164-p.y);
    let hall=max(max(abs(p.x),abs(p.z))-0.074,p.y-0.219);
    let apex=max(max(abs(p.x),abs(p.z))+0.81*(p.y-0.214)-0.087,0.213-p.y);
    let gate=max(length(vec2f(p.x,max(p.y-0.064,0.0)))-0.028,0.11-p.z);
    var hit=vec2f(min(min(base,hall),max(-gate,min(min(tower,skirt),ring))),1);
    let roof=min(apex,cap)*0.75;
    if roof<hit.x {hit=vec2f(roof,2);}
    let gem=min(length(vec3f(0,0.323,0)-p)-0.011,length(q-vec3f(0,0.265,0))-0.007);
    let arch=max(length(vec2f(p.x,max(p.y-0.064,0.0)))-0.028,abs(p.z-0.131)-0.002);
    if arch<hit.x {hit=vec2f(arch,4);}
    if gem<hit.x {hit=vec2f(gem,3);}
    return hit;
}

fn jubilee(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let gold=vec3f(1.0,0.63,0.18);
    let sky=vec3f(0.069,0.24,0.56);
    let rose=vec3f(1.0,0.068,0.36);
    let aqua=vec3f(0.034,0.81,1.0);
    let night=vec3f(0.10,0.12,0.31);
    let turn=fxRotate(0.083*sin(time*0.53));
    let eye=ro-vec3f(0);
    let xo=turn*eye.xz;
    let xd=turn*rd.xz;
    let o=vec3f(xo.x,eye.y,xo.y);
    let d=vec3f(xd.x,rd.y,xd.y);
    var col=fxFloor(ro,rd,mix(rose,aqua,0.5+0.43*cos(time*3.0))*0.29,0.341);
    let water=fxPlane(o,d,vec3f(0,1,0),0.003);
    if water>0 {
        let q=(o+d*water).xz;
        let r=length(q);
        col+=sky*fxGlow(r-0.249,0.009)*0.62;
        let ripples=0.51+0.49*sin(314.0*r-7.5*time+11.0*noise2(q*52.0));
        col*=0.81+0.39*ripples;
    }
    let span=boxRange(o,d,vec3f(-0.25,0,-0.25),vec3f(0.25,0.34,0.25));
    var depth=span.x;
    var last=7.0;
    for(var i=0;i<91 && depth<span.y;i++){
        let p=o+d*depth;
        let hit=jubileeSurface(p);
        if hit.x<0.00036 {
            last=depth;
            let e=vec2f(0.00055,-0.00055);
            let n=normalize(e.xyy*jubileeSurface(p+e.xyy).x+e.yyx*jubileeSurface(p+e.yyx).x+
                            e.yxy*jubileeSurface(p+e.yxy).x+e.xxx*jubileeSurface(p+e.xxx).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.67,0.78,0.48))));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let mat=i32(hit.y);
            col=fxBrass(n,d,gold)+gold*(0.14+0.23*light);
            let q=turret(p);
            let r=length(q.xz);
            let uplight=max(0.0,n.y);
            col=night*(0.46+0.78*light+0.26*noise3(p*89.0))+sky*rim*0.56;
            if mat==1 {
                let window=fxFold(q.xz,7.0);
                let slit=max(abs(window.y)-0.004,abs(p.y-0.123)-0.010);
                let main=fract(vec2f(22.0*(p.x+p.z),26.0*p.y))-0.5;
                if (r<0.044 && slit<0.0) || (length(p.xz)<0.108 && max(abs(main.x)*1.7,abs(main.y))<0.236) {
                    col=gold*(1.24+0.29*sin(time*3.4+p.y*82.0));
                }
                col+=sky*(fxGlow(p.y-0.102,0.0016)+fxGlow(p.y-0.041,0.002))*0.67;
            }
            if mat==2 {
                let tint=mix(rose,sky,0.57);
                col=fxBrass(n,d,tint)*0.66+tint*0.23+sky*uplight*0.46;
                col+=gold*fxGlow(p.y-select(0.166,0.216,length(p.xz)<0.107),0.0014)*0.63;
            }
            if mat==3 {col=gold*1.28;}
            if mat==4 {col=gold*(1.13+0.24*sin(8.0*time));}
            break;
        }
        depth+=hit.x*0.85;
    }
    for(var j=0;j<4;j++){
        let k=f32(j);
        let phase=fract(0.466*time+0.514+0.248*k);
        let hue=select(select(gold,rose,j==1),select(aqua,vec3f(0.54,0.22,1.0),j==3),j>1);
        let pos=vec3f(0.198*cos(1.571*k+0.23),0.49+0.03*sin(k*3.67),0.174*sin(1.571*k+0.23));
        let origin=vec3f(pos.x*0.71,0.107,pos.z*0.71);
        if phase<0.222 {
            let f=phase/0.222;
            let a=mix(origin,pos,max(0.0,f-0.229));
            let b=mix(origin,pos,f);
            let line=fxTrail(o,d,a,b);
            if line.z<last {col+=hue*fxGlow(line.x,0.0027)*line.y;}
            if dot(b-o,d)<last {col+=hue*fxStar(b-o,d,0.0087);}
            continue;
        }
        let age=(phase-0.222)/0.778;
        let rad=0.161+0.013*sin(4.33*k);
        let delta=pos-o;
        let center=delta-vec3f(0.0,0.14*age*age,0);
        let falloff=1.0-smoothstep(0.164,0.255,fxRay(center,d));
        if falloff<=0.0 || dot(delta,d)>last+0.198 {continue;}
        col+=hue*fxStar(delta,d,0.023)*falloff*exp(-age*22.0);
        col+=hue*fxGlow(fxRay(center,d),0.074)*(1.0-age)*0.14*falloff;
        for(var i=0;i<73;i++){
            let h=f32(i);
            let seed=hash21(vec2f(h+1,k+1));
            let y=2.0*(h+0.5)/73.0-1.0;
            let xz=fxPolar(2.39996*h+k*1.3)*sqrt(max(0.0,1.0-y*y));
            let direction=vec3f(xz.x,y,xz.y)*(0.69+0.34*seed);
            let point=pos+bloomEnd(direction,age,rad);
            let tail=pos+bloomEnd(direction,max(age-0.106-0.163*age,0.0),rad);
            let line=fxTrail(o,d,tail,point);
            if line.z>last || line.x>0.041 {continue;}
            let alpha=(1.0-smoothstep(0.33+0.34*seed,1.0,age))*(1.0-smoothstep(0.027,0.041,line.x));
            let blink=0.68+0.32*sin(seed*23.0+age*46.0);
            let dye=mix(hue,vec3f(1,0.91,0.67),0.41*seed);
            col+=hue*alpha*fxGlow(line.x,0.0016)*line.y*0.83;
            col+=dye*alpha*blink*fxGlow(fxRay(point-o,d),0.0024+0.0012*seed);
            if i%6==0 {col+=dye*alpha*blink*fxStar(point-o,d,0.0032);}
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(jubilee(ro,normalize(rd+footprint),time) + jubilee(ro,normalize(rd-footprint),time));
}
