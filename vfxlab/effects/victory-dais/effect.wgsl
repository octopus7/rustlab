var<private> contest:f32;
var<private> finish:f32;
var<private> rising:f32;

fn height(x:f32)->f32 {
    let rank=select(select(2.0,1.0,abs(x)<0.118),3.0,x>0.128);
    let lift=smoothstep(0.261-rank*0.067,0.45-rank*0.067,contest);
    return 0.126+(0.333-rank*0.078)*lift*finish;
}

fn plinth(p:vec3f,index:f32)->vec2f {
    let baseX=index*0.239;
    let h=height(baseX);
    let q=p-vec3f(baseX,0,0);
    let base=fxBox(q-vec3f(0,h*0.5,0),vec3f(0.106,h*0.5-0.014,0.099))-0.009;
    let top=fxBox(q-vec3f(0,h,0),vec3f(0.111,0.009,0.112))-0.006;
    let band=fxBox(q-vec3f(0,h-0.029,0),vec3f(0.113,0.004,0.104))-0.003;
    var hit=vec2f(base,1);
    if min(top,band)<hit.x {hit=vec2f(min(top,band),2);}
    let rank=select(select(2.0,1.0,index==0.0),3.0,index>0.0);
    let a=abs(q.x);
    let x=select(select(abs(a-0.016),a,rank==1.0),min(a,abs(a-0.034)),rank==3.0);
    let v=vec3f(x,q.y-0.49*h,abs(q.z)-0.111);
    let s=min(1.0,h*3.93);
    let digits=fxBox(v,vec3f(0.007,s*0.041,0.006))-0.002;
    let beam=fxBox(vec3f(q.x,abs(v.y)-s*0.041,v.z),vec3f(0.008+rank*0.015,0.004,0.006))-0.002;
    if min(digits,beam)<hit.x {hit=vec2f(min(digits,beam),2);}
    let seal=vec3f(q.x,p.y-h-0.115-0.032*rising,q.z);
    let outer=fxFold(fxRotate(-0.314159)*seal.xy,5.0);
    let star=0.47*outer.x+abs(outer.y)-0.047*rising;
    let prize=max(star,abs(seal.z)+0.76*star-0.008*rising)*0.71;
    if index==0 && rising>0.011 && prize<hit.x {hit=vec2f(prize,3);}
    return hit;
}

fn podiumSurface(p:vec3f)->vec2f {
    let a=plinth(p,-1.0);
    let b=plinth(p,0.0);
    let c=plinth(p,1.0);
    let u=select(a,b,b.x<a.x);
    return select(u,c,c.x<u.x);
}

fn podium(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let gold=vec3f(1.0,0.63,0.18);
    contest=fract(time*0.206);
    finish=1.0-smoothstep(0.733,0.953,contest);
    rising=smoothstep(0.329,0.446,contest)*finish;
    let navy=vec3f(0.081,0.123,0.272);
    let silver=vec3f(0.76,0.86,0.95);
    let bronze=vec3f(0.82,0.34,0.113);
    let turn=fxRotate(0.39*sin(time*1.27));
    let eye=ro-vec3f(0);
    let xo=turn*eye.xz;
    let xd=turn*rd.xz;
    let o=vec3f(xo.x,eye.y,xo.y);
    let d=vec3f(xd.x,rd.y,xd.y);
    var col=fxFloor(ro,rd,navy*0.44,0.341);

    let span=boxRange(o,d,vec3f(-0.372,0,-0.167),vec3f(0.372,0.688,0.167));
    var depth=span.x;
    var last=7.0;
    for(var i=0;i<91 && depth<span.y;i++){
        let p=o+d*depth;
        let hit=podiumSurface(p);
        if hit.x<0.00036 {
            last=depth;
            let e=vec2f(0.00055,-0.00055);
            let n=normalize(e.xyy*podiumSurface(p+e.xyy).x+e.yyx*podiumSurface(p+e.yyx).x+
                            e.yxy*podiumSurface(p+e.yxy).x+e.xxx*podiumSurface(p+e.xxx).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.67,0.78,0.48))));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let mat=i32(hit.y);
            col=fxBrass(n,d,gold)+gold*(0.14+0.23*light);
            let medal=select(select(silver,gold,abs(p.x)<0.1195),bronze,p.x>0.1195);
            if mat==1 {
                let grain=fbm3(vec3f(19,63,16)*p);
                col=navy*(0.48+0.49*light+0.62*grain)+fxBrass(n,d,navy)*0.33;
                col+=medal*(fxGlow(p.y-0.026,0.002)+fxGlow(p.y-0.038,0.0013))*0.61;
            }
            if mat==2 {col=fxBrass(n,d,medal)+medal*(0.31+0.23*light);}
            if mat==3 {col+=gold*(0.29+0.23*rim);}
            break;
        }
        depth+=hit.x*0.85;
    }
    for(var i=0;i<86;i++){
        let k=f32(i);
        let h=hash21(vec2f(k,3.06));
        let age=fract(time*0.58+h);
        let xz=fxPolar(2.4*k+age)*(0.079+0.296*age);
        let delta=vec3f(xz.x,0.53+age*(0.34+h*0.32-0.835*age),xz.y)-o;
        if dot(delta,d)>=last {continue;}
        let dye=select(select(silver,gold,i%3==0),bronze,i%3==1);
        let glow=rising*sin(3.14159*age);
        if i%3==0 {
            col+=dye*fxStar(delta,d,0.003+0.0037*h)*glow;
        } else {
            let n=normalize(vec3f(cos(k+age*12.0),0.45,sin(k+age*12.0)));
            let right=normalize(cross(n,vec3f(0,1,0)));
            let point=d*fxPlane(-delta,d,n,0.0)-delta;
            let uv=fxRotate(14.0*age+k)*vec2f(dot(point,right),dot(point,cross(right,n)));
            if abs(uv.x)<0.0047*glow && abs(uv.y)<0.014*glow {col=dye*(0.61+0.57*abs(n.z));}
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(podium(ro,normalize(rd+footprint),time) + podium(ro,normalize(rd-footprint),time));
}
