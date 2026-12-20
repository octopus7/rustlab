fn trophy(p: vec3f) -> vec2f {
    let r=length(p.xz);
    let y=p.y;
    let a=abs(p.x);
    let h=y-0.489;
    let bowl=max(abs(length(vec2f(r,h))-0.181)-0.009,h-0.034);
    let rim=length(vec2f(r-0.181,y-0.528))-0.014;
    let collar=length(vec2f(r-0.056,abs(y-0.245)-0.051))-0.013;
    let shaft=max(r-0.034,abs(y-0.242)-0.081);
    let cone=max(abs(y-0.156)-0.042,0.59*(r+1.38*(y-0.154)-0.092));
    let ring=length(vec2f(r-0.146,y-0.119))-0.014;
    let base=max(abs(y-0.057)-0.041,r-0.155)-0.008;
    let trim=length(vec2f(r-0.158,abs(y-0.054)-0.032))-0.006;
    let plaque=fxBox(p-vec3f(0,0.059,0.155),vec3f(0.081,0.022,0.008))-0.006;
    let handle=abs(length(vec2f(a-0.197,(y-0.422)*0.77))-0.079);
    let loopshape=max(length(vec2f(handle,p.z))-0.012,0.148-a);
    let curl=fxRod(vec3f(a,y,p.z),vec3f(0.157,0.334,0),vec3f(0.095,0.326,0))-0.013;
    let bead=length(vec3f(a-0.241,y-0.51,p.z))-0.021;
    let gold=min(min(collar,cone),min(min(rim,ring),min(trim,plaque)));
    let silver=min(min(bowl,shaft),min(curl,loopshape));
    var hit=vec2f(silver,1.0);
    if gold<hit.x {hit=vec2f(gold,2.0);}
    if base<hit.x {hit=vec2f(base,3.0);}
    if bead<hit.x {hit=vec2f(bead,4.0);}
    return hit;
}

fn champion(ro:vec3f,rd:vec3f,t:f32) -> vec3f {
    let yaw=fxRotate(0.41*sin(1.72*t));
    let u=yaw*ro.xz;
    let v=yaw*rd.xz;
    let o=vec3f(u.x,ro.y,u.y);
    let d=vec3f(v.x,rd.y,v.y);
    let phase=fract(t*0.221);
    let bloom=smoothstep(0.051,0.429,phase)*(1.0-smoothstep(0.741,0.976,phase));
    let gold=vec3f(1.0,0.63,0.17);
    let silver=vec3f(0.68,0.83,0.96);
    let steel=vec3f(0.046,0.094,0.18);
    var col=fxFloor(ro,rd,vec3f(0.069,0.117,0.236),0.356);
    let floorT=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    if floorT>0 {
        let r=length((ro+rd*floorT).xz);
        col*=0.11+0.89*smoothstep(0.134,0.226,r);
        col+=gold*0.31*bloom*fxGlow(r-0.21,0.0036);
    }
    let span=boxRange(o,d,vec3f(-0.31,0,-0.22),vec3f(0.31,0.58,0.22));
    var depth=span.x;
    var last=7.0;
    for(var i=0;i<81 && depth<span.y;i++){
        let p=o+d*depth;
        let m=trophy(p);
        if m.x<0.0004 {
            let e=vec2f(0.00056,-0.00056);
            let n=normalize(e.xyy*trophy(p+e.xyy).x+e.yxy*trophy(p+e.yxy).x+
                       e.yyx*trophy(p+e.yyx).x+e.xxx*trophy(p+e.xxx).x);
            let l=max(0.0,dot(n,normalize(vec3f(-0.69,0.72,0.45))));
            let tint=select(silver,gold,m.y==2.0);
            col=fxBrass(n,d,tint)+tint*(0.11+0.19*l);
            let r=length(p.xz);
            let y=p.y;
            if m.y==1 && y>0.302 && r<0.195 {
                let signed=dot(n.xz,p.xz);
                if signed>0.0 {
                    let ring=abs(y-0.484);
                    let q=fxFold(p.xz,4.0);
                    let star=fxFold(fxRotate(-0.314159)*vec2f(q.y,y-0.408),5.0);
                    let crest=0.48*star.x+abs(star.y)-0.031;
                    let plate=length(vec2f(q.y,y-0.408))-0.075;
                    col=mix(col,steel*(1.0+l),1.0-smoothstep(-0.002,0.001,plate));
                    col=mix(col,gold*(0.64+0.58*bloom),1.0-smoothstep(-0.002,0.001,crest));
                    col+=gold*(fxGlow(min(ring,abs(plate)),0.002)+0.61*fxGlow(crest,0.002)*bloom);
                } else {
                    col*=vec3f(0.38,0.48,0.65);
                    col+=silver*bloom*0.59*exp(-17.0*abs(y-0.366));
                }
            }
            if m.y==3.0 {col=fxBrass(n,d,steel)*(0.79+0.24*noise3(p*105.0));}
            if m.y==4.0 {col=fxBrass(n,d,vec3f(0.14,0.34,1.0));}
            if p.z>0.159 && y<0.094 && y>0.028 {
                let q=vec2f(abs(p.x),y-0.058);
                let bar=max(abs(q.y),max(q.x-0.06,0.018-q.x));
                let pin=abs(q.y)*1.2+q.x-0.013;
                col=mix(col,steel,1.0-smoothstep(0.001,0.002,min(abs(pin),bar)-0.002));
            }
            last=depth;
            break;
        }
        depth+=0.84*m.x;
    }
    // Wreath geometry uses moving, hinged leaf planes along two true arcs.
    for(var j=0;j<2;j++){
        let side=select(-1.0,1.0,j==1);
        var start=vec3f(0,0.011,0.0);
        for(var i=0;i<17;i++){
            let k=f32(i);
            let f=k/16.0;
            let a=0.45+2.23*f;
            let leaf=smoothstep(f*0.80,f*0.80+0.20,bloom);
            let c=vec3f(side*0.37*sin(a),0.347-0.325*cos(a),0.033*cos(5.5*a+0.81*t));
            if i>0 {
                let line=fxTrail(o,d,start,c);
                if line.z<last {col+=silver*fxGlow(line.x,0.0024)*leaf*0.74;}
            }
            start=c;
            if leaf<0.001 {continue;}
            let lean=select(0.64,-0.64,i%2==0);
            let axis=normalize(vec3f(side*cos(a+lean),sin(a+lean),0.29*cos(2.0*t+k)));
            let across=normalize(vec3f(-axis.y,axis.x,0.0)+vec3f(0,0,0.35*sin(t*2.8+k)));
            let normal=normalize(cross(axis,across));
            let hit=fxPlane(o-c,d,normal,0.0);
            if hit<0 || hit>last {continue;}
            let p=o+d*hit-c;
            let x=dot(p,axis)/leaf;
            let y=dot(p,cross(normal,axis))/leaf;
            let petal=abs(y)-0.014*sin(43.63*clamp(x,0.0,0.072));
            if petal<0 && x>0 && x<0.072 {
                let n=normalize(normal+across*sign(y)*0.43);
                let tint=mix(silver,gold,0.14+f*0.64);
                col=fxBrass(n,d,tint)*0.76+tint*(0.20+0.28*fxGlow(y,0.0013));
                last=hit;
            }
        }
    }
    for(var j=0;j<45;j++){
        let k=f32(j);
        let age=fract(t*0.54+hash21(vec2f(k,1.33)));
        let dir=fxPolar(k*2.41+age*0.62);
        let q=dir*(0.029+0.27*age);
        let offset=vec3f(q.x,0.416+age*0.302,q.y)-o;
        if dot(offset,d)<last {col+=gold*fxStar(offset,d,0.0024+0.0026*hash21(dir))*sin(3.14159*age)*bloom;}
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(champion(ro,normalize(rd+footprint),time) + champion(ro,normalize(rd-footprint),time));
}
