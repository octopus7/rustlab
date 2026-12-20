fn oval(p: vec3f, r: vec3f) -> f32 {
    let q=p/r;
    let l=length(q);
    return l*(l-1.0)/max(0.00001,length(q/r));
}

fn nearer(hit: vec2f, d: f32, material: f32) -> vec2f {
    return select(hit,vec2f(d,material),d<hit.x);
}

fn shape(p:vec3f,t:f32) -> vec2f {
    let q=vec3f(abs(p.x),p.y,p.z);
    let head=q-vec3f(0.0,0.064,0.028);
    var hit=vec2f(oval(p,vec3f(0.063,0.119,0.056)),1.0);
    hit=nearer(hit,oval(head,vec3f(0.093,0.072,0.076)),1.0);
    let ear=fxRotate(0.54)*(head.xy-vec2f(0.073,0.051));
    let point=length(vec2f(ear.x,head.z*1.7))-0.039+0.33*ear.y;
    hit=nearer(hit,max(point,abs(ear.y-0.053)-0.059),2);
    let eye=oval(head-vec3f(0.046,0.014,0.066),vec3f(0.019,0.011,0.012));
    hit=nearer(hit,eye,3);
    hit=nearer(hit,oval(head-vec3f(0,-0.015,0.077),vec3f(0.018,0.014,0.009)),4);
    let fang=length(vec2f(head.x-0.019,head.z-0.065))-0.008-0.31*(head.y+0.032);
    hit=nearer(hit,max(fang,abs(head.y+0.043)-0.016),5);
    let claw=fxRod(q,vec3f(0.028,-0.085,0),vec3f(0.051,-0.151,-0.014))-0.006;
    hit=nearer(hit,claw,4);
    let hook=fxRod(q,vec3f(0.051,-0.151,-0.014),vec3f(0.058,-0.146,0.004))-0.0042;
    hit=nearer(hit,hook,5);
    let jewel=dot(abs(p-vec3f(0,-0.026,0.057)),vec3f(1,0.68,1.2))-0.025;
    hit=nearer(hit,jewel*0.53,6);
    return hit;
}
fn surfaceNormal(p: vec3f, t: f32) -> vec3f {
    let e=vec2f(0.00047,-0.00047);
    return normalize(e.xyy*shape(p+e.xyy,t).x+e.yyx*shape(p+e.yyx,t).x+
        e.yxy*shape(p+e.yxy,t).x+e.xxx*shape(p+e.xxx,t).x);
}

fn rib(i:i32,phase:f32) -> vec3f {
    let f=f32(i);
    let origin=vec3f(0.052,0.038,0);
    let points=array<vec3f,7>(vec3f(0.356,0.129,0.008),vec3f(0.337,0.054,-0.053),
        vec3f(0.299,-0.037,-0.087),vec3f(0.219,-0.107,-0.113),vec3f(0.135,-0.164,-0.088),
        vec3f(0.058,-0.112,-0.018),vec3f(0.0,0.0,0.0));
    if i==6 {return origin;}
    let v=points[i];
    let bend=0.21*sin(phase-0.63*f);
    let xy=fxRotate(0.75*sin(phase-0.47)+bend)*v.xy;
    return vec3f(xy,v.z+0.028*cos(phase+f*0.52))+origin;
}

fn wing(o:vec3f,d:vec3f,t:f32,front:vec4f) -> vec4f {
    let phase=6.4*t;
    let start=vec3f(0.052,0.038,0);
    let elbow=start+vec3f(fxRotate(0.49*sin(phase))*vec2f(0.145,0.124),0.05);
    var hit=front;
    let silk=vec3f(0.59,0.048,0.74);
    let edge=vec3f(1.0,0.41,0.92);
    for(var i=0;i<6;i++){
        let x=rib(i,phase)-elbow;
        let y=rib(i+1,phase)-elbow;
        let n=cross(x,y);
        let denom=dot(n,d);
        if abs(denom)<0.000001 {continue;}
        let depth=dot(n,elbow-o)/denom;
        if depth<0 || depth>hit.w {continue;}
        let v=o+d*depth-elbow;
        let uu=dot(n,cross(v,y))/dot(n,n);
        let vv=dot(n,cross(x,v))/dot(n,n);
        let sweep=uu+vv;
        let ratio=vv/max(0.0001,sweep);
        let scallop=1.0-0.15*sin(3.141593*ratio);
        if min(uu,vv)<0 || sweep>scallop {continue;}
        let sparkle=pow(0.5+0.5*sin(31.0*ratio+12.0*sweep+t),6.0);
        let glow=fxGlow(min(uu,vv),0.018)+0.88*fxGlow(sweep-scallop,0.012);
        let reflectivity=abs(dot(normalize(n),normalize(vec3f(-0.34,0.62,0.79))));
        let c=silk*(0.29+0.29*reflectivity+0.18*sparkle)+edge*glow*0.67;
        hit=vec4f(c,depth);
    }
    let leading=fxTrail(o,d,start,elbow);
    let outer=fxTrail(o,d,elbow,rib(0,phase));
    let bone=select(leading,outer,outer.x<leading.x);
    if bone.z<hit.w+0.028 && bone.x<0.009 {
        hit=vec4f(silk*0.37+edge*fxGlow(bone.x,0.0027),bone.z);
    }
    return hit;
}

fn scene(ro:vec3f,rd:vec3f,time:f32) -> vec3f {
    let rotate=fxRotate(-0.45+0.35*cos(1.44*time));
    let eye=ro-fxCenter-vec3f(0.03,0.032*cos(6.4*time),-0.065);
    let a=rotate*eye.xz;
    let b=rotate*rd.xz;
    let o=vec3f(a.x,eye.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    var hit=vec4f(fxFloor(ro,rd,vec3f(0.083,0.028,0.16),0.27),9);
    let span=boxRange(o,d,vec3f(-0.184,-0.164,-0.107),vec3f(0.184,0.251,0.135));
    var t=span.x;
    for(var i=0;i<77 && t<span.y;i++){
        let p=o+d*t;
        let surface=shape(p,time);
        if surface.x<0.00042 {
            let n=surfaceNormal(p,time);
            let q=vec3f(abs(p.x),p.y,p.z);
            let edge=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let light=0.56+0.48*max(0.0,dot(n,normalize(vec3f(-0.67,0.58,0.47))));
            var c=vec3f(0.22,0.13,0.36)*light*(0.84+0.27*noise3(p*219.0));
            if surface.y==2.0 {
                let ear=fxRotate(0.54)*(q.xy-vec2f(0.073,0.115));
                if p.z>0.029 && abs(ear.x)<0.027-0.28*ear.y && ear.y>0.013 {
                    c=vec3f(0.81,0.14,0.39)*light;
                }
            } else if surface.y==3.0 {c=vec3f(0.15,0.98,0.87)*1.4;}
            else if surface.y==4.0 {c=vec3f(0.81,0.29,0.47)*light;}
            else if surface.y==6.0 {c=vec3f(0.065,0.89,0.84)*(0.95+0.53*n.y);}
            else if surface.y==5.0 {c=vec3f(1.0,0.98,0.92)*light;}
            if surface.y==3.0 && abs(q.x-0.05)<0.003 {c=vec3f(0.03,0.039,0.07);}
            hit=vec4f(c+vec3f(0.51,0.32,0.69)*edge,t);
            break;
        }
        t+=surface.x*0.83;
    }
    hit=wing(o,d,time,hit);
    hit=wing(o*vec3f(-1,1,1),d*vec3f(-1,1,1),time,hit);
    var col=hit.rgb;
    let jewel=vec3f(0,-0.026,0.066);
    if dot(jewel-o,d)<hit.w+0.025 {
        col+=vec3f(0.1,0.77,0.73)*fxStar(jewel-o,d,0.008)*(0.59+0.31*cos(4.0*time));
    }
    let normal=normalize(vec3f(0,-0.47,1));
    let source=vec3f(0,0.028,0.102);
    for(var j=0;j<4;j++){
        let age=fract(0.74*time+f32(j)*0.25);
        let center=source+normal*age*0.363;
        let depth=fxPlane(o-center,d,normal,0);
        if depth<0.0 || depth>hit.w {continue;}
        let p=o+d*depth-center;
        let ring=0.026+age*0.181;
        let line=fxGlow(length(p)-ring,0.0037);
        let pulse=0.57+0.39*sin(9.0*atan2(p.x,p.y)+9.2*time);
        col+=vec3f(0.18,0.97,0.87)*(line+0.37*fxGlow(length(p)-ring+0.013,0.0017)*pulse)*(1.0-age);
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
