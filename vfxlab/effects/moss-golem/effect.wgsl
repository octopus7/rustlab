// The stones are independent rigid pieces. A staggered separation moves
// them apart before their common heartbeat draws them together again.
fn stone(p:vec3f,ext:vec3f,bevel:f32) -> f32 {
    let q=abs(p)-ext;
    let plane=max(q.x,max(q.y,q.z));
    let edge=max(q.x+q.y,max(q.x+q.z,q.y+q.z));
    return max(plane,(edge+bevel)*0.7071)-0.003;
}
fn joinPiece(h:vec2f,d:f32,id:f32) -> vec2f {
    return select(h,vec2f(d,id),d<h.x);
}
fn breathe(t:f32) -> f32 {
    return pow(0.5+0.5*sin(2.6*t),3.0);
}
fn face(p:vec3f,t:f32) -> vec3f {
    let uv=fxRotate(0.44*sin(t*1.24))*(p.xz-vec2f(0,0.042));
    return vec3f(abs(uv.x),p.y-0.206-0.061*breathe(t),uv.y);
}
fn chest(p:vec3f,t:f32) -> vec3f {
    let uv=fxRotate(0.13*sin(2.18*t))*p.xz;
    return vec3f(uv.x,p.y-0.059-0.042*breathe(t),uv.y);
}
fn shape(p:vec3f,t:f32) -> vec2f {
    let q=vec3f(abs(p.x),p.y,p.z);
    let lift=breathe(t);
    let c=chest(p,t);
    let h=face(p,t);
    var hit=vec2f(stone(c,vec3f(0.154,0.097,0.102),0.052),1);
    let diamond=fxRotate(0.785398)*c.xy;
    hit=joinPiece(hit,stone(vec3f(diamond,c.z-0.105),vec3f(0.057,0.057,0.015),0.009),2);
    hit=joinPiece(hit,stone(h,vec3f(0.096,0.059,0.081),0.024),3);
    let socket=fxRotate(-0.14)*(h.xy-vec2f(0.043,0.003));
    hit=joinPiece(hit,fxBox(vec3f(socket,h.z-0.084),vec3f(0.019,0.012,0.004))-0.002,4);
    let crest=fxRod(h,vec3f(0.031,0.04,0.0),vec3f(0.048,0.104,0.0))-0.004;
    let leaf=fxRotate(-0.48)*(h.xy-vec2f(0.070,0.109));
    let sprout=length(vec3f(leaf.x*0.54,leaf.y,h.z))-0.015;
    hit=joinPiece(hit,min(crest,sprout),5);
    let hip=stone(p-vec3f(0,-0.092+lift*0.019,0),vec3f(0.097,0.039,0.074),0.026);
    let knee=stone(q-vec3f(0.084,-0.158,0),vec3f(0.053,0.037,0.061),0.019);
    let heel=stone(q-vec3f(0.094,-0.241,0.029),vec3f(0.072,0.054,0.099),0.032);
    hit=joinPiece(hit,min(hip,min(knee,heel)),6);
    let delay=sin(2.6*t+sign(p.x)*0.83);
    let shoulder=q-vec3f(0.217+0.046*lift,0.087+0.033*delay+0.044*lift,0);
    let upper=stone(vec3f(fxRotate(0.17)*shoulder.xy,shoulder.z),vec3f(0.074,0.086,0.104),0.038);
    hit=joinPiece(hit,upper,7);
    let arm=q-vec3f(0.257+0.048*lift,-0.111+0.066*delay,0.087+0.089*delay);
    let gauntlet=stone(vec3f(arm.x,fxRotate(0.67*delay)*arm.yz),vec3f(0.083,0.091,0.089),0.037);
    hit=joinPiece(hit,gauntlet,8);
    return hit;
}
fn surfaceNormal(p: vec3f, t: f32) -> vec3f {
    let e=vec2f(0.00047,-0.00047);
    return normalize(e.xyy*shape(p+e.xyy,t).x+e.yyx*shape(p+e.yyx,t).x+
        e.yxy*shape(p+e.yxy,t).x+e.xxx*shape(p+e.xxx,t).x);
}

fn scene(ro:vec3f,rd:vec3f,time:f32) -> vec3f {
    let a=fxRotate(0.24);
    let v=a*ro.xz;
    let w=a*rd.xz;
    let o=vec3f(v.x,ro.y-0.311,v.y);
    let d=vec3f(w.x,rd.y,w.y);
    let span=boxRange(o,d,vec3f(-0.439,-0.304,-0.26),vec3f(0.439,0.42,0.29));
    let green=vec3f(0.51,1.0,0.19);
    let pulse=breathe(time);
    var col=fxFloor(ro,rd,vec3f(0.12,0.23,0.055),0.42);
    var last=9.0;
    let floorT=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    if floorT>0.0 {
        let q=(ro+rd*floorT).xz;
        let r=length(q);
        let shaft=abs(sin(9.0*atan2(q.y,q.x)+1.94*noise3(vec3f(q*24.0,0.1))));
        let roots=fxGlow(shaft,0.054)*smoothstep(0.05,0.14,r)*(1.0-smoothstep(0.17,0.45,r));
        col*=0.32+0.68*smoothstep(0.095,0.23,r);
        col+=green*roots*(0.46+0.54*abs(sin(18.0*r-time*3.4)));
    }
    var t=span.x;
    for(var i=0;i<99 && t<span.y;i++){
        let p=o+d*t;
        let hit=shape(p,time);
        if hit.x<0.00045{
            let n=surfaceNormal(p,time);
            let slope=dot(n,normalize(vec3f(-0.46,0.73,0.52)));
            let light=0.39+0.58*max(0.0,slope);
            let ore=fbm3(p*44.0);
            let grain=noise3(193.0*p);
            let moss=smoothstep(0.66,1.10,0.63*n.y+ore+0.19*grain);
            let slate=vec3f(0.34,0.42,0.46)*(0.51+0.84*ore+0.26*grain);
            let grass=mix(vec3f(0.15,0.23,0.035),vec3f(0.47,0.75,0.13),grain);
            let occlusion=clamp(shape(p+n*0.039,time).x/0.039,0.0,1.0);
            let sun=clamp(shape(p+vec3f(-0.044,0.091,0.061),time).x/0.082,0.0,1.0);
            let ao=(0.39+0.61*smoothstep(-0.305,-0.197,p.y))*(0.41+0.59*occlusion)*(0.61+0.39*sun);
            col=mix(slate,grass,moss)*light*ao;
            let crack=fxGlow(abs(ore-0.50),0.019)*smoothstep(0.49,0.79,fbm3(11.0*p));
            col+=green*crack*(0.41+0.56*pulse);
            let glyph=vec3f(0.80,0.98,0.29);
            if hit.y==8.0 {
                let lag=sin(2.6*time+sign(p.x)*0.83);
                let q=vec3f(abs(p.x),p.yz)-vec3f(0.257+0.048*pulse,-0.111+0.066*lag,0.087+0.089*lag);
                let uv=fxRotate(0.67*lag)*q.yz;
                let sigil=abs(abs(q.x)+abs(uv.x)-0.043);
                if uv.y>0.085 {col+=glyph*(0.51*fxGlow(sigil,0.0024)+0.77*fxGlow(abs(q.x)+abs(uv.x),0.014));}
            }
            if hit.y==2.0 {
                let q=chest(p,time);
                let rune=abs(q.x)+abs(q.y);
                col=vec3f(0.08,0.18,0.07)+green*(fxGlow(rune-0.058,0.0042)+fxGlow(rune,0.026));
            } else if hit.y==4.0 {col=green*1.6;}
            else if hit.y==5.0 {col=grass*(1.0+0.45*n.y);}
            else if hit.y==3.0 {
                let h=face(p,time);
                col+=green*exp(-length(h-vec3f(0.043,0.003,0.084))*41.0)*0.67;
            }
            let edge=pow(1.0-clamp(-dot(n,d),0.0,1.0),3.0);
            col+=vec3f(0.22,0.38,0.39)*edge;
            last=t;
            break;
        }
        t+=hit.x*0.86;
    }
    let core=vec3f(0,0.059+0.042*pulse,0.121)-o;
    if dot(core,d)<last+0.067 {
        col+=green*(0.20+0.39*pulse)*fxGlow(fxRay(core,d),0.054);
    }
    for(var i=0;i<36;i++){
        let k=f32(i);
        let u=fract(0.37*time+k*0.618);
        let xz=fxPolar(k*3.4+u*1.9)*(0.171+0.15*hash21(vec2f(k,1.6)));
        let offset=vec3f(xz.x,-0.277+0.59*u,xz.y)-o;
        if dot(offset,d)<last {
            col+=green*fxStar(offset,d,0.0022)*sin(u*3.14159);
        }
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
