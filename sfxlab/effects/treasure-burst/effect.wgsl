// Two rigid parts share a hinge behind the lip. The inside of the
// barrel-vaulted lid is hollow, so side views retain the correct depth.
fn coffer(p: vec3f, angle: f32) -> vec2f {
    let a=abs(p);
    let base=fxBox(p-vec3f(0,0.152,0),vec3f(0.252,0.102,0.142))-0.008;
    let cavity=fxBox(p-vec3f(0,0.25,0),vec3f(0.230,0.134,0.123));
    let brace=fxBox(p-vec3f(0,0.152,0),vec3f(0.263,0.108,0.153))-0.004;
    let band=min(abs(a.x-0.208)-0.018, abs(abs(p.y-0.152)-0.091)-0.012);
    let foot=fxBox(vec3f(a.x,p.y,a.z)-vec3f(0.212,0.030,0.117),vec3f(0.035,0.019,0.028))-0.009;
    let plate=fxBox(vec3f(p.x,p.y-0.192,p.z-0.158),vec3f(0.045,0.056,0.008))-0.008;
    let bolt=length(vec3f(a.x-0.207,abs(p.y-0.151)-0.058,a.z-0.156))-0.008;
    let rim=min(min(foot,plate),min(max(max(brace,band),-cavity),bolt));
    var hit=vec2f(max(base,-cavity),1.0);
    if rim<hit.x {hit=vec2f(rim,2.0);}
    let inner=fxBox(p-vec3f(0,0.200,0),vec3f(0.231,0.045,0.123));
    if inner<hit.x {hit=vec2f(inner,3.0);}
    let local=fxRotate(angle)*(p.yz-vec2f(0.266,-0.148))-vec2f(0.0,0.148);
    let r=length(local);
    let arch=max(local.x*-1.0,abs(r-0.138)-0.011);
    let end=max(a.x-0.261,max(-local.x,r-0.149));
    let panel=min(max(a.x-0.256,arch),max(0.244-a.x,end));
    let strap=max(max(abs(a.x-0.208)-0.016,abs(r-0.150)-0.007),-local.x);
    let rail=max(abs(local.x-0.009)-0.009,max(abs(abs(local.y)-0.141)-0.014,a.x-0.264));
    let disk=max(abs(a.x-0.255)-0.012,max(abs(r-0.133)-0.018,-local.x));
    let edge=min(min(strap,disk),rail)-0.003;
    if panel<hit.x {hit=vec2f(panel,4);}
    if edge<hit.x {hit=vec2f(edge,2);}
    return hit;
}

fn treasureColor(p: vec3f,d: vec3f,id: f32,angle: f32,openness: f32) -> vec3f {
    let e=vec2f(0.00065,-0.00065);
    let n=normalize(e.xyy*coffer(p+e.xyy,angle).x+e.yyx*coffer(p+e.yyx,angle).x+
                    e.yxy*coffer(p+e.yxy,angle).x+e.xxx*coffer(p+e.xxx,angle).x);
    let light=max(0.0,dot(n,normalize(vec3f(-0.48,0.83,0.62))));
    let gold=vec3f(1.0,0.64,0.16);
    let local=fxRotate(angle)*(p.yz-vec2f(0.266,-0.148))-vec2f(0.0,0.148);
    let inner=max(0.0,dot(n,normalize(vec3f(0,0.279,0)-p)));
    let halo=gold*inner*openness*exp(-length(p-vec3f(0,0.30,0))*4.2);
    if id==3.0 {
        let coin=(p.xz+vec2f(0.012,0.014))*vec2f(25.8,27.8)+0.15*vec2f(sin(p.z*90.0),cos(p.x*78.0));
        let v=fract(coin)-0.5;
        let gr=hash21(floor(coin));
        let shine=pow(max(0.0,dot(normalize(vec3f(v,0.25)),normalize(vec3f(-0.34,0.66,0.58)))),4.0);
        let engraving=fxGlow(length(v)-0.38,0.048);
        return gold*(0.37+0.62*gr + 0.50*engraving) + vec3f(1.0,0.84,0.37)*(shine+0.17);
    }
    if id==2.0 {
        let key=min(length(p.xy-vec2f(0,0.201))-0.015,
                    max(abs(p.x)-0.007-0.15*(0.208-p.y),abs(p.y-0.178)-0.019));
        if p.z>0.163 && key<0.0 {return vec3f(0.045,0.014,0.009);}
        let style=fxBrass(n,d,gold)*(0.77+0.27*noise3(p*134.0));
        let trace=abs(abs(p.x)-0.208);
        return style+gold*(0.14+0.26*light)+halo+gold*0.25*fxGlow(trace-0.011,0.001);
    }
    let board=select(p.y,atan2(local.y,max(local.x,0.0))*0.15,id==4.0);
    let uv=vec2f(4.0*p.x+7.0*p.z,board*47.0+0.41*noise3(p*9.0));
    let grain=fbm(uv*2.6);
    let groove=smoothstep(0.0,0.115,abs(fract(board*17.5)-0.5));
    let wood=mix(vec3f(0.18,0.029,0.024),vec3f(0.69,0.19,0.045),grain);
    return wood*(0.37+light*0.69)*(0.31+0.69*groove)+halo*0.59;
}

// Ruby with a hexagonal belt and a flat cut table.
fn jewel(p: vec3f) -> f32 {
    let b=fxFold(p.xz,6.0).x;
    return max(max(b+p.y*0.53-0.081,b-p.y*0.75-0.079),p.y-0.049)*0.78;
}

fn findTreasure(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let turn=fxRotate(-0.28);
    let a=turn*ro.xz;
    let b=turn*rd.xz;
    let o=vec3f(a.x,ro.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let beat=fract(time*0.182)*5.495;
    let open=smoothstep(0.3,1.27,beat)*(1.0-smoothstep(4.24,5.32,beat));
    let angle=open*(1.96+0.054*sin(beat*8.7));
    let lift=smoothstep(0.91,1.99,beat)*(1.0-smoothstep(3.76,4.6,beat));
    let center=vec3f(0.018*sin(2.4*time),0.15+lift*(0.43+0.025*sin(4.0*time)),0.046);
    let glow=vec3f(1.0,0.48,0.076);
    var color=fxFloor(o,d,glow*(0.128+open*0.12),0.43);
    if d.y < -0.0001 {
        let floorPoint=abs((o-o.y*d/d.y).xz);
        let shade=length(max(vec2f(0),floorPoint-vec2f(0.227,0.114)));
        let feet=length(max(vec2f(0),abs(floorPoint-vec2f(0.212,0.117))-vec2f(0.032,0.029)));
        color *= (1.0-0.78*exp(-shade*30.0))*(1.0-0.85*exp(-feet*73.0));
    }
    var far=10.0;
    let region=boxRange(o,d,vec3f(-0.29,0.0,-0.399),vec3f(0.29,0.618,0.20));
    var t=region.x;
    for(var j=0;j<108 && t<region.y;j++) {
        let p=o+d*t;
        let hit=coffer(p,angle);
        if hit.x<0.00043 {
            color=treasureColor(p,d,hit.y,angle,open);
            far=t;
            break;
        }
        t+=hit.x*0.90;
    }
    if open<0.001 {return color;}
    let rot=fxRotate(time*1.47);
    let c=rot*(o-center).xz;
    let v=rot*d.xz;
    let go=vec3f(c.x,o.y-center.y,c.y);
    let gd=vec3f(v.x,d.y,v.y);
    let span=fxBall(go,gd,0.119);
    var u=span.x;
    for(var k=0;k<35 && u<min(far,span.y);k++){
        let p=go+gd*u;
        let m=jewel(p);
        if m<0.00048 {
            let e=vec2f(0.00046,-0.00046);
            let n=normalize(e.xyy*jewel(p+e.xyy)+e.yyx*jewel(p+e.yyx)+e.yxy*jewel(p+e.yxy)+e.xxx*jewel(p+e.xxx));
            let tint=vec3f(0.69,0.013,0.136);
            let facet=fxFold(refract(gd,n,0.61).xz,8.0);
            let light=0.53+0.39*sin(facet.z*4.1+time*2.7);
            let band=fxFold(p.xz,6.0);
            let seam=1.0-smoothstep(0.0,0.0014,abs(band.x*0.57735-abs(band.y)));
            let body=mix(tint,vec3f(0.27,0.006,0.055),smoothstep(-0.014,0.001,p.y));
            let flash=pow(max(0.0,dot(n,normalize(vec3f(-0.73,0.4,0.58)))),9.0);
            color=fxBrass(n,gd,tint)*0.79+body*light+vec3f(1.0,0.45,0.81)*(0.46*flash+0.065*seam);
            far=u;
            break;
        }
        u+=m;
    }
    let offset=center-o;
    let spin=fxPolar(-time*1.47)*0.077;
    let glint=offset+vec3f(spin.x,0.0,spin.y);
    if dot(glint,d)<far+0.005 {
        color+=vec3f(1.0,0.68,0.55)*fxStar(glint,d,0.005)*lift;
    }
    color+=vec3f(0.59,0.035,0.073)*lift*exp(-fxRay(offset,d)*16.0);
    // Short crossing shafts and starpoints rising from the treasure.
    for(var j=0;j<58;j++){
        let f=f32(j);
        let seed=hash21(vec2f(f,3.231));
        let life=fract(0.54*time+f*0.618034);
        let s=fxPolar(f*2.372)*vec2f(0.21,0.09)*(0.34+0.67*seed);
        let start=vec3f(s.x,0.249,s.y);
        let end=vec3f(1.61*s.x,0.54+0.197*seed,1.48*s.y+0.021);
        let delta=mix(start,end,life)-o;
        if dot(delta,d)<far {
            color+=vec3f(1.0,0.84,0.31)*open*sin(3.14159*life)*fxStar(delta,d,0.0016+0.0018*seed);
        }
        if j<17 {
            let beam=fxTrail(o,d,start,end);
            if beam.z<far {
                color+=glow*open*(0.16+0.07*cos(5.3*time+f))*exp(-beam.x*56.0)*(1.0-beam.y);
            }
        }
    }
    return color;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(findTreasure(ro,normalize(rd+footprint),time) + findTreasure(ro,normalize(rd-footprint),time));
}
