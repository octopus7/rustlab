var<private> awaken:f32;
var<private> clockwork:f32;

// Each slate turns about the same axis, locking from the plinth upward.
fn slate(p:vec3f)->vec4f {
    let spacing=0.078+0.019*awaken;
    let row=clamp(round((p.y-0.176)/spacing),0.0,4.0);
    let turn=1.0-smoothstep(0.14*row,0.14*row+0.412,awaken);
    let q=fxRotate(turn*(1.63+0.75*row+0.27*sin(clockwork+row)))*p.xz;
    return vec4f(q.x,p.y-0.176-row*spacing,q.y,row);
}

fn waystoneSurface(p:vec3f)->vec2f {
    let a=slate(p);
    let taper=0.117-0.0086*a.w;
    let slab=fxBox(a.xyz,vec3f(taper,0.031,taper))-0.006;
    let peak=0.76*(max(abs(a.x),abs(a.z))+0.73*(a.y+0.037)-0.086);
    let piece=select(slab,max(-a.y-0.037,peak),a.w==4);
    let alternate=max(length(p.xz)-0.176,abs(p.y-0.398)-0.249);
    let neighbor=(0.078+0.019*awaken)-abs(a.y)-0.037;
    let watch=a.w>0 && a.w<4 || (a.w==0 && a.y>0.0) || (a.w==4 && a.y<0.0);
    let block=select(piece,min(piece,max(alternate,neighbor)),watch);
    let r=length(p.xz);
    let facet=fxFold(p.xz,8.0);
    let plinth=max(facet.x-0.243,abs(p.y-0.04)-0.025)-0.007;
    let tier=max(facet.x-0.182,abs(p.y-0.092)-0.015)-0.008;
    let collar=max(facet.x-0.146,abs(p.y-0.123)-0.011)-0.005;
    let ribbon=max(facet.x-0.249,abs(p.y-0.049)-0.007)-0.002;
    let core=max(r-0.056,abs(p.y-0.324)-0.15-0.061*awaken);
    var hit=vec2f(block,1);
    let base=min(min(plinth,tier),collar);
    if base<hit.x {hit=vec2f(base,2);}
    if ribbon<hit.x {hit=vec2f(ribbon,3);}
    if core<hit.x {hit=vec2f(core,4);}
    let ward=fxFold(fxRotate(clockwork*0.36)*p.xz,6.0);
    let height=0.076+awaken*(0.103+0.049*sin(clockwork*1.72+ward.z));
    let fin=vec3f(ward.x-0.305,p.y-height,ward.y);
    let diamond=(abs(fin.y)+1.82*max(abs(fin.x),abs(fin.z))-0.069)*0.47;
    if diamond<hit.x {hit=vec2f(diamond,5);}
    return hit;
}

fn waystone(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let gold=vec3f(1.0,0.63,0.18);
    let phase=fract(time*0.183);
    awaken=smoothstep(0.044,0.369,phase)*(1.0-smoothstep(0.748,0.963,phase));
    clockwork=time;
    let arcane=vec3f(0.03,0.96,0.83);
    let cobalt=vec3f(0.064,0.36,0.89);
    let slateBlue=vec3f(0.13,0.23,0.311);
    let turn=fxRotate(0.36+0.19*sin(time*0.78));
    let eye=ro-vec3f(0);
    let xo=turn*eye.xz;
    let xd=turn*rd.xz;
    let o=vec3f(xo.x,eye.y,xo.y);
    let d=vec3f(xd.x,rd.y,xd.y);
    var col=fxFloor(ro,rd,mix(cobalt,arcane,awaken)*0.21,0.341);

    let span=boxRange(o,d,vec3f(-0.372,0,-0.372),vec3f(0.372,0.664,0.372));
    var depth=span.x;
    var last=7.0;
    for(var i=0;i<117 && depth<span.y;i++){
        let p=o+d*depth;
        let hit=waystoneSurface(p);
        if hit.x<0.00036 {
            last=depth;
            let e=vec2f(0.00055,-0.00055);
            let n=normalize(e.xyy*waystoneSurface(p+e.xyy).x+e.yyx*waystoneSurface(p+e.yyx).x+
                            e.yxy*waystoneSurface(p+e.yxy).x+e.xxx*waystoneSurface(p+e.xxx).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.67,0.78,0.48))));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let mat=i32(hit.y);
            col=fxBrass(n,d,gold)+gold*(0.14+0.23*light);
            let r=length(p.xz);
            if mat==1 || mat==2 {
                let marble=fbm3(vec3f(21,45,27)*p);
                let vein=abs(sin(29.0*p.y+9.1*marble));
                col=slateBlue*(0.37+0.61*marble+0.53*light)+fxBrass(n,d,slateBlue)*0.36;
                col+=gold*(1.0-smoothstep(0.028,0.147,vein))*0.071;
                col+=arcane*rim*0.21*awaken;
            }
            if mat==1 {
                let q=slate(p);
                let g=fxFold(q.xz,4.0);
                let cover=0.117-0.0086*q.w;
                let y=q.y+0.078*(q.w-1.8);
                let rune=abs(g.y)+0.58*abs(y);
                let seam=abs(abs(q.y)-0.028);
                let keyed=smoothstep(0.14*q.w,0.14*q.w+0.413,awaken);
                let pulse=0.79+0.21*cos(24.0*p.y-time*4.97);
                if g.x>cover-0.006 {
                    let rail=abs(abs(g.y)-cover+0.014);
                    col+=gold*fxGlow(min(rail,seam),0.0013)*0.52;
                    let mark=min(abs(rune-0.068),abs(g.y));
                    col+=arcane*fxGlow(mark,0.0034)*(0.19+1.13*keyed*pulse);
                    col+=cobalt*exp(-44.0*abs(g.y))*keyed;
                }
                if q.w==4 {
                    col+=gold*fxGlow(q.y-0.019,0.0024);
                    col+=arcane*fxGlow(g.y,0.004)*keyed;
                }
            }
            if mat==2 {col+=gold*fxGlow(p.y-0.102,0.0019)*0.68;}
            if mat==4 {col=arcane*(0.16+1.27*awaken);}
            if mat==5 {
                col=fxBrass(n,d,mix(slateBlue,cobalt,awaken))+arcane*(0.11+0.43*awaken+rim*0.23);
                let ward=fxFold(fxRotate(clockwork*0.36)*p.xz,6.0);
                let h=0.076+awaken*(0.103+0.049*sin(clockwork*1.72+ward.z));
                col+=gold*fxGlow(p.y-h,0.0034);
            }
            break;
        }
        depth+=hit.x*0.79;
    }
    let floorT=fxPlane(o,d,vec3f(0,1,0),0.009);
    if floorT>0 && floorT<last {
        let q=(o+d*floorT).xz;
        let r=length(q);
        let tooth=fxFold(fxRotate(clockwork*0.36)*q,36.0);
        col+=arcane*fxGlow(abs(r-0.31)-0.034,0.0023)*(0.28+0.53*awaken);
        if r>0.286 && r<0.331 {col+=cobalt*fxGlow(tooth.y,0.0027)*awaken;}
    }
    for(var j=0;j<6;j++){
        let k=f32(j);
        let v=fxPolar(k*fxTau/6.0-clockwork*0.36)*0.305;
        let height=0.076+awaken*(0.103+0.049*sin(clockwork*1.72+k));
        let a=vec3f(v.x,0.013,v.y);
        let b=vec3f(v.x,height-0.051,v.y);
        let light=fxTrail(o,d,a,b);
        if light.z<last {col+=arcane*fxGlow(light.x,0.0034)*awaken*0.51;}
    }
    for(var i=0;i<53;i++){
        let k=f32(i);
        let seed=hash21(vec2f(k,6.71));
        let age=fract(seed+time*0.49);
        let u=fxPolar(k*2.4+age*2.11)*(0.327-0.217*age);
        let p=vec3f(u.x,0.052+age*0.613,u.y);
        let ray=fxTrail(o,d,p-vec3f(0,0.031+seed*0.068,0),p);
        if ray.z<last {col+=mix(cobalt,arcane,seed)*fxGlow(ray.x,0.0019)*ray.y*awaken*sin(age*3.14159);}
    }
    let tip=vec3f(0,0.569+0.076*awaken,0)-o;
    if dot(tip,d)<last+0.034 {col+=arcane*fxStar(tip,d,0.017)*pow(awaken,7.0);}
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(waystone(ro,normalize(rd+footprint),time) + waystone(ro,normalize(rd-footprint),time));
}
