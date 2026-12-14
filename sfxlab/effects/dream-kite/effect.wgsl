fn carpWave(x:f32,t:f32)->vec3f{
    let f=clamp((x+0.336)/0.66,0.0,1.0);
    let w=11.0*x-t*4.09;
    return vec3f(x,0.093*f*sin(w)+0.069*cos(2.0*t)-0.064*x,0.042*sin(w-1.0)+0.076*f*cos(w));
}
fn carpHull(q:vec3f,t:f32)->vec2f{
    let f=clamp((q.x+0.337)/0.648,0.0,1.0);
    let p=q-carpWave(q.x,t);
    let radius=0.105-0.082*pow(f,1.68)+0.013*sin(f*4.19);
    let r=length(vec2f(p.y,p.z*1.29));
    let mouth=length(vec2f(q.x+0.333,r-0.105))-0.008;
    let sides=max(abs(r-radius)-0.0035,abs(q.x+0.056)-0.278);
    let tail=max(max(abs(p.z)-0.004,abs(p.y)-0.056-0.54*(q.x-0.218)),max(0.193-q.x,q.x-0.287-0.716*abs(p.y)));
    let fins=max(abs(p.z)-0.004,length(vec2f(q.x*1.19,p.y))-0.148);
    var obj=vec2f(sides,0);
    if mouth<obj.x {obj=vec2f(mouth,1);}
    let fin=min(tail,fins);
    if fin<obj.x {obj=vec2f(fin,2);}
    return obj;
}
fn kiteRay(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let gold=vec3f(1.0,0.625,0.204);
    let navy=vec3f(0.049,0.058,0.191);
    let red=vec3f(0.881,0.071,0.088);
    let sky=vec3f(0.074,0.561,0.851);
    let white=vec3f(0.959,0.851,0.657);
    let rot=fxRotate(0.537*sin(t*1.17));
    let tilt=fxRotate(0.245+0.154*sin(2.1*t));
    let rel=(ro-fxCenter)*1.071;
    let offset=vec3f(rot*rel.xz,rel.y).xzy;
    let view=vec3f(rot*rd.xz,rd.y).xzy;
    let o=vec3f(tilt*offset.xy,offset.z);
    let d=vec3f(tilt*view.xy,view.z);
    var c=fxFloor(ro,rd,sky*0.236,0.396);
    let box=boxRange(o,d,vec3f(-0.351,-0.367,-0.219),vec3f(0.418,0.367,0.219));
    var depth=4.0;
    var s=box.x;
    for(var j=0;j<97;j++){
        if s>box.y{break;}
        let q=o+d*s;
        let h=carpHull(q,t);
        if h.x<0.00029{
            let e=vec2f(0.00029,0);
            let n=normalize(vec3f(carpHull(q+e.xyy,t).x,carpHull(q+e.yxy,t).x,carpHull(q+e.yyx,t).x)-h.x);
            let p=q-carpWave(q.x,t);
            let light=0.61+0.39*abs(dot(n,normalize(vec3f(-0.316,0.736,0.571))));
            let u=atan2(p.y,abs(p.z)*1.23);
            let cell=vec2f((q.x+0.14)*21.0,u*3.81);
            let row=floor(cell.y);
            let tile=fract(cell+vec2f(0.5*row,0.0));
            let scallop=abs(tile.x-0.871+0.659*pow(abs(2.0*tile.y-1.0),2.0));
            let scales=select(red,sky,cos(row*1.724+floor(cell.x+0.5*row)*1.23)>0.0);
            c=scales*light*(0.938+0.083*noise3(q*291.0))+gold*fxGlow(scallop,0.049)*0.68;
            if q.x< -0.142{
                let eye=length(vec2f(q.x+0.238,p.y-0.026));
                c=red*light+gold*fxGlow(q.x+0.162,0.0042);
                c=mix(white,c,smoothstep(0.041,0.044,eye));
                c=mix(navy,c,smoothstep(0.026,0.029,eye));
                c+=white*fxGlow(length(vec2f(q.x+0.244,p.y-0.039)),0.0067);
            }
            if h.y==1.0{c=fxBrass(n,d,gold);}
            if h.y==2.0{
                let rib=sin(91.0*p.y+21.0*q.x);
                c=mix(sky,navy,0.43+0.32*rib)*light+gold*fxGlow(rib-0.94,0.109);
            }
            depth=s;
            break;
        }
        s+=0.54*h.x;
    }
    for(var i=0;i<54;i++){
        let k=f32(i);
        let f=fract(t*0.369+0.771*k);
        let v=vec3f(f*0.85-0.395,0.223*sin(k*3.301+t),0.193*cos(k+t));
        let a=fxTrail(o,d,v,v+vec3f(0.018,0.004*sin(k+t),0));
        if a.z<depth{c+=mix(gold,sky,hash21(vec2f(k,70)))*fxGlow(a.x,0.0023)*sin(f*3.14159);}
    }
    return c;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(kiteRay(ro, normalize(rd+offset), time) + kiteRay(ro, normalize(rd-offset), time));
}
