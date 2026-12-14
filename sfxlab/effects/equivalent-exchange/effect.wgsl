// Both forms carry exactly 64 motes. Each index has a fixed place in a cube
// and a fixed place on a spherical shell, regardless of the motion in between.
fn atom(i: i32, route: f32, t: f32) -> vec4f {
    let f=f32(i);
    let phase=0.5-0.5*cos(t*0.85);
    let delay=0.31*hash21(vec2f(43.7+f*7.01,8.0));
    let age=smoothstep(0.064+delay,0.627+delay,phase);
    let blend=select(age,1.0-age,route<0.0);
    let fade=sin(3.14159*blend);
    let coord=vec3f(f32(i%4),f32((i/4)%4),f32(i/16))-vec3f(1.5);
    let y=(f+0.5)/32.0-1.0;
    let u=fxPolar(2.39996*f)*sqrt(max(0.0,1.0-y*y));
    let sphere=vec3f(u.x,y,u.y)*0.13;
    let point=mix(coord*0.061,sphere,blend);
    let spin=fxRotate(1.03*t+route*fade*2.0);
    let v=spin*point.xz;
    let rot=vec3f(v.x,point.y,v.y);
    let spread=0.061*fade*vec3f(sin(f*2.491),sin(f*8.4),sin(f*4.73));
    let pos=vec3f(mix(-0.219,0.219,blend),0.32+route*fade*0.156,route*0.116*fade)
          +rot*(1.0-0.52*fade)+spread;
    return vec4f(pos,blend);
}

fn exchange(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let sun=vec3f(1.0,0.53,0.079);
    let moon=vec3f(0.29,0.63,1.0);
    var c=fxFloor(ro,rd,vec3f(0.07,0.056,0.085),0.44);
    let floorDepth=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    if floorDepth>0.0 {
        let q=(ro+rd*floorDepth).xz;
        let side=sign(q.x);
        let local=vec2f(abs(q.x)-0.219,q.y);
        let a=atan2(local.y,local.x);
        let r=length(local);
        let tri=fxFold(fxRotate(time*0.61)*local,3.0);
        let symbol=abs(tri.x-0.069);
        let ticks=abs(sin(a*19.0+time*3.4));
        let bead=max(abs(r-0.16)-0.009,ticks*0.021);
        let line=min(symbol,min(abs(r-0.149),abs(r-0.174)));
        let tint=select(sun,moon,side>0.0);
        c+=tint*(0.56*fxGlow(line,0.002)+0.54*fxGlow(bead,0.003)+0.21*exp(-76.0*r*r));
    }
    var nearest=6.0;
    var hot=vec3f(0);
    for(var j=0;j<2;j++) {
        let route=select(-1.0,1.0,j==0);
        for(var i=0;i<64;i++) {
            let mote=atom(i,route,time);
            let fade=sin(3.14159*mote.w);
            let color=mix(sun,moon,mote.w);
            let radius=(0.0265-0.005*mote.w)*(1.0-0.59*fade);
            let hit=fxBall(ro-mote.xyz,rd,radius);
            if hit.x<hit.y && hit.x<nearest {
                nearest=hit.x;
                let n=normalize(ro+rd*hit.x-mote.xyz);
                let edge=pow(clamp(1.0+dot(n,rd),0.0,1.0),2.0);
                let light=max(0.0,dot(n,normalize(vec3f(-0.56,0.71,0.57))));
                c=fxBrass(n,rd,color)*(0.51+light*0.19)+color*(0.21+edge*0.45+fade*0.39);
                c+=vec3f(1.0,0.92,0.84)*pow(light,21.0);
            }
            let delta=mote.xyz-ro;
            if fade>0.04 && fxRay(delta,rd)<0.22 {
                let old=atom(i,route,time-0.193);
                let h=fxTrail(ro,rd,mote.xyz,old.xyz);
                if h.z<nearest+0.12 {
                    hot+=color*fade*fxGlow(h.x,0.0056)*(1.0-h.y)*0.78;
                }
            }
        }
    }
    // Projection of the empty paths appears just before the matter arrives.
    let wave=pow(abs(sin(time*0.85)),2.0);
    for(var k=0;k<2;k++) {
        let s=select(-1.0,1.0,k==1);
        var a=vec3f(-0.219,0.32,0);
        for(var j=1;j<=32;j++){
            let u=f32(j)/32.0;
            let b=vec3f(0.438*u-0.219,0.32,0)+vec3f(0,0.156,0.116)*s*sin(u*3.14159);
            let line=fxTrail(ro,rd,a,b);
            let pulse=0.36+0.31*cos((u*s*7.0-time*1.32)*fxTau);
            if line.z<nearest {
                hot+=mix(sun,moon,u)*wave*pulse*fxGlow(line.x,0.00178);
            }
            a=b;
        }
    }
    return c+0.84*(vec3f(1.0)-exp(-hot));
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let shift=0.236*(dpdx(rd)+dpdy(rd));
    return 0.5*(exchange(ro,normalize(rd+shift),time)+exchange(ro,normalize(rd-shift),time));
}
