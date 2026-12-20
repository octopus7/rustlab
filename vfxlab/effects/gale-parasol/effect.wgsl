const gold=vec3f(0.99,0.61,0.18);
const coral=vec3f(0.89,0.136,0.127);
const jade=vec3f(0.027,0.73,0.68);

fn parasol(p:vec3f)->vec2f {
    let r=length(p.xz);
    let q=fxFold(p.xz,14.0);
    let h=p.y-(0.183-0.25*r-0.73*r*r)+0.064*abs(q.y);
    let hem=r-0.299+0.41*abs(q.y);
    let silk=max(abs(h)-0.0022,hem)*0.82;
    let rim=length(vec2f(h,hem))-0.0047;
    let rib=max(length(vec2f(q.y,h))-0.003,hem);
    let knot=length(vec3f(q.x-0.299,p.y-0.042,q.y))-0.0082;
    let hub=length(vec2f(r-0.022,p.y-0.173))-0.012;
    let rod=max(r-0.008,abs(p.y+0.037)-0.248);
    let crown=length(vec2f(r,p.y-0.215))-0.019;
    let strut=fxRod(vec3f(q.x,p.y,q.y),vec3f(0,0.009,0),vec3f(0.147,0.13,0))-0.0041;
    let grip=max(r-0.016,abs(p.y+0.184)-0.065);
    let handle=length(vec2f(length(p.xy-vec2f(0.044,-0.25))-0.044,p.z))-0.011;
    var brass=min(min(rim,rib),min(knot,hub));
    brass=min(brass,min(min(rod,crown),min(strut,handle)));
    var hit=vec2f(brass,1);
    if silk<hit.x {hit=vec2f(silk,2);}
    if grip<hit.x {hit=vec2f(grip,3);}
    return hit;
}

fn parasolRay(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let yaw=fxRotate(t*1.64);
    let tilt=fxRotate(-0.31+0.21*sin(2.71*t));
    let pitch=fxRotate(-0.312-0.22*cos(t*1.54));
    let a=tilt*vec2f(ro.x,ro.y-0.358-0.034*cos(t*2.39));
    let b=tilt*rd.xy;
    let c=pitch*vec2f(a.y,ro.z);
    let e=pitch*vec2f(b.y,rd.z);
    let v=yaw*vec2f(a.x,c.y);
    let w=yaw*vec2f(b.x,e.y);
    let o=vec3f(v.x,c.x,v.y);
    let d=vec3f(w.x,e.x,w.y);
    let span=boxRange(o,d,vec3f(-0.311,-0.315,-0.311),vec3f(0.311,0.243,0.311));
    var col=fxFloor(ro,rd,vec3f(0.047,0.15,0.121),0.29);
    var z=span.x;
    var depth=9.0;
    for(var j=0;j<137 && z<span.y;j++) {
        let p=o+d*z;
        let s=parasol(p);
        if s.x<0.00042 {
            let k=vec2f(0.00045,-0.00045);
            let n=normalize(k.xyy*parasol(p+k.xyy).x+k.yyx*parasol(p+k.yyx).x
                           +k.yxy*parasol(p+k.yxy).x+k.xxx*parasol(p+k.xxx).x);
            col=fxBrass(n,d,gold)+gold*0.23;
            if s.y==2.0 {
                let q=fxFold(p.xz,14.0);
                let radius=length(p.xz);
                let fold=radius+0.41*abs(q.y);
                let field=mix(coral,jade,0.5+0.5*cos(q.z*3.14159));
                let ring=min(abs(fold-0.274),abs(fold-0.221));
                let dyad=abs(abs(q.y)+0.53*abs(q.x-0.157)-0.028);
                let motif=abs(abs(q.y)+abs(q.x-0.241)-0.014);
                let fine=min(min(ring,dyad),motif);
                let paint=mix(field,gold*1.1,1.0-smoothstep(0.001,0.0037,fine));
                let fabric=0.91+0.19*noise3(p*171.0);
                col=paint*fabric*(0.63+0.31*n.y)+fxBrass(n,d,paint)*0.23;
            }
            if s.y==3.0 {col=mix(coral,gold,0.51+0.49*cos(p.y*341.0));}
            depth=z;
            break;
        }
        z+=s.x*0.63;
    }
    for(var j=0;j<14;j++){
        let k=f32(j);
        let angle=k*fxTau/14.0;
        let root=vec3f(cos(angle)*0.299,0.042,sin(angle)*0.299);
        let dye=select(jade,gold,j%2==0);
        if dot(root-o,d)<depth+0.014 {col+=dye*fxStar(root-o,d,0.0049);}
        var prior=root;
        var line=0.0;
        for(var m=1;m<=17;m++){
            let h=f32(m)/17.0;
            let r=0.299+0.049*h;
            let q=fxPolar(angle+1.24*h)*r;
            let point=vec3f(q.x,0.042-0.186*h+0.041*sin(k+4.21*t)*h,q.y);
            let wire=fxTrail(o,d,prior,point);
            if wire.z<depth {line=max(line,(1.0-h)*fxGlow(wire.x,0.0023));}
            prior=point;
        }
        col+=dye*line*0.74;
    }
    for(var j=0;j<41;j++){
        let k=f32(j);
        let h=fract(t*0.74+hash21(vec2f(k,0.17)));
        let r=0.269+0.054*hash21(vec2f(0.73,k));
        let q=fxPolar(k*2.4+h*1.73)*r;
        let p=vec3f(q.x,0.061-0.277*h,q.y);
        if dot(p-o,d)<depth {
            col+=mix(gold,jade,0.5+0.5*sin(k))*fxStar(p-o,d,0.00203)*sin(h*3.14159);
        }
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let r=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(parasolRay(ro,normalize(rd+r),time)+parasolRay(ro,normalize(rd-r),time));
}
