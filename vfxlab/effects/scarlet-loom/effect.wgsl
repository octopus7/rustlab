fn loom(p:vec3f,t:f32)->vec2f {
    let q=vec3f(abs(p.x),p.y,p.z);
    let post=length(vec2f(q.x-0.291,q.z))-0.019;
    let upright=max(post,abs(p.y-0.315)-0.304);
    let rail=length(vec2f(abs(p.y-0.318)-0.264,q.z))-0.022;
    let beam=max(rail,q.x-0.324);
    let finial=length(vec3f(q.x-0.291,p.y-0.616,q.z))-0.037;
    let base=fxBox(q-vec3f(0.291,0.023,0),vec3f(0.042,0.016,0.087))-0.007;
    let ring=length(vec2f(length(vec2f(q.x-0.291,q.z))-0.028,abs(q.y-0.321)-0.208))-0.008;
    let board=min(upright,beam);
    let brass=min(min(finial,ring),base);
    return vec2f(min(board,brass),select(0.0,1.0,brass<board || q.x>0.315));
}

fn front(t:f32)->f32 {
    return 0.291+0.206*cos(1.74*t+2.13);
}

fn silk(p:vec3f,t:f32)->vec3f {
    let bow=sin((p.y-0.054)*5.95);
    let a=p.z-0.061*bow*sin(p.y*9.07-3.17*t+p.x*3.81);
    let x=round(p.x/0.019);
    let y=round((p.y-0.054)/0.015);
    let h=0.054+y*0.015;
    let lx=p.x-x*0.019;
    let ly=p.y-h;
    let wave=cos(3.14159*x)*cos(3.14159*(p.y-0.054)/0.015);
    let over=cos(3.14159*y)*cos(3.14159*p.x/0.019);
    let bind=1.0-smoothstep(front(t)-0.021,front(t)+0.021,p.y);
    let warp=length(vec2f(lx,a-0.0047*wave*bind))-0.0024-0.0017*bind;
    let weft=max(length(vec2f(ly,a+0.0047*over))-0.0068,p.y-front(t));
    let edge=max(abs(p.x)-0.239,abs(p.y-0.318)-0.264);
    let hit=max(min(warp,weft),edge);
    return vec3f(hit*0.53,select(0.0,1.0,weft<warp),a);
}

fn trace(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let turn=fxRotate(0.3*sin(1.71*time));
    let org=turn*ro.xz;
    let ray=turn*rd.xz;
    let o=vec3f(org.x,ro.y,org.y);
    let d=vec3f(ray.x,rd.y,ray.y);
    let gold=vec3f(1.0,0.627,0.117);
    let red=vec3f(1.0,0.063,0.022);
    let domain=boxRange(o,d,vec3f(-0.366,0,-0.116),vec3f(0.366,0.684,0.153));
    var t=domain.x;
    var depth=9.0;
    var col=fxFloor(ro,rd,red*0.18,0.315);
    let level=front(time);
    let x=0.229*sin(11.27*time);
    let focus=vec3f(x,level,0.087);
    for(var i=0;i<141 && t<domain.y;i++){
        let p=o+t*d;
        let g=loom(p,time);
        let h=silk(p,time);
        let bead=length((p-focus)*vec3f(0.47,1.0,1.0))-0.025;
        let dist=min(g.x,min(bead,h.x));
        if dist<0.00047 {
            depth=t;
            if dist==bead {
                let n=normalize((p-focus)*vec3f(0.221,1,1));
                col=fxBrass(n,d,gold)+gold*0.52;
            } else if dist==g.x {
                let e=vec2f(0.00063,-0.00063);
                let n=normalize(e.xyy*loom(p+e.xyy,time).x+e.yxy*loom(p+e.yxy,time).x
                               +e.xxx*loom(p+e.xxx,time).x+e.yyx*loom(p+e.yyx,time).x);
                let strip=abs(fract(p.y*13.3)-0.5);
                let trim=select(g.y,1.0,strip<0.004 || abs(p.x)>0.278 && strip<0.058);
                col=fxBrass(n,d,mix(vec3f(0.37,0.094,0.041),gold,trim));
                col+=red*0.17;
            } else {
                let silk0=vec3f(0.59,0.027,0.047);
                let v=p.y-0.238;
                let curl=0.032*sin(33.0*v-2.71*time)*smoothstep(-0.01,0.21,v);
                let q=p.x-curl;
                let base=length(vec2f(p.x,v*0.92))-0.112;
                let tall=max(abs(q-0.021)+0.37*v-0.081,abs(v-0.104)-0.107);
                let left=max(abs(q+0.073)+0.21*v-0.039,abs(v-0.061)-0.079);
                let right=max(abs(q-0.084)+0.21*v-0.039,abs(v-0.049)-0.064);
                let body=min(base,min(tall,min(left,right)));
                let inner=max(length(vec2f(q+0.008,(v+0.012)*0.63))+0.14*v-0.055,-0.081-v);
                let crest=max(body,-inner);
                let pattern=abs(abs(p.x)-0.205)-0.009;
                let emblem=max(1.0-smoothstep(-0.001,0.004,crest),1.0-smoothstep(0.0,0.004,pattern));
                let thread=mix(mix(gold*0.67,silk0*0.81,select(0.0,1.0,p.y<level)),silk0,h.y);
                col=mix(thread,gold*(1.06+0.48*h.y),emblem)*(0.64+0.43*smoothstep(-0.006,0.007,h.z));
                col+=gold*fxGlow(level-p.y,0.009);
            }
            break;
        }
        t+=dist*0.84;
    }
    for(var j=-1;j<=1;j+=2) {
        let v=vec3f(0.291*f32(j),0.643,0.025)-o;
        if dot(v,d)<depth+0.072 {col+=gold*fxStar(v,d,0.0042);}
    }
    let spark=focus-o;
    if dot(spark,d)<depth+0.046 {col+=gold*fxStar(spark,d,0.007);}
    for(var j=0;j<69;j++){
        let f=f32(j);
        let age=fract(time*1.21+f*0.61803);
        let when=time-age*0.49;
        let tip=vec3f(0.221*sin(11.27*when),front(when)-0.193*age*age,0.084+0.053*sin(f));
        let v=tip-o;
        if dot(v,d)<depth+0.013 && tip.y>0.013 {
            col+=mix(gold,red,age)*fxGlow(fxRay(v,d),0.0026)*(1.0-age);
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (trace(ro, normalize(rd + offset), time)
                + trace(ro, normalize(rd - offset), time));
}
