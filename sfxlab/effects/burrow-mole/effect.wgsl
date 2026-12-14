fn dig(t:f32)->f32{
    return smoothstep(-0.72,0.88,cos(1.92*t));
}

fn burrow(p:vec3f,t:f32)->vec2f{
    let r=length(p.xz);
    let grit=noise3(p*21.0);
    let mound=length(vec2f(r-0.247,p.y*1.41))-0.116+0.034*grit;
    var hit=vec2f(mound*0.67,0);
    let rise=dig(t);
    let q=p-vec3f(0,0.069+0.224*rise,0);
    let belly=length((q+vec3f(0,0.061,0))*vec3f(1,0.66,1))-0.17;
    let head=length(q-vec3f(0,0.115,0.037))-0.157;
    if min(head,belly)<hit.x {hit=vec2f(min(head,belly),1);}
    let snout=length((q-vec3f(0,0.096,0.166))*vec3f(1,1.31,1))-0.084;
    let nose=length((q-vec3f(0,0.111,0.237))*vec3f(1,1.13,1.36))-0.042;
    if snout<hit.x {hit=vec2f(snout,2);}
    if nose<hit.x {hit=vec2f(nose,3);}
    let u=vec3f(abs(q.x),q.yz);
    let lens=u-vec3f(0.071,0.166,0.166);
    let eye=max(length(lens.xy)-0.045,abs(lens.z)-0.022+3.72*dot(lens.xy,lens.xy));
    let rim=length(vec2f(length(lens.xy)-0.048,lens.z-0.011))-0.009;
    let bridge=fxBox(q-vec3f(0,0.177,0.171),vec3f(0.021,0.006,0.006))-0.003;
    let band=max(max(abs(length(q.xz-vec2f(0,0.037))-0.15)-0.009,abs(q.y-0.163)-0.015),q.z-0.133);
    if eye<hit.x {hit=vec2f(eye,4);}
    let trim=min(min(rim,bridge),band);
    if trim<hit.x {hit=vec2f(trim,5);}
    let hand=vec3f(0.119,-0.035+0.039*rise,0.171);
    let arm=fxRod(u,vec3f(0.132,-0.054,0.071),hand)-0.059;
    if arm<hit.x {hit=vec2f(arm,2);}
    let claw=u-hand;
    let digit=length(vec3f(claw.x+0.037,abs(claw.y)-0.019,claw.z-0.039)*vec3f(0.71,1,1))-0.022;
    if digit<hit.x {hit=vec2f(digit,6);}
    let nugget=vec3f(q.x,q.y-hand.y,q.z-0.197);
    let facets=fxFold(fxRotate(0.77*t)*nugget.xz,6.0);
    let gem=facets.x+0.72*abs(nugget.y)-0.077;
    if gem<hit.x {hit=vec2f(gem*0.81,7);}
    return hit;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let turn=fxRotate(0.47*sin(1.67*time));
    let o=vec3f(turn*ro.xz,ro.y).xzy;
    let d=vec3f(turn*rd.xz,rd.y).xzy;
    let box=boxRange(o,d,vec3f(-0.389,0,-0.389),vec3f(0.389,0.61,0.389));
    let light=normalize(vec3f(-0.43,0.81,0.59));
    let gold=vec3f(1.0,0.63,0.21);
    let ice=vec3f(0.21,0.91,1.0);
    var col=fxFloor(ro,rd,gold*0.17,0.39);
    var z=box.x;
    var depth=6.0;
    for(var i=0;i<119 && z<box.y;i++){
        let p=o+z*d;
        let hit=burrow(p,time);
        if hit.x<0.00028 {
            depth=z;
            let e=vec2f(0.00065,-0.00065);
            let n=normalize(e.xyy*burrow(p+e.xyy,time).x+e.yyx*burrow(p+e.yyx,time).x
                +e.yxy*burrow(p+e.yxy,time).x+e.xxx*burrow(p+e.xxx,time).x);
            let rough=fbm3(p*73.0);
            let shade=0.48+0.61*max(0.0,dot(n,light));
            let rim=pow(1.0-abs(dot(n,d)),3.0);
            var base=mix(vec3f(0.23,0.091,0.047),vec3f(0.63,0.39,0.14),rough);
            if hit.y==1.0 {base=vec3f(0.14,0.094,0.12)*(0.67+0.97*rough);}
            if hit.y==2.0 {base=vec3f(0.62,0.43,0.34);}
            if hit.y==3.0 {base=vec3f(1.0,0.31,0.42);}
            if hit.y==6.0 {base=vec3f(0.94,0.89,0.71);}
            col=base*shade+vec3f(0.44,0.48,0.54)*rim*0.43;
            if hit.y==4.0 {col=fxBrass(n,d,ice)*0.69+ice*0.32+vec3f(0.56,0.74,0.84)*fxGlow(n.x+0.24,0.045);}
            if hit.y==5.0 {col=fxBrass(n,d,gold);}
            if hit.y==7.0 {col=fxBrass(n,d,gold)+gold*0.57+gold*fxGlow(p.y-0.034-0.263*dig(time),0.0032);}
            break;
        }
        z+=0.58*hit.x;
    }
    for(var j=0;j<89;j++){
        let k=f32(j);
        let f=fract(time*0.66+hash21(vec2f(k,1)));
        let seed=hash21(vec2f(2,k));
        let xz=fxPolar(k*2.4)*(0.193+0.206*f);
        let y=0.052+f*(1.0-f)*seed*(0.53+1.06*dig(time));
        let p=vec3f(xz.x,y,xz.y);
        let size=vec3f(0.011,0.008,0.009)*sin(f*3.14159);
        let hit=boxRange(o-p,d,-size,size);
        if hit.x<hit.y && hit.x<depth {
            col=vec3f(0.36,0.19,0.12)*(0.43+0.91*seed);
            depth=hit.x;
        }
        if dot(p-o,d)<depth+0.024 {col+=gold*fxStar(p-o,d,0.0019)*seed;}
    }
    return col;
}
