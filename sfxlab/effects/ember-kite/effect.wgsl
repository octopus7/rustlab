// Local X and Y span the curved bamboo frame, Z faces out of the paper.
// Gravity acts on the trailing ribbons even as the kite banks.
fn bank(p:vec3f,time:f32) -> vec3f{
    let spin=fxRotate(0.34*sin(2.4*time))*p.xy;
    let pitch=fxRotate(-0.23+0.23*cos(1.9*time))*vec2f(spin.y,p.z);
    let yaw=fxRotate(0.63*sin(1.9*time))*vec2f(spin.x,pitch.y);
    return vec3f(yaw.x,pitch.x,yaw.y);
}

fn dye(i:f32)->vec3f {
    if i<0.5 {return vec3f(0.11,0.39,0.79);}
    if i<1.5 {return vec3f(0.98,0.188,0.038);}
    if i<2.5 {return vec3f(1.0,0.79,0.197);}
    if i<3.5 {return vec3f(0.96,0.919,0.811);}
    return vec3f(0.076,0.053,0.103);
}

fn trace(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let center=vec3f(0.069*sin(2.1*time),0.439+0.049*cos(2.42*time),0.037*sin(1.32*time));
    let v=ro-center;
    let ax=bank(vec3f(1,0,0),time);
    let ay=bank(vec3f(0,1,0),time);
    let az=bank(vec3f(0,0,1),time);
    let o=vec3f(dot(ax,v),dot(ay,v),dot(az,v));
    let d=vec3f(dot(ax,rd),dot(ay,rd),dot(az,rd));
    let fire=vec3f(1,0.224,0.009);
    let gilt=vec3f(1,0.676,0.12);
    var col=fxFloor(ro,rd,fire*0.17,0.32);
    var depth=10.0;
    let domain=boxRange(o,d,vec3f(-0.18,-0.204,-0.12),vec3f(0.18,0.204,0.045));
    var t=domain.x;
    for(var i=0;i<75 && t<domain.y;i++){
        let p=o+d*t;
        let r=length(p.xy);
        let paper=abs(p.z+p.x*p.x*1.98)-0.0016;
        let bounds=max(abs(p.x)-0.165,abs(p.y)-0.196);
        let dist=max(paper,max(bounds,0.062-r));
        if dist<0.0005 {
            depth=t;
            let grain=noise3(vec3f(p.xy*242.0,4.17));
            let frameDist=min(-bounds,r-0.062);
            let a=atan2(p.y,p.x);
            let ray=abs(abs(p.x*1.187)-abs(p.y))*0.645;
            let ribs=min(min(ray,abs(p.x)),abs(p.y+0.022));
            let stripe=abs(fract(15.0*r+0.36*sin(a*5.0))-0.5);
            let bottom=floor((p.x+0.165)/0.066);
            var dyeColor=mix(dye(bottom),vec3f(0.98,0.81,0.527),smoothstep(-0.086,-0.079,p.y));
            let half=p.x-0.037*sin(a*2.0+0.4);
            let cap=select(dye(0.0),dye(1.0),half>0.0);
            if r<0.121 {dyeColor=cap;}
            if p.y>0.122 {dyeColor=dye(4.0);}
            let waves=abs(p.y-0.152-0.017*sin(56.0*p.x));
            let emblem=abs(abs(p.x)-0.127)+abs(p.y-0.066);
            let decor=min(min(waves,abs(emblem-0.023)),min(abs(r-0.119),abs(r-0.067)));
            let outline=1.0-smoothstep(0.002,0.0043,decor);
            let weave=select(0.81,1.0,stripe>0.052 || r>0.12);
            let shade=0.78+0.21*grain+0.04*sin(211.0*p.y);
            col=dyeColor*weave*shade*(0.96-0.29*(1.0-smoothstep(0.0018,0.0034,ribs)));
            col=mix(col,gilt*1.14,outline);
            col+=fire*0.71*fxGlow(frameDist,0.0031);
            col+=gilt*0.41*exp(-abs(r-0.063)*34.0);
            break;
        }
        t+=dist*0.71;
    }
    for(var i=0;i<5;i++){
        let f=f32(i);
        let x=(f-2.0)*0.072;
        let origin=center+bank(vec3f(x,-0.188,-1.98*x*x),time);
        var prev=origin;
        var closestRibbon=vec4f(19.0,0.0,0.0,0.0);
        for(var j=1;j<=26;j++){
            let u=f32(j)/26.0;
            let phase=10.4*u-4.68*time+0.49*f;
            let length0=0.214+0.027*cos(3.14*f);
            let next=origin+vec3f(u*0.119*sin(phase*0.53)+u*x*0.27,-u*min(origin.y-0.014,length0),0.099*u*cos(phase));
            let closest=fxTrail(ro,rd,prev,next);
            let width=(0.0092+0.0047*cos(phase+1.7))*(1.0-0.54*u);
            let edge=closest.x-width;
            if edge<closestRibbon.x && closest.z<depth {
                closestRibbon=vec4f(edge,closest.z,u,phase);
            }
            prev=next;
        }
        if closestRibbon.x<0.0013 {
            let a=1.0-smoothstep(-0.0011,0.0013,closestRibbon.x);
            depth=closestRibbon.y;
            let border=smoothstep(-0.0028,0.0,closestRibbon.x);
            let flame=gilt*(0.32+0.26*sin(closestRibbon.w*2.6));
            col=mix(col,mix(dye(f),gilt,border)+flame*closestRibbon.z,a);
        }
    }
    for(var i=0;i<139;i++){
        let f=f32(i);
        let age=fract(f*0.61803+time*0.92);
        let lean=hash21(vec2f(f,1.6));
        let a=fxTau*lean+age*3.7;
        let spout=bank(vec3f(fxPolar(a)*0.061,0),time);
        let spray=fxPolar(a)*(0.099+0.17*hash21(vec2f(f,10.41)))*age;
        let h=center+spout+vec3f(spray.x,0.137*age-0.456*age*age,spray.y+0.104*age);
        let drop=fxTrail(ro,rd,h,h+vec3f(-0.005*sin(a),0.019*age,0.003*cos(a)));
        if drop.z<depth && drop.x<0.057 {
            let w=0.0011+0.0021*lean;
            col+=mix(gilt,fire,age)*fxGlow(drop.x,w)*(1.0-drop.y*0.74)*sin(age*3.14);
        }
    }
    var halo=1.0;
    for(var i=0;i<28;i++){
        let q=fxPolar(f32(i)*fxTau/28.0)*0.059;
        let point=vec3f(q,-1.98*q.x*q.x)-o;
        if dot(point,d)<depth+0.003 {halo=min(halo,fxRay(point,d));}
    }
    col+=fire*0.61*fxGlow(halo,0.0085);
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (trace(ro, normalize(rd + offset), time)
                + trace(ro, normalize(rd - offset), time));
}
