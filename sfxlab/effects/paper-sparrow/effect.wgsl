struct Facet {
    depth:f32,
    n:vec3f,
    uvw:vec3f,
    label:i32,
}

fn face(o:vec3f,d:vec3f,prev:Facet,a:vec3f,b:vec3f,c:vec3f,label:i32)->Facet {
    let edge=b-a;
    let other=c-a;
    let n=cross(edge,other);
    let den=dot(n,d);
    if abs(den)<1e-9 {return prev;}
    let dist=dot(n,a-o)/den;
    if dist<0.0 || dist>=prev.depth {return prev;}
    let v=o+d*dist-a;
    let u=dot(n,cross(v,other))/dot(n,n);
    let w=dot(n,cross(edge,v))/dot(n,n);
    if min(u,w)<0 || u+w>1 {return prev;}
    return Facet(dist,normalize(n)*-sign(den),vec3f(1.0-u-w,u,w),label);
}

fn foldedHalf(o:vec3f,d:vec3f,h:Facet,t:f32)->Facet {
    var piece=h;
    let chest=vec3f(0,-0.082,0.081);
    let rear=vec3f(0,-0.029,-0.179);
    let shoulder=vec3f(0.066,0.022,0.093);
    let hip=vec3f(0.052,0.011,-0.091);
    let ridge=vec3f(0,0.077,0.046);
    let back=vec3f(0,0.04,-0.092);
    piece=face(o,d,piece,chest,shoulder,hip,1);
    piece=face(o,d,piece,chest,hip,rear,1);
    piece=face(o,d,piece,rear,hip,back,2);
    piece=face(o,d,piece,hip,ridge,back,2);
    piece=face(o,d,piece,shoulder,ridge,hip,2);
    let brow=vec3f(0,0.151,0.163);
    let cheek=vec3f(0.059,0.092,0.171);
    let jaw=vec3f(0,0.036,0.195);
    let beak=vec3f(0,0.069,0.296);
    let lip=vec3f(0,0.101,0.221);
    piece=face(o,d,piece,cheek,shoulder,ridge,1);
    piece=face(o,d,piece,brow,cheek,ridge,2);
    piece=face(o,d,piece,chest,shoulder,cheek,1);
    piece=face(o,d,piece,chest,cheek,jaw,1);
    piece=face(o,d,piece,lip,brow,cheek,1);
    piece=face(o,d,piece,cheek,jaw,lip,1);
    piece=face(o,d,piece,cheek,lip,beak,3);
    piece=face(o,d,piece,jaw,cheek,beak,3);

    let bend=0.38+0.28*sin(t*3.41);
    let fan=0.053+0.042*bend;
    let tail=vec3f(fan,0.038+0.108*bend,-0.377);
    let tailEdge=vec3f(0,tail.y-0.043,-0.294);
    piece=face(o,d,piece,back,hip,tail,4);
    piece=face(o,d,piece,back,tailEdge,tail,2);
    piece=face(o,d,piece,hip,rear,tail,4);

    let phase=5.4*t+2.08;
    let angle=0.51+0.79*sin(phase)+0.19*sin(1.14*t);
    let fold=0.63*sin(phase-0.65)-0.24;
    let elbow=vec3f(0.052,0.021,0.115)+vec3f(fxPolar(angle)*0.179,-0.019);
    let mid=elbow+vec3f(0.003,-0.03,-0.157);
    let tip=elbow+vec3f(fxPolar(angle+fold)*0.178,-0.211);
    piece=face(o,d,piece,shoulder,elbow,hip,5);
    piece=face(o,d,piece,hip,elbow,mid,6);
    piece=face(o,d,piece,mid,elbow,tip,7);
    piece=face(o,d,piece,hip,mid,tip,8);
    return piece;
}

fn scene(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let phase=time*5.4+2.08;
    let rotate=fxRotate(-0.32+0.15*cos(1.8*time));
    let a=rotate*ro.xz;
    let b=rotate*rd.xz;
    let o=vec3f(a.x,ro.y-0.296-0.047*cos(phase),a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let m=vec3f(-1,1,1);
    var hit=foldedHalf(o,d,Facet(10,d,d,0),time);
    let left=foldedHalf(o*m,d*m,hit,time);
    if left.depth<hit.depth {
        hit=left;
        hit.n*=m;
    }
    var col=fxFloor(ro,rd,vec3f(0.19,0.064,0.044),0.29);
    let gold=vec3f(1.14,0.64,0.23);
    let ink=vec3f(0.89,0.044,0.086);
    let ivory=vec3f(1.02,0.948,0.81);
    let p=o+d*hit.depth;
    if hit.label>0 {
        let uv=hit.uvw;
        let shade=0.61+0.31*dot(hit.n,normalize(vec3f(-0.47,0.89,0.68)));
        let fiber=noise3(p*431.0)*0.127;
        let line=fxGlow(min(uv.x,min(uv.z,uv.y)),0.013);
        let point=vec3f(abs(p.x),p.yz);
        var paper=ivory;
        if hit.label==2 {paper=vec3f(0.78,0.158,0.109);}
        if hit.label==3 {paper=gold;}
        if hit.label==4 {paper=ink;}
        if hit.label>=5 {
            let sweep=select(uv.y,1.0-uv.x,hit.label>=7);
            let dist=length(uv.xy-vec2f(0.36,0.35));
            let disk=1.0-smoothstep(0.178,0.193,dist);
            let border=1.0-smoothstep(0.0,0.21,min(uv.x,uv.y));
            if hit.label==5 || hit.label==7 {
                paper=mix(ivory,ink,disk);
                paper+=gold*fxGlow(dist-0.235,0.012);
            } else {
                paper=mix(ink,ivory,0.26*border);
                paper+=gold*fxGlow(fract(4.0*sweep)-0.4,0.054)*smoothstep(0.12,0.79,uv.z);
            }
        }
        if distance(point,vec3f(0.049,0.099,0.178))<0.014 {
            paper=vec3f(0.028,0.013,0.037);
        }
        col=paper*(shade+fiber)+gold*line*0.42;
    }

    let root=vec3f(0,-0.033,-0.159);
    for(var j=0;j<38;j++) {
        let f=f32(j);
        let age=fract(0.62*time+f*0.61803);
        let spiral=fxPolar(1.7*f+3.26*age+time)*age;
        let c=root+vec3f(0.383*spiral.x,-0.173*age+0.084*spiral.y,-0.252*age);
        let u=normalize(vec3f(fxPolar(6.01*f+3.16*time),0.53));
        let v=normalize(cross(u,vec3f(0,0.77,0.33*cos(f+time))));
        let normal=cross(u,v);
        let k=fxPlane(o-c,d,normal,0);
        if k<=0 || k>hit.depth {continue;}
        let offset=o+d*k-c;
        let size=0.009+0.012*sin(f*3.41)*sin(f*3.41);
        let rect=max(abs(dot(u,offset))*1.91,abs(dot(v,offset)));
        let w=sin(3.14159*age);
        if rect<size {col=mix(col,mix(ink,ivory,fract(f*0.41)),w);}
        col+=gold*fxGlow(rect,size*0.47)*0.66*w;
    }
    var closest=vec2f(10,0);
    var tie=vec3f(0,-0.059,0.047);
    for(var j=1;j<=23;j++){
        let u=f32(j)/23.0;
        let end=vec3f(0.069*sin(4.23*time-7.46*u)*u,
            -0.058-0.133*sin(2.86*u)+0.051*u*cos(phase-6.17*u),0.047-0.492*u*u);
        let ribbon=fxTrail(o,d,tie,end);
        if ribbon.z<hit.depth {
            if ribbon.x<closest.x {
                closest=vec2f(ribbon.x,u-(1.0-ribbon.y)/23.0);
            }
        }
        tie=end;
    }
    let edge=0.008*(1.2+0.41*cos(22.7*closest.y-time*3.7));
    let strip=1.0-smoothstep(edge*0.77,edge,closest.x);
    let dash=fxGlow(fract(4.0*closest.y-0.73*time)-0.5,0.09);
    col=mix(col,ink*0.86+gold*(fxGlow(closest.x-0.8*edge,0.0019)+dash*0.24),strip);
    if dot(tie-o,d)<hit.depth {
        col+=gold*fxStar(tie-o,d,0.009);
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
