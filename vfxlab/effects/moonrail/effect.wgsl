fn road(a:f32)->f32 { return 0.215+0.064*sin(2.0*a-0.78); }
fn trainAngle(t:f32)->f32 { return t*0.86-0.471; }

fn modelRail(p:vec3f,t:f32)->vec2f {
    let a=atan2(p.z,p.x);
    let r=length(p.xz);
    let base=road(a);
    let rail=length(vec2f(abs(r-0.322)-0.033,p.y-base))-0.0053;
    let tie=fxFold(p.xz,48.0);
    let sleeper=fxBox(vec3f(tie.x-0.322,p.y-base+0.011,tie.y),vec3f(0.053,0.005,0.006));
    let pier=fxFold(p.xz,8.0);
    let pole=max(length(pier.xy-vec2f(0.322,0))-0.011,abs(p.y-base*0.5)-base*0.5);
    let collar=max(length(pier.xy-vec2f(0.322,0))-0.024,abs(p.y-base+0.036)-0.009);
    var h=select(vec2f(rail,3),vec2f(min(pole,sleeper),1),min(pole,sleeper)<rail);
    if collar<h.x {h=vec2f(collar,2);}
    let lead=trainAngle(t);
    // Check neighbouring cars at the tangent discontinuities. The bounding
    // sphere avoids world-space wedges clipping the high outside corners.
    for(var j=0;j<4;j++){
        let car=f32(j);
        let theta=lead-car*0.635;
        let center=fxPolar(theta)*0.319;
        let carDist=length(p-vec3f(center.x,road(theta)+0.084,center.y))-0.174;
        if carDist>h.x {continue;}
        let local=fxRotate(-theta)*p.xz;
        let tangent=atan(0.128*cos(2.0*theta-0.78)/0.322);
        let q=vec3f(local.x-0.319,fxRotate(tangent)*vec2f(p.y-road(theta),local.y));
        let axle=vec3f(abs(q.x)-0.036,q.y-0.027,abs(q.z)-0.046);
        let wheel=max(abs(axle.x)-0.006,length(axle.yz)-0.022);
        let hub=max(abs(axle.x)-0.009,length(axle.yz)-0.009);
        let carriage=fxBox(q-vec3f(0,0.054,0),vec3f(0.049,0.017,0.077))-0.003;
        let coupling=fxBox(q-vec3f(0,0.045,0),vec3f(0.013,0.008,0.104));
        let width=select(0.066,0.028,car==0);
        let shift=select(0.0,-0.038,car==0);
        let cabin=fxBox(q-vec3f(0,0.104,shift),vec3f(0.041,0.037,width));
        let lid=fxBox(q-vec3f(0,0.145,shift),vec3f(0.046,0.004,width+0.003))-0.007;
        let pane=vec3f(q.x, q.y-0.109,abs(q.z-shift)-width*0.50);
        let window=fxBox(pane,vec3f(0.043,0.021,width*0.36));
        let frame=min(min(carriage,coupling),min(cabin,wheel));
        let footboard=fxBox(q-vec3f(0,0.054,0),vec3f(0.054,0.003,0.077));
        let copper=min(min(hub,lid),footboard);
        if frame<h.x {h=vec2f(frame,1);}
        if copper<h.x {h=vec2f(copper,2);}
        if window<h.x {h=vec2f(window,4);}
        if car==0 {
            let boiler=max(length(vec2f(q.x,q.y-0.087))-0.035,abs(q.z-0.038)-0.044);
            let stack=length(q.xz-vec2f(0,0.053));
            let chimney=max(stack-0.017,abs(q.y-0.141)-0.031);
            let lip=max(stack-0.024,abs(q.y-0.169)-0.006);
            let lamp=length(q-vec3f(0,0.087,0.082))-0.016;
            if min(boiler,chimney)<h.x {h=vec2f(min(boiler,chimney),1);}
            if lip<h.x {h=vec2f(lip,2);}
            if lamp<h.x {h=vec2f(lamp,4);}
        }
    }
    return h;
}

fn shade(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let light=vec3f(0.18,0.67,1);
    let gold=vec3f(1.0,0.53,0.16);
    let o=ro-vec3f(0,0.048,0);
    let d=rd;
    let span=boxRange(o,d,vec3f(-0.39,0,-0.39),vec3f(0.39,0.49,0.39));
    var depth=span.x;
    var limit=8.0;
    var col=fxFloor(ro,rd,light*0.16,0.40);
    let floorT=fxPlane(o,d,vec3f(0,1,0),0.0);
    if floorT>0 {
        let p=o+d*floorT;
        let ring=length(p.xz);
        let mist=fbm3(p*13.0+vec3f(t*0.43,0.56*t,0.16));
        col+=vec3f(0.32,0.39,0.80)*mist*mist*(1.0-smoothstep(0.32,0.49,ring));
        col+=light*0.49*fxGlow(ring-0.322,0.009);
    }
    for(var i=0;i<139 && depth<span.y;i++) {
        let p=o+d*depth;
        let hit=modelRail(p,t);
        if hit.x<0.00044 {
            let e=vec2f(0.00072,-0.00072);
            let n=normalize(e.xyy*modelRail(p+e.xyy,t).x+e.yxy*modelRail(p+e.yxy,t).x
                    +e.yyx*modelRail(p+e.yyx,t).x+e.xxx*modelRail(p+e.xxx,t).x);
            let tint=select(vec3f(0.20,0.19,0.39),gold,hit.y==2);
            col=fxBrass(n,d,tint);
            if hit.y==3 {col=light*(0.74+0.34*abs(dot(n,d)));}
            if hit.y==4 {col=vec3f(1.0,0.69,0.22)*1.31;}
            col*=0.77+0.23*max(0.0,n.y)+0.13*noise3(p*215.0);
            limit=depth;
            break;
        }
        depth+=hit.x*0.63;
    }
    // Ejected steam retains the train's position at emission, then rises.
    for(var i=0;i<14;i++) {
        let age=fract(0.88*t+f32(i)/14.0);
        let angle=trainAngle(t-age*0.87);
        let q=fxRotate(angle)*vec2f(0.319,0.053);
        let pos=vec3f(q.x+0.009*sin(23*age),road(angle)+0.151+age*0.26,q.y+0.014*sin(16*age));
        let eye=pos-o;
        if dot(eye,d)<limit {
            let r=fxRay(eye,d)/(0.019+age*0.044);
            let puff=exp(-r*r*1.46)*smoothstep(0.0,0.069,age)*(1.0-age)*(0.61+0.33*cos(f32(i)*3.14159));
            col+=mix(vec3f(0.94,0.83,1.0),light,age)*puff;
        }
    }
    let leading=trainAngle(t);
    let q=fxRotate(leading)*vec2f(0.319,0.084);
    let y=road(leading)+0.087+0.033*cos(2.0*leading-0.78);
    let head=vec3f(q.x,y,q.y)-o;
    let facing=clamp(dot(rd.xz,vec2f(sin(leading),-cos(leading))),0.0,1.0);
    if dot(head,d)<limit+0.032 {col+=gold*fxStar(head,d,0.015)*(0.41+0.98*facing);}
    for(var k=0;k<36;k++){
        let phase=fract(0.46*t+f32(k)*0.618);
        let a=leading-1.95-phase*1.95;
        let r=0.322+0.043*sin(f32(k)*3.8);
        let pos=fxPolar(a)*r;
        let dotPos=vec3f(pos.x,road(a)+0.014+0.19*phase*hash21(vec2f(f32(k),2)),pos.y)-o;
        if dot(dotPos,d)<limit {col+=gold*fxStar(dotPos,d,0.0027)*(1.0-phase);}
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
