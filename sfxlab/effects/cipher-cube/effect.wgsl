// Each layer opens independently and turns on a common axle. Rounding
// to the nearest cell is valid even as the spacing increases.
fn layerAngle(row:f32,t:f32)->f32 {
    return (1.0-2.0*abs(row))*1.16*sin(1.8*t+row*1.44);
}

fn puzzle(p:vec3f, t:f32) -> vec3f {
    let gap=0.019*(1.0+sin(1.9*t+3.25));
    let row=clamp(round(p.y/(0.151+gap)),-1.0,1.0);
    let y=p.y-row*(0.151+gap);
    let q=fxRotate(layerAngle(row,t))*p.xz;
    let pitch=0.151+gap*0.71;
    let cell=clamp(round(q/pitch),vec2f(-1),vec2f(1));
    let u=vec3f(q.x-cell.x*pitch,y,q.y-cell.y*pitch);
    // Limit travel at the interfaces between adjacent moving layers.
    let ds=fxBox(u,vec3f(0.060))-0.010;
    let next=0.5*(0.151+gap)-abs(y);
    var d=ds;
    if (abs(row)<0.50 || row*y<0) { d=min(ds,max(0.003,next)); }
    return vec3f(d,row,ds);
}

fn engraving(uv:vec2f, glyph:f32) -> f32 {
    let q=abs(uv);
    let angle=fxRotate(0.785398)*uv;
    let outer=abs(max(q.x,q.y)-0.052);
    let knot=abs(length(q)-0.027);
    let crosshair=min(abs(q.x-0.005)+max(0.0,q.y-0.039),abs(q.y-0.005)+max(0.0,q.x-0.039));
    let points=length(q-vec2f(0.039));
    let star=abs(max(abs(angle.x),abs(angle.y))-0.023);
    let signet=select(knot,star,glyph>0.5);
    return min(min(min(outer,signet),crosshair),points);
}

fn shade(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let turn=fxRotate(0.41*t+0.17);
    let tilt=fxRotate(-0.39+0.17*sin(0.98*t));
    let base=(ro-fxCenter-vec3f(0,0.027*cos(1.69*t),0))*1.041;
    let u=turn*base.xz;
    let v=turn*rd.xz;
    let o=vec3f(tilt*vec2f(u.x,base.y),u.y);
    let d=vec3f(tilt*vec2f(v.x,rd.y),v.y);
    let reach=fxBall(o,d,0.473);
    var dist=reach.x;
    var glow=0.0;
    let jade=vec3f(0.14,1.0,0.59);
    var col=fxFloor(ro,rd,jade*0.105,0.37);
    for(var i=0;i<124 && dist<reach.y;i++) {
        let p=o+d*dist;
        let hit=puzzle(p,t);
        if hit.z<0.00047 {
            let row=hit.y;
            let z=layerAngle(row,t);
            let q=fxRotate(z)*p.xz;
            let gap=0.019*(1.0+sin(1.9*t+3.25));
            let pitch=0.151+gap*0.71;
            let cell=clamp(round(q/pitch),vec2f(-1),vec2f(1));
            let offset=q-cell*pitch;
            let here=vec3f(offset.x,p.y-row*(0.151+gap),offset.y);
            let m=normalize((here-clamp(here,vec3f(-0.060),vec3f(0.060))));
            let dir=fxRotate(-z)*m.xz;
            let n=vec3f(dir.x,m.y,dir.y);
            let nAbs=abs(m);
            let coordinates=select(select(here.xy,here.yz,nAbs.x>nAbs.z),here.zx,nAbs.y>max(nAbs.x,nAbs.z));
            let glyph=fract(0.5*(abs(row)+abs(cell.x)+abs(cell.y))+0.25);
            let design=engraving(coordinates,glyph);
            let edge=max(max(nAbs.x,nAbs.y),nAbs.z);
            let tint=select(vec3f(0.064,0.192,0.207),vec3f(0.91,0.91,0.79),glyph>0.5);
            let key=0.34+0.56*max(dot(n,normalize(vec3f(-0.72,0.91,0.44))),0.0);
            col=tint*key+fxBrass(n,d,tint)*0.29;
            if edge<0.986 {col=fxBrass(n,d,vec3f(0.92,0.62,0.29));}
            let interior=1.0-smoothstep(0.157,0.227,length(p));
            col=mix(col,jade*1.12,interior);
            if edge>0.973 {
                let tone=select(jade,vec3f(0.031,0.24,0.16),glyph>0.50);
                col=mix(col,tone,1.0-smoothstep(0.0011,0.0027,design));
                let sweep=0.53+0.47*sin(t*3.24+row*2.1+cell.x+cell.y);
                col+=jade*fxGlow(design,0.0014)*sweep*0.52;
            }
            break;
        }
        let step=hit.x*0.96;
        glow+=exp(-12.0*length(p))*step;
        dist+=step;
    }
    col+=jade*glow*5.4;
    // Projection dots pass through the opened channels.
    for(var i=0;i<24;i++) {
        let f=f32(i);
        let age=fract(f*0.618034+0.43*t);
        let q=fxPolar(f*2.73+t*0.94)*(0.19+age*0.167);
        let delta=vec3f(q.x,-0.28+0.61*age,q.y)-o;
        if dot(delta,d)<dist || reach.x>reach.y {col+=jade*fxStar(delta,d,0.0035)*sin(age*3.14159);}
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
