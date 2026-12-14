var<private> spread:f32;
var<private> tasselSwing:f32;

fn pleat(p:vec3f)->vec4f {
    let a=atan2(p.x,p.y);
    let step=spread/8.0;
    let k=clamp(round(a/step),-8.0,8.0);
    let xy=fxRotate(k*step)*p.xy;
    return vec4f(xy,p.z-0.0036*k,k);
}

fn fortuneFanSurface(p:vec3f)->vec2f {
    let q=pleat(p);
    let r=length(p.xy);
    let end=abs(q.w)>7.8;
    let width=select(0.56*spread*0.125*q.y,0.006,abs(q.w)>7.9 && q.x*q.w>0.0);
    let z=q.z-abs(q.x)*0.45;
    let paper=max(max(abs(r-0.31)-0.123,abs(q.x)-width),abs(z)-0.004)*0.72;
    let stick=fxBox(vec3f(q.x,q.y-0.203,q.z),vec3f(select(0.0027,0.006,end),0.226,0.007))-0.002;
    let tip=fxBox(vec3f(q.x,q.y-0.425,q.z),vec3f(0.009,0.009,0.009))-0.002;
    var hit=vec2f(paper,1);
    if stick<hit.x {hit=vec2f(stick,2);}
    if tip<hit.x {hit=vec2f(tip,3);}
    let pin=max(length(p.xy)-0.034,abs(p.z)-0.055)-0.006;
    let jewel=length(vec3f(p.xy,abs(p.z)-0.059))-0.023;
    let cord=fxRod(p,vec3f(0,-0.029,0),vec3f(tasselSwing,-0.094,0))-0.006;
    let knot=length(p-vec3f(tasselSwing,-0.098,0))-0.021;
    let v=vec2f(p.x-tasselSwing,p.z);
    let fringe=max(length(v)-0.016+0.12*(p.y+0.113),abs(p.y+0.147)-0.043);
    if min(pin,knot)<hit.x {hit=vec2f(min(pin,knot),3);}
    if jewel<hit.x {hit=vec2f(jewel,4);}
    let silk=min(cord,fringe);
    if silk<hit.x {hit=vec2f(silk,5);}
    return hit;
}

fn fortuneFan(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let gold=vec3f(1.0,0.63,0.18);
    let phase=fract(time*0.237);
    let bloom=smoothstep(0.042,0.351,phase)*(1.0-smoothstep(0.731,0.967,phase));
    spread=0.219+0.812*bloom;
    tasselSwing=0.033*cos(time*3.8);
    let red=vec3f(0.87,0.034,0.109);
    let pink=vec3f(1.0,0.59,0.67);
    let bamboo=vec3f(0.45,0.167,0.047);
    let jade=vec3f(0.03,0.82,0.48);
    let turn=fxRotate(0.39*sin(time*1.72));
    let eye=ro-vec3f(0,0.214+0.016*sin(time*2.7),0);
    let xo=turn*eye.xz;
    let xd=turn*rd.xz;
    let o=vec3f(xo.x,eye.y,xo.y);
    let d=vec3f(xd.x,rd.y,xd.y);
    var col=fxFloor(ro,rd,red*0.25,0.341);

    let span=boxRange(o,d,vec3f(-0.414,-0.219,-0.101),vec3f(0.414,0.454,0.101));
    var depth=span.x;
    var last=7.0;
    for(var i=0;i<124 && depth<span.y;i++){
        let p=o+d*depth;
        let hit=fortuneFanSurface(p);
        if hit.x<0.00036 {
            last=depth;
            let e=vec2f(0.00055,-0.00055);
            let n=normalize(e.xyy*fortuneFanSurface(p+e.xyy).x+e.yyx*fortuneFanSurface(p+e.yyx).x+
                            e.yxy*fortuneFanSurface(p+e.yxy).x+e.xxx*fortuneFanSurface(p+e.xxx).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.67,0.78,0.48))));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let mat=i32(hit.y);
            col=fxBrass(n,d,gold)+gold*(0.14+0.23*light);
            let q=pleat(p);
            let r=length(p.xy);
            if mat==1 {
                let edge=abs(r-0.311);
                col=red*(0.57+0.36*light+0.17*noise3(p*173.0)+0.092*sign(q.x));
                col+=gold*fxGlow(abs(edge-0.099)-0.008,0.0016)*0.78;
                let sun=length(vec2f(p.x,p.y-0.307))-0.068;
                if sun<0 {col=gold*(0.97+0.26*light);}
                let ray=fxFold(vec2f(p.x,p.y-0.307),27.0);
                if sun>0 && sun<0.051 {col+=gold*fxGlow(ray.y,0.0018)*0.58;}
                let petal=fxFold(vec2f(q.x,r-0.31-0.041*cos(q.w*1.36)),5.0);
                if abs(q.w)>2 && length(petal.xy-vec2f(0.009,0))<0.007 {col=pink;}
            }
            if mat==2 {
                col=bamboo*(0.67+0.48*light+0.19*noise3(p*141.0));
                col+=gold*fxGlow(q.x,0.0016)*0.46;
            }
            if mat==4 {col=fxBrass(n,d,jade)+jade*0.28;}
            if mat==5 {col=red*(0.63+0.31*light+0.19*cos(atan2(p.z,p.x-tasselSwing)*18.0));}
            break;
        }
        depth+=hit.x*0.74;
    }
    for(var j=0;j<59;j++){
        let k=f32(j);
        let h=hash21(vec2f(k,4.57));
        let age=fract(time*0.41+h);
        let xz=fxPolar(k*2.39996+age*0.75)*(0.208+0.16*h);
        let delta=vec3f(xz.x,0.44-age*0.596,xz.y)-o;
        if dot(delta,d)>last {continue;}
        let fade=sin(age*3.14159)*bloom;
        if j%2==0 {col+=gold*fxStar(delta,d,0.0035)*fade;continue;}
        let axis=normalize(vec3f(cos(k+time*4.0),sin(k+time*2.5),0.53));
        let t=fxPlane(-delta,d,axis,0.0);
        let point=d*t-delta;
        let u=normalize(cross(axis,vec3f(0,1,0)));
        let v=cross(u,axis);
        let q=vec2f(dot(point,u)*0.71,dot(point,v));
        if t>0 && t<last && length(q)<0.011*fade {col=pink*(0.64+0.43*abs(axis.z));}
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(fortuneFan(ro,normalize(rd+footprint),time) + fortuneFan(ro,normalize(rd-footprint),time));
}
