fn shootHeight(f:f32,t:f32)->f32{
    let age=fract(t*0.209-0.057*f);
    let wave=smoothstep(0.01,0.17,age)*(1.0-smoothstep(0.68,0.99,age));
    return 0.159 + (0.443-0.035*abs(f-3.0)+0.051*cos(2.1*f))*wave;
}

fn reedBase(f:f32)->vec2f{
    let a=(f-3.0)*0.398;
    return vec2f(0.292*sin(a),0.206*cos(a)-0.117);
}

fn reed(p:vec3f,t:f32)->vec2f{
    var hit=vec2f(2.0,0);
    for(var j=0;j<7;j++){
        let f=f32(j);
        let height=shootHeight(f,t);
        let wind=0.039*sin(f*0.73+t*2.24)*min(1.0,p.y*p.y*2.0);
        let offset=vec2f((f-3.0)*0.027, -0.064)*p.y+vec2f(wind,0.0);
        let stem=p.xz-reedBase(f)-offset;
        let radius=length(stem);
        let span=abs(fract((p.y-height)*7.94+0.62)-0.5)*0.126;
        let width=0.032+0.003*cos(f*2.4);
        let cane=max(max(radius-width, width-radius-0.012),max(-p.y,p.y-height+0.38*stem.x));
        let node=length(vec2f(span-0.002,radius-width))-0.005;
        let side=min(cane,max(node,max(-p.y,p.y-height)));
        if side<hit.x {hit=vec2f(side,f);}
    }
    return hit;
}

fn reeds(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let jade=vec3f(0.24,0.88,0.35);
    let light=vec3f(1,0.82,0.23);
    var col=fxFloor(ro,rd,vec3f(0.031,0.17,0.09),0.38);
    let range=boxRange(ro,rd,vec3f(-0.51,0,-0.237),vec3f(0.51,0.80,0.19));
    var z=range.x;
    var stop=10.0;
    for(var i=0;i<99 && z<range.y;i++){
        let p=ro+rd*z;
        let h=reed(p,t);
        if h.x<0.00028{
            let e=vec2f(0.0007,-0.0007);
            let n=normalize(e.xyy*reed(p+e.xyy,t).x + e.yyx*reed(p+e.yyx,t).x
                 +e.yxy*reed(p+e.yxy,t).x +e.xxx*reed(p+e.xxx,t).x);
            let l=normalize(vec3f(-0.74,0.83,0.31));
            let key=0.22+0.73*max(0.0,dot(n,l));
            let stripe=pow(max(0.0,dot(reflect(rd,n),normalize(vec3f(-0.79,0.11,0.55)))),29.0);
            let height=shootHeight(h.y,t);
            let offset=height-p.y;
            let seam=abs(fract(-offset*7.94+0.62)-0.5);
            let veins=noise3(p*vec3f(267.0,8.0,267.0));
            let glow=0.65+0.35*sin(t*4.72-h.y*0.85-p.y*7.18);
            let shell=mix(vec3f(0.011,0.26,0.16),vec3f(0.51,0.89,0.27),veins);
            col=shell*key+vec3f(0.37,0.79,0.58)*stripe;
            if n.y>0.79 || seam<0.054 {col=fxBrass(n,rd,light);}
            col+=light*glow*fxGlow(seam,0.013);
            col+=jade*fxGlow(offset,0.012)*0.38;
            stop=z;break;
        }
        z+=h.x*0.83;
    }
    // Each fan leaves the cane at a node and flexes around it. Determine
    // depth from the closest point on the leaf's curved centre line.
    for(var i=0;i<7;i++){
        let f=f32(i);
        let height=shootHeight(f,t);
        let y=height-0.015;
        let wind=0.039*sin(f*0.73+t*2.24)*min(1.0,y*y*2.0);
        let base=reedBase(f)+vec2f((f-3.0)*0.027,-0.064)*y+vec2f(wind,0);
        let origin=vec3f(base.x,y,base.y);
        for(var j=0;j<4;j++){
            let a=f*1.7+f32(j)*1.78;
            let dir=fxPolar(a+0.29*sin(t*3.08+f));
            let bend=vec3f(dir.x,0.11*sin(2.5*t+a)+0.75,dir.y);
            let tip=origin+0.092*bend;
            let rib=fxTrail(ro,rd,origin,tip);
            if rib.z>stop || rib.x>0.049 {continue;}
            let width=0.011*sin(rib.y*3.14159)*(1.0+0.21*cos(a+t));
            if rib.x<width {
                col=jade*(0.42+0.36*abs(cos(a)))+light*0.38*fxGlow(rib.x,0.0011);
                stop=rib.z;
            }
        }
        if i<6 {
            let g=f+1.0;
            let point=reedBase(g);
            let nextY=shootHeight(g,t)-0.015;
            let drift=0.039*sin(g*0.73+t*2.24)*min(1.0,nextY*nextY*2.0);
            let next=vec3f(point.x+(g-3.0)*0.027*nextY+drift,nextY,point.y-0.064*nextY);
            let a=reedBase(f);
            let b=vec3f(a.x,0,a.y);
            let c=vec3f(point.x,0,point.y);
            for(var s=1;s<=15;s++) {
                let h=fract(f32(s)*0.0666667+t*0.40);
                let line=fxTrail(ro,rd,mix(b,origin,h),mix(c,next,h));
                if line.z<stop {
                    col+=vec3f(0.12,0.95,0.53)*fxGlow(line.x,0.0023)*0.26*sin(h*3.14159);
                }
            }
        }
        let tip=origin-ro;
        if dot(tip,rd)<stop+0.05 {
            let burst=exp(-pow(abs(fract(t*0.209-0.057*f)-0.13)*12.0,2.0));
            col+=light*(0.13+0.87*burst)*fxStar(tip,rd,0.008);
        }
    }
    let surface=fxPlane(ro,rd,vec3f(0,1,0),0.001);
    if surface<stop && surface>0 {
        let p=(ro+surface*rd).xz;
        for(var i=0;i<7;i++){
            let f=f32(i);
            let r=length(p-reedBase(f));
            let energy=0.81+0.37*sin(t*4.1-f);
            col+=jade*fxGlow(r-0.047,0.0024)*energy;
            col+=light*fxGlow(r-0.075,0.0015)*0.32;
        }
    }
    for (var k=0;k<74;k++){
        let f=f32(k);
        let age=fract(t*(0.48+0.29*hash21(vec2f(f,9)))+0.618*f);
        let slot=floor(7.0*hash21(vec2f(f,2.3)));
        let base=reedBase(slot)+fxPolar(f*2.71+age*3.4)*0.092;
        let tip=vec3f(base.x,age*shootHeight(slot,t),base.y);
        let offset=fxTrail(ro,rd,tip,tip-vec3f(0,0.057,0));
        if offset.z<stop {
            col+=mix(light,jade,offset.y)*fxGlow(offset.x,0.00155)*sin(age*3.14)*(1.0-offset.y);
        }
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let delta=0.26*(dpdx(rd)+dpdy(rd));
    return 0.5*(reeds(ro,normalize(rd+delta),t)+reeds(ro,normalize(rd-delta),t));
}
