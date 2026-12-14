// The current runs between the physical tips. The folded local diamond
// gives each column a pair of brass lightning conductors on opposite sides.
fn post(p:vec3f,height:f32)->vec2f {
    let cell=fxFold(p.xz,5.0);
    let q=vec3f(cell.x-0.291,p.y,cell.y);
    let r=dot(abs(q.xz),vec2f(0.707));
    let h=height-0.07-q.y;
    let body=max(r-0.028-0.023*h,max(-h,q.y-height));
    let base=max(abs(q.y-0.035)-0.033,r-0.048+q.y*0.13);
    let bevel=max(max(r-0.037,abs(h-0.017)-0.012),-h);
    let collars=min(max(r-0.049,abs(q.y-0.074)-0.007),max(r-0.047,abs(q.y-0.028)-0.004));
    let conduit=max(length(vec2f(abs(q.x)-0.039-0.033*h,q.z))-0.004,max(-h,q.y-height));
    let cap=0.80*(r+0.37*abs(h+0.058)-0.021);
    var shape=vec2f(min(body,base),1);
    let metal=min(conduit,min(bevel,collars));
    if metal<shape.x {shape=vec2f(metal,2);}
    if cap<shape.x {shape=vec2f(cap,3);}
    return shape;
}

fn lattice(eye:vec3f,dir:vec3f,start:vec3f,end:vec3f,cutoff:f32,t:f32,seed:f32)->f32 {
    let v=end-start;
    let axis=normalize(cross(v,vec3f(0,1,0)));
    var wire=1.0;
    var a=start;
    for(var i=1;i<=19;i++) {
        let h=f32(i)/19.0;
        let amount=sin(h*3.141593);
        let w=vec2f(noise3(vec3f(f32(i),t*8.0,seed)),noise3(vec3f(seed,t*7.0,f32(i))))-0.5;
        let offset=axis*w.x+vec3f(0,w.y,0);
        let b=start+v*h+offset*amount*0.058;
        let segment=fxTrail(eye,dir,a,b);
        if segment.z<cutoff+0.005 {wire=min(wire,segment.x);}
        a=b;
    }
    return wire;
}

fn obeliskRay(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let phase=0.5+0.5*cos(time*2.4);
    let height=0.421+0.049*phase;
    let spin=fxRotate(0.41+time*0.13);
    let xz=spin*ro.xz;
    let uv=spin*rd.xz;
    let eye=vec3f(xz.x,ro.y,xz.y);
    let dir=vec3f(uv.x,rd.y,uv.y);
    let tint=vec3f(0.42,0.145,1.0);
    let crest=vec3f(0.09,0.77,1.0);
    var col=fxFloor(ro,rd,tint*0.22,0.36);
    let plane=fxPlane(eye,dir,vec3f(0,1,0),0);
    if plane>0 {
        let pos=(eye+plane*dir).xz;
        let r=length(pos);
        let q=fxFold(pos,5.0);
        let line=min(abs(q.x-0.0915),abs(r-0.291));
        let perimeter=min(abs(r-0.348),abs(r-0.354));
        let ticks=fxFold(fxRotate(-0.3*time)*pos,45.0);
        let tick=max(abs(ticks.y)-0.001,abs(ticks.x-0.329)-0.010);
        let hit=fxGlow(line,0.0016)*0.36+fxGlow(perimeter,0.002)*0.51+fxGlow(tick,0.0013)*0.22;
        col+=tint*hit+crest*fxGlow(length(q.xy-vec2f(0.29,0))-0.076,0.0021);
    }
    let span=boxRange(eye,dir,vec3f(-0.38,0,-0.38),vec3f(0.38,0.54,0.38));
    var t=span.x;
    var limit=12.0;
    for(var i=0;i<80 && t<span.y;i++){
        let p=eye+dir*t;
        let dist=post(p,height);
        if dist.x<0.0005 {
            limit=t;
            let e=vec2f(0.0006,-0.0006);
            let n=normalize(e.xyy*post(p+e.xyy,height).x+e.yyx*post(p+e.yyx,height).x
                  +e.yxy*post(p+e.yxy,height).x+e.xxx*post(p+e.xxx,height).x);
            let metal=select(vec3f(0.137,0.17,0.36),vec3f(1,0.57,0.13),dist.y>1.5);
            col=fxBrass(n,dir,metal)*(0.70+0.24*noise3(p*107.0))+vec3f(0.035,0.029,0.049);
            let local=fxFold(p.xz,5.0);
            let relief=abs(abs(fract(p.y*12.0+0.4*time)-0.5)*0.047-abs(local.y));
            if dist.y<1.5 && p.y>0.085 {col+=crest*fxGlow(relief,0.0017)*0.72;}
            if dist.y>2.5 {col=crest*(0.75+0.22*n.z+0.36*n.x)+vec3f(0.09,0.04,0.16);}
            col+=tint*0.36*exp(-8.0*abs(height-p.y));
            break;
        }
        t+=dist.x*0.89;
    }
    let apex=vec3f(0,height+0.159+0.035*phase,0);
    for(var j=0;j<5;j++){
        let f=f32(j);
        let pos=fxPolar(f*fxTau/5.0)*0.291;
        let next=fxRotate(fxTau/5.0)*pos;
        let a=vec3f(pos.x,height,pos.y);
        let b=vec3f(next.x,height,next.y);
        let high=fxTrail(eye,dir,a,b);
        if high.x<0.10 {
            let bolt=lattice(eye,dir,a,b,limit,time,f*2.1);
            col+=tint*fxGlow(bolt,0.0066)+vec3f(0.72,0.88,1.0)*fxGlow(bolt,0.0020);
        }
        let roof=fxTrail(eye,dir,a,apex);
        if roof.x<0.10 {
            let bolt=lattice(eye,dir,a,apex,limit,time,f*6.6+2.1);
            col+=crest*fxGlow(bolt,0.0032)*(0.31+0.69*smoothstep(0.22,0.56,phase-f*0.095));
        }
        if dot(a-eye,dir)<limit+0.031 {col+=crest*fxStar(a-eye,dir,0.005)*0.53;}
        let outward=normalize(vec3f(pos.x+next.x,0,pos.y+next.y));
        let section=fxPlane(eye-a,dir,outward,0.0);
        if section>0.0 && section<limit {
            let p=eye+section*dir;
            let v=dot((p-a).xz,b.xz-a.xz)/dot(b.xz-a.xz,b.xz-a.xz);
            if v>0.0 && v<1.0 && p.y>0.0 && p.y<height {
                let pillar=0.5+0.5*cos(v*fxTau*6.0+p.y*0.4);
                let wave=exp(-abs(fract(p.y/height+time*0.58)-0.5)*31.0);
                col+=tint*(0.03+0.18*pow(pillar,7.0))+crest*wave*0.23;
            }
        }
    }
    return col+vec3f(0.75,0.85,1.0)*fxStar(apex-eye,dir,0.010+0.006*phase);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let aa=0.233*(dpdx(rd)+dpdy(rd));
    return 0.5*(obeliskRay(ro,normalize(rd-aa),time)+obeliskRay(ro,normalize(rd+aa),time));
}
