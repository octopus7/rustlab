// Two opposed vortices spiral about moving eyes inside a single sheet.
fn billow(p:vec3f,t:f32)->vec4f {
    let r=length(p.xy);
    if r>0.344 {return vec4f(0);}
    let half=2.0*smoothstep(-0.062,0.062,p.x)-1.0;
    let offset=p.xy-vec2f(0.147*half,0);
    let side=1.0-2.0*smoothstep(-0.056,0.056,p.y);
    let radius=length(offset);
    let a=atan2(offset.y,offset.x);
    let turn=fxRotate(22.0*radius-3.5*t);
    let shape=turn*offset;
    let twist=fxRotate(t*1.1-5.7*r)*p.xy;
    let flow=fbm3(vec3f(twist*24.0,p.z*16.0-t*2.2));
    let fiber=fbm3(vec3f(shape*27.0,p.z*8.0+t*1.12));
    let cloud=0.76*flow+0.84*fiber;
    let boundary=length(p.xy-vec2f(0.147*sign(p.x),0))+0.058*(cloud-0.8);
    let band=mix(side,half,1.0-smoothstep(0.105,0.146,boundary));
    let zone=mix(side,half,1.0-smoothstep(0.136,0.189,boundary));
    let wave=0.5+0.5*cos(4.0*a+49.0*radius-4.61*t+2.31*fiber)*smoothstep(0.0,0.056,radius);
    let height=0.024+0.056*cloud+0.045*wave;
    let edge=1.0-smoothstep(0.269,0.34,r+0.049*(cloud-0.73));
    let depth=1.0-smoothstep(0.0,height,abs(p.z-0.059*sin(t+radius*21.0)*band));
    let dye=0.54*zone+0.46*band;
    let density=depth*edge*(0.086+1.68*smoothstep(0.42,1.23,cloud+0.4*wave-0.26));
    let warm=vec3f(1.18,0.34,0.05);
    let cool=vec3f(0.026,0.73,0.61);
    let color=mix(cool,warm,smoothstep(-0.47,0.47,dye));
    let silver=vec3f(0.74,0.92,0.91)*smoothstep(0.89,1.39,cloud+0.23*wave);
    return vec4f(density*(color+silver),density);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let pivot=ro-vec3f(0,0.337,0);
    let turn=fxRotate(time*1.62+0.82);
    let lean=fxRotate(0.39+0.41*cos(1.47*time));
    let yaw=fxRotate(0.48*sin(time*1.21));
    let a=yaw*pivot.xz;
    let b=yaw*rd.xz;
    let u=lean*vec2f(pivot.y,a.y);
    let v=lean*vec2f(rd.y,b.y);
    let o=vec3f(turn*vec2f(a.x,u.x),u.y);
    let d=vec3f(turn*vec2f(b.x,v.x),v.y);
    let span=boxRange(o,d,vec3f(-0.344,-0.344,-0.224),vec3f(0.344,0.344,0.224));
    var col=fxFloor(ro,rd,vec3f(0.102,0.117,0.087),0.32);
    if span.x<span.y {
        let step=(span.y-span.x)/105.0;
        var mask=1.0;
        var lit=vec3f(0);
        for(var j=0;j<105;j++) {
            let p=o+d*(span.x+(f32(j)+0.5)*step);
            let sample=billow(p,time);
            lit+=sample.xyz*mask*step*8.7;
            mask*=exp(-sample.a*step*9.7);
        }
        col=col*mask+lit;
    }
    let amber=vec3f(1.0,0.62,0.124);
    let jade=vec3f(0.18,0.91,0.97);
    for(var i=0;i<2;i++) {
        let side=2.0*f32(i)-1.0;
        let eye=vec3f(side*0.147,0,0.023*sin(time*2.4)*side);
        let dye=select(amber,jade,i==1);
        col+=dye*fxStar(eye-o,d,0.0125)+vec3f(1)*fxStar(eye-o,d,0.006);
        for(var n=0;n<2;n++){
            let signum=f32(n)*2.0-1.0;
            var last=eye;
            var edge=1.0;
            var travel=0.0;
            for(var j=1;j<=52;j++){
                let h=f32(j)/52.0;
                let scale=0.146*h;
                let arc=vec2f(cos(10.1*h-time*3.3),sin(10.1*h-time*3.3))*scale;
                let p=eye+vec3f(arc,signum*0.076*sin(3.14159*h));
                let s=fxTrail(o,d,last,p);
                if s.x<edge {edge=s.x;travel=h+(s.y-1.0)/52.0;}
                last=p;
            }
            col+=dye*(1.0-travel)*fxGlow(edge,0.0023)*0.77;
        }
        var prior=vec3f(0,0,0);
        var distance=1.0;
        var along=0.0;
        for(var j=0;j<=42;j++){
            let h=f32(j)/42.0;
            let angle=h*4.46+time*0.76+side*1.571;
            let p=vec3f((0.345-0.029*h)*fxPolar(angle),0.086*sin(angle*2.0-time));
            if j>0 {
                let s=fxTrail(o,d,prior,p);
                if s.x<distance {distance=s.x;along=h+(s.y-1.0)/42.0;}
            } else {
                col+=dye*fxStar(p-o,d,0.0093);
            }
            prior=p;
        }
        col+=dye*(1.0-along)*fxGlow(distance,0.0034);
    }
    for(var j=0;j<76;j++) {
        let k=f32(j);
        let h=fract(time*0.79+hash21(vec2f(k,1.3)));
        let r=0.255+0.116*hash21(vec2f(0.64,k));
        let p=vec3f(fxPolar(k*2.41-time*2.77)*r,0.12*sin(h*4.1+k));
        let tone=mix(jade,amber,0.5+0.5*sin(k));
        col+=tone*sin(3.14159*h)*fxStar(p-o,d,0.00181);
    }
    return col;
}
