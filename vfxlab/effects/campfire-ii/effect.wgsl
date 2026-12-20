// The last cookfire. A pair of hazel forks and a spun-iron pot surround
// a deep bed of embers. All the wooden pieces use capped cylinders so
// their end grain follows the cut as the observer walks round the site.
struct Hit {
    t: f32,
    n: vec3f,
    tex: vec3f, // fibre direction, azimuth, cross-section radius
    kind: i32
}

fn branch(ro:vec3f, rd:vec3f, a:vec3f, b:vec3f, radius:f32, kind:i32, prev:Hit) -> Hit {
    let axis = normalize(b-a);
    let ortho = normalize(cross(axis, vec3f(0.119,0.165,1.0)));
    let delta = ro-a;
    let x = dot(rd,axis);
    let y = dot(delta,axis);
    let d = rd - x*axis;
    let f = delta - y*axis;
    let A = dot(d,d);
    let B = dot(f,d);
    let C = dot(f,f)-radius*radius;
    let disc = B*B-A*C;
    if (disc < 0.0) { return prev; }
    let len = length(b-a);
    let t0 = (-B-sqrt(disc))/max(1e-9,A);
    let t1 = (select(0.0,len,x<0.0)-y)/select(x,1e-8,abs(x)<1e-8);
    let t = max(t0,t1);
    if (t <= 0.0 || t >= prev.t) { return prev; }
    let height = y+t*x;
    let offset = f+d*t;
    if (height < -0.00001 || height > len+0.00001 || dot(offset,offset) > radius*radius+0.00001) { return prev; }
    let n = select(normalize(offset),-sign(x)*axis,t0<t1);
    let angle = atan2(dot(cross(axis,ortho),offset),dot(ortho,offset));
    return Hit(t,n,vec3f(height,angle*radius,select(1.1,length(offset)/radius,t0<t1)),kind);
}

fn sticks(ro:vec3f,rd:vec3f,first:Hit) -> Hit {
    var h = first;
    let pile=boxRange(ro,rd,vec3f(-0.32,0,-0.3),vec3f(0.34,0.28,0.31));
    if (pile.x<min(h.t,pile.y)) {
        h = branch(ro,rd,vec3f(-0.23,0.048,0.169),vec3f(0.21,0.048,-0.20),0.048,1,h);
        h = branch(ro,rd,vec3f(-0.24,0.051,-0.068),vec3f(0.22,0.051,0.167),0.051,1,h);
        h = branch(ro,rd,vec3f(0.264,0.051,0.078),vec3f(-0.125,0.165,-0.086),0.054,1,h);
        h = branch(ro,rd,vec3f(-0.042,0.041,0.252),vec3f(0.104,0.197,-0.098),0.045,1,h);
        h = branch(ro,rd,vec3f(-0.214,0.034,-0.113),vec3f(0.082,0.197,0.083),0.038,1,h);
        h = branch(ro,rd,vec3f(0.16,0.019,0.23),vec3f(0.208,0.169,-0.09),0.021,1,h);
    }
    // One pole leans towards the viewer, the other away.
    h = branch(ro,rd,vec3f(-0.375,-0.01,0.082),vec3f(-0.327,0.595,-0.09),0.019,2,h);
    h = branch(ro,rd,vec3f(-0.336,0.459,-0.053),vec3f(-0.32,0.597,0.018),0.014,2,h);
    h = branch(ro,rd,vec3f(-0.351,0.28,0.003),vec3f(-0.404,0.353,0.023),0.009,2,h);
    h = branch(ro,rd,vec3f(0.345,-0.009,-0.178),vec3f(0.311,0.539,-0.001),0.018,2,h);
    h = branch(ro,rd,vec3f(0.319,0.402,-0.04),vec3f(0.358,0.545,-0.118),0.014,2,h);
    h = branch(ro,rd,vec3f(0.326,0.287,-0.08),vec3f(0.372,0.351,-0.084),0.008,2,h);
    h = branch(ro,rd,vec3f(-0.398,0.528,-0.039),vec3f(0.395,0.483,-0.054),0.012,3,h);
    // Plaited lashing.
    for(var i=0; i<5; i++) {
        let a = vec3f(-0.346+0.008*f32(i),0.525-0.00045*f32(i),-0.041);
        let b = vec3f(0.311+0.008*f32(i),0.487-0.00045*f32(i),-0.053);
        h = branch(ro,rd,a,a+vec3f(0.0078,-0.0004,0),0.019+0.002*sin(f32(i)),4,h);
        h = branch(ro,rd,b,b+vec3f(0.0078,-0.0004,0),0.02+0.002*cos(f32(i)),4,h);
    }
    return h;
}

// The bowl, raised bands, bail, and hook form one distance field. A
// separate material on the inside makes the soup visible from above.
fn kettle(q:vec3f) -> vec2f {
    let p = vec3f(0.94*q.x+0.342*q.z,q.y,0.94*q.z-0.342*q.x);
    let r = length(p.xz);
    let wall = length(vec2f(r,p.y*1.17));
    let body = max(abs(wall-0.108)-0.005,p.y-0.054)*0.84;
    let rim = length(vec2f(r-0.092,p.y-0.054))-0.008;
    let foot = length(vec2f(r-0.058,p.y+0.079))-0.005;
    let bail = max(length(vec2f(length(p.xy-vec2f(0,0.028))-0.111,p.z))-0.0048,0.028-p.y);
    let lug = length(vec3f(abs(p.x)-0.106,p.y-0.029,p.z))-0.012;
    let hook = length(vec3f(p.x, max(abs(p.y-0.157)-0.025,0.0),p.z))-0.004;
    let iron = min(min(min(body,rim),foot),min(min(bail,lug),hook));
    let soup = max(wall-0.105,p.y-0.035)*0.83;
    return select(vec2f(iron,5),vec2f(soup,6),soup<iron);
}

const potOrigin = vec3f(-0.119,0.336,-0.044);
fn ironPot(ro:vec3f,rd:vec3f,prev:Hit) -> Hit {
    let span = boxRange(ro,rd,vec3f(-0.124,-0.11,-0.12),vec3f(0.124,0.19,0.12));
    var t = span.x;
    for(var i=0; i<56 && t<min(prev.t,span.y); i++) {
        let p = ro+rd*t;
        let sdf = kettle(p);
        if (sdf.x < 0.00025) {
            let e = vec2f(0.00065,-0.00065);
            let n = normalize(e.xyy*kettle(p+e.xyy).x + e.yyx*kettle(p+e.yyx).x
                + e.yxy*kettle(p+e.yxy).x + e.xxx*kettle(p+e.xxx).x);
            return Hit(t,n,p,i32(sdf.y));
        }
        t += sdf.x*0.96;
    }
    return prev;
}

// Ray against irregular bevelled chunks of basalt, each with its own tilt.
fn stones(ro:vec3f,rd:vec3f,prev:Hit) -> Hit {
    if (rd.y>=0.0 || (0.14-ro.y)/rd.y>=prev.t) { return prev; }
    var h = prev;
    for(var i=0; i<14; i++) {
        let id=f32(i);
        let a=id*2.39996+0.16;
        let angle=6.283185*id/14.0+0.049*sin(4.4*id);
        let c=vec2f(cos(angle),sin(angle))*(0.341+0.018*sin(6.79*id));
        let size=vec3f(0.073+0.021*sin(2.4*a),0.058+0.022*sin(a),0.078+0.019*cos(8.3*a));
        let local=ro-vec3f(c.x,0.023+0.012*cos(a),c.y);
        let v=local/size;
        let d=rd/size;
        let b=dot(v,d);
        let det=b*b-dot(d,d)*(dot(v,v)-1.0);
        if (det<0.0) { continue; }
        var t=(-b-sqrt(det))/dot(d,d);
        if (t>=h.t) { continue; }
        var normal=normalize(v+d*t);
        // Cleave the upper face and two exposed edges.
        for(var j=0; j<3; j++) {
            let rot=a+2.094*f32(j);
            let face=normalize(vec3f(cos(rot),select(0.49,2.7,j==0),sin(rot)));
            let outside=dot(face,v+d*t)-0.79;
            if(outside>0.0 && dot(face,d)<-0.001) {
                t -= outside/dot(face,d);
                normal=face;
            }
        }
        if(t>0.0 && t<h.t && length(v+d*t)<1.0008) {
            h=Hit(t,normalize(normal/size),vec3f(id,0,0),7);
        }
    }
    return h;
}

fn surface(ro:vec3f,rd:vec3f,h:Hit,energy:f32,time:f32) -> vec3f {
    if(h.t>12.0) { return studio(rd); }
    let p=ro+h.t*rd;
    let radius=length(p.xz);
    let light=vec3f(0.057,0.24,0.021)-p;
    let attenuation=0.062 / (0.035+dot(light,light));
    let fire=vec3f(1.0,0.372,0.077)*attenuation*energy;
    let blue=vec3f(0.113,0.164,0.239);
    let n=h.n;
    let key=max(dot(n,normalize(light)),0.0);
    let sky=max(dot(n,normalize(vec3f(-0.4,0.48,-0.76))),0.0);
    let metal=pow(max(dot(reflect(rd,n),normalize(light)),0.0),8.0);
    let rough=fbm3(p*69.0);
    let fine=noise3(p*293.0);
    if (h.kind==0) {
        let ring=1.0-smoothstep(0.188,0.285,radius+0.08*rough);
        let coal=fbm3(p*42.0);
        let live=smoothstep(0.28,0.76,coal+0.21*fine);
        let heat=vec3f(1.44,0.66*live*live,0.05)*live*energy;
        let rimShadow=1.0-0.92*exp(-278.0*(radius-0.33)*(radius-0.33));
        let shadow=0.7+0.3*sin(15.0*atan2(p.x,p.z)+1.0);
        let spill=exp(-3.9*radius*radius)*rimShadow*shadow;
        return studio(rd)+heat*ring+fire*spill*(0.22+0.86*rough+0.4*fine)*(1.0-0.67*ring);
    }
    if(h.kind==7) {
        let rock=0.11+0.79*rough+0.17*fine;
        let ao=0.22+0.78*smoothstep(0.0,0.057,p.y);
        return (vec3f(0.03,0.036,0.05)+blue*(0.3+sky)+fire*(2.0*key+0.35*metal+0.29))*rock*ao;
    }
    if(h.kind==6) {
        let ripple=fbm3(vec3f(h.tex.xz*58.0,time*3.2));
        return vec3f(0.65,0.24,0.021)*(0.32+ripple)+vec3f(0.7,0.58,0.2)*smoothstep(0.68,0.82,ripple);
    }
    if(h.kind==5) {
        let view=reflect(rd,n);
        let tint=0.68+0.43*rough+0.2*fine;
        let sheen=pow(max(0.0,dot(view,normalize(vec3f(-0.88,0.2,0.44)))),7.0);
        let edge=pow(max(0.0,dot(view,normalize(vec3f(0.44,0.3,-0.8)))),8.0);
        let fres=pow(clamp(1.0+dot(n,rd),0.0,1.0),3.5);
        let reflected=pow(max(dot(view,normalize(vec3f(0.99,-0.31,0.28))),0.0),8.0);
        let iron=tint*(vec3f(0.034,0.032,0.043)+fire*(0.23*key+0.78*metal+0.43*reflected)
            +blue*(sky+1.2*fres+1.85*sheen+1.55*edge));
        // Twin copper beads with a chased chevron between them.
        let y=h.tex.y-0.025;
        let angle=atan2(h.tex.x,h.tex.z);
        let border=abs(abs(y)-0.014);
        let ornament=abs(y-0.008*cos(angle*19.0));
        let inlay=1.0-smoothstep(0.0006,0.0023,min(border,ornament));
        let metalBand=max(inlay,1.0-smoothstep(0.003,0.007,abs(h.tex.y-0.054)));
        let copper=vec3f(0.88,0.46,0.14)*(0.32+0.27*sky+0.48*key+0.57*metal+0.58*sheen+0.4*fres);
        return mix(iron,copper*tint,metalBand);
    }
    let grain=fbm3(vec3f(h.tex.xy*vec2f(17,86),15.0));
    let fibres=0.25+0.96*grain+0.22*fine;
    let end=h.tex.z<1.0;
    let bark=select(0.72*fibres,1.0+0.18*sin(33.0*h.tex.z+5.0*rough),end);
    let night=vec3f(0.087,0.058,0.038)+blue*(0.29+sky);
    let wood=(night+fire*(0.27+1.72*key))*bark;
    if(h.kind==4) {return vec3f(0.146,0.072,0.023)+wood*(1.24+0.44*cos(h.tex.x*810.0));}
    if(h.kind!=1) {return wood;}
    let burning=1.0-smoothstep(0.079,0.289,radius+0.046*rough);
    let cracks=vec2f(h.tex.x*16.2,h.tex.y*49.0)+vec2f(grain*0.91,rough*0.58);
    let seams=abs(fract(cracks)-0.5);
    let lines=1.0-smoothstep(0.003,0.115,min(seams.x*1.8,seams.y));
    let split=select(lines,lines*smoothstep(0.32,0.88,h.tex.z)*0.7,end);
    let glow=burning*energy*(0.061+1.26*split+0.32*rough);
    return wood*(0.13+0.60*(1.0-burning))+vec3f(1.35,0.34*glow,0.012)*glow;
}

// Wind-sheared, upward advected turbulent flow. The same stream rises
// beyond the tip at lower density to carry a trail of smoke.
fn gas(p:vec3f,t:f32) -> vec4f {
    let y=max(p.y-0.073,0.0);
    let drift=vec2f(y*(0.285+0.15*sin(3.07*t-7.0*y)),0.081*y*sin(3.3*t-6.0*y));
    let a=p.xz-vec2f(0.036,-0.008)-drift;
    let q=vec3f(a.x*9.7,y*6.4-t*3.4,a.y*9.7);
    let curl=vec2f(noise3(q),noise3(q.yzx+vec3f(6.2,1.0,3.5)))-0.5;
    let w=a+curl*(0.11+y*0.24);
    let field=vec3f(w.x*14.2,y*9.9-t*4.95,w.y*14.2);
    let vort=fbm3(field+vec3f(0.0,3.7,0.8))-0.5;
    let r=length(w+vec2f(curl.y,-curl.x)*vort*0.25);
    let detail=noise3(field*3.4+vec3f(vort,0.9,5.5))-0.5;
    let heat=1.0-1.82*y-5.69*r+vort*1.51+0.25*detail;
    let root=smoothstep(0.029,0.111,p.y);
    let height=1.0-smoothstep(0.54,0.66,y);
    let glow=root*height*smoothstep(-0.086,0.105,heat);
    let yellow=smoothstep(-0.008,0.45,heat);
    let pale=smoothstep(0.30,0.86,heat);
    let smoke=(1.0-glow)*smoothstep(0.23,0.47,y)*(1.0-smoothstep(0.10,0.22,r))
        * (1.0-smoothstep(0.54,0.73,y))*smoothstep(-0.21,0.36,vort);
    let color=vec3f(2.38-0.90*yellow,0.144+1.31*yellow,0.016+0.75*pale);
    let density=glow*(7.6+18.2*yellow);
    var gasLight=vec4f(color*density+vec3f(0.32,0.266,0.24)*smoke*2.7,density+smoke*2.7);
    // Vapour from the hanging pot follows the wind and thins out as it cools.
    let z=p.y-potOrigin.y-0.036;
    if (z>0.0 && z<0.256 && p.x<0.028 && p.x> -0.236 && abs(p.z-potOrigin.z)<0.129) {
        let plume=vec3f((p.x-potOrigin.x-z*0.25)*19.0,z*12.0-t*2.03,(p.z-potOrigin.z)*19.0);
        let vapor=fbm3(plume+vec3f(8.12,0,9.47));
        let swaying=plume.xz + 0.68*vec2f(sin(1.63*plume.y),cos(1.91*plume.y)) + (vapor-0.5);
        let edge=1.0-smoothstep(0.07,1.36,length(swaying));
        let weight=smoothstep(0.0,0.027,z)*(1.0-smoothstep(0.042,0.252,z));
        let amount=8.9*weight*edge*smoothstep(0.20,0.77,vapor);
        gasLight+=vec4f(0.59,0.623,0.69,1.0)*amount;
    }
    return gasLight;
}

fn motes(ro:vec3f,rd:vec3f,limit:f32,time:f32) -> vec3f {
    var sparks=vec3f(0);
    for(var i=0;i<55;i++) {
        let id=f32(i);
        let cycle=time*(0.47+0.31*hash21(vec2f(id,9.1)))+id*0.618034;
        let u=fract(cycle);
        let seed=vec2f(id,floor(cycle));
        let a=hash21(seed+vec2f(0,21));
        let b=hash21(seed+vec2f(8,0));
        let theta=6.283*b+u*1.7+0.28*sin(13.0*u+9.1*a);
        let off=vec2f(cos(theta),sin(theta))*(0.082+0.081*a+0.127*u);
        let p=vec3f(off.x+0.03+0.194*u,0.121+(0.36+0.38*a)*u,off.y)-ro;
        let depth=dot(p,rd);
        let side=p-rd*depth;
        if(depth>limit || dot(side,side)>0.001) {continue;}
        let tail=vec3f(0.003-off.y*0.04,0.004+0.013*b,off.x*0.04);
        let proj=tail-dot(tail,rd)*rd;
        let f=clamp(dot(side,proj)/max(1e-8,dot(proj,proj)),0.0,1.0);
        let d=length(side-proj*f);
        let pixel=exp(-d*d/(0.0000015+0.0000023*a))+0.2*exp(-d*d*39000.0);
        let burn=smoothstep(0.0,0.20,u)*(1.0-smoothstep(0.52,1.0,u));
        sparks+=vec3f(1.9,0.62+0.46*a,0.11)*pixel*burn*(1.0-0.69*f);
    }
    return sparks;
}

fn effect(origin:vec3f,rd:vec3f,time:f32) -> vec3f {
    let ro=(origin-vec3f(0,0.3,0))*1.082+vec3f(0,0.3,0);
    let floorT=select(30.0,-ro.y/min(rd.y,-0.0001),rd.y<0.0);
    var h=Hit(floorT,vec3f(0,1,0),vec3f(0),0);
    h=sticks(ro,rd,h);
    h=ironPot(ro-potOrigin,rd,h);
    h=stones(ro,rd,h);
    let pulse=0.75+0.49*noise3(vec3f(time*7.7,4.5,1.7));
    let scene=surface(ro,rd,h,pulse,time);
    let span=boxRange(ro,rd,vec3f(-0.30,0.028,-0.319),vec3f(0.51,0.819,0.32));
    let width=min(h.t,span.y)-span.x;
    let count=clamp(ceil(width*148.0),1.0,128.0);
    var remain=1.0;
    var glow=vec3f(0);
    if (width>0.0) {
        let stepSize=width/count;
        for(var i=0; i<i32(count); i++) {
            let p=ro+rd*(span.x+(f32(i)+0.5)*stepSize);
            if (length(p.xz-vec2f(0.036+p.y*0.27,0))>0.35 && p.x>0.0) {continue;}
            let fog=gas(p,time);
            let visibility=exp(-fog.w*stepSize);
            glow+=fog.rgb*(remain*(1.0-visibility)/max(1e-6,fog.w));
            remain*=visibility;
            if(remain<0.005) {break;}
        }
    }
    let center=vec3f(0.094,0.262,0.01)-ro;
    let t=dot(center,rd);
    let delta=center-t*rd;
    let halo=exp(-dot(delta,delta)*17.8)*smoothstep(-0.35,0.18,h.t-t);
    let embers=motes(ro,rd,h.t,time);
    return glow+scene*remain+vec3f(0.271,0.074,0.009)*halo*pulse+embers*(0.43+0.57*remain);
}
