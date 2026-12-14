fn chessBase(p:vec3f)->f32{
    let r=length(p.xz);
    let root=max(r-0.064,abs(p.y-0.013)-0.009)-0.003;
    let rim=length(vec2f(r-0.049,p.y-0.029))-0.009;
    let body=max(r-0.042+0.16*p.y,abs(p.y-0.086)-0.055);
    let cap=length(vec2f(r-0.038,p.y-0.132))-0.01;
    return min(min(root,rim),min(body,cap));
}
fn chessPiece(p:vec3f,horse:bool)->vec2f{
    var dist=chessBase(p);
    if horse{
        let q=vec3f(abs(p.x),p.y,p.z);
        let neck=fxRod(q,vec3f(0,0.113,-0.014),vec3f(0,0.217,-0.018))-0.047+0.14*(p.y-0.139);
        let head=fxRod(q,vec3f(0,0.218,-0.014),vec3f(0,0.181,0.055))-0.038+0.167*q.z;
        let ears=fxRod(q,vec3f(0.015,0.223,-0.029),vec3f(0.029,0.263,-0.04))-0.009;
        let mane=max(abs(p.y-0.19)-0.053,length(vec2f(q.x*1.72,q.z+0.053))-0.022+0.003*sin(p.y*381.0));
        let eye=length(q-vec3f(0.032,0.218,0.008))-0.008;
        dist=min(min(min(neck,head),ears),dist);
        let nostril=length(q-vec3f(0.018,0.182,0.075))-0.0049;
        if nostril<dist{return vec2f(nostril,3.0);}
        if eye<dist{return vec2f(eye,2.0);}
        if mane<dist{return vec2f(mane,1.0);}
    }else{
        let crown=max(length(p.xz)-0.039-0.13*(p.y-0.143),abs(p.y-0.178)-0.033)-0.002;
        let ridge=length(vec2f(length(p.xz)-0.046,p.y-0.206))-0.006;
        let tip=fxBox(p-vec3f(0,0.245,0),vec3f(0.008,0.041,0.008));
        let crossbar=fxBox(p-vec3f(0,0.26,0),vec3f(0.029,0.007,0.008));
        dist=min(dist,crown);
        let gold=min(ridge,min(tip,crossbar));
        if gold<dist{return vec2f(gold,1.0);}
    }
    return vec2f(dist,select(0.0,1.0,abs(p.y-0.028)<0.005||abs(p.y-0.131)<0.004));
}
fn chessRay(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let ruby=vec3f(1.0,0.042,0.136);
    let royal=vec3f(0.084,0.026,0.182);
    let ivory=vec3f(0.941,0.787,0.561);
    let gold=vec3f(1.0,0.512,0.148);
    let cyan=vec3f(0.112,0.711,1.0);
    let rel=ro-fxCenter+vec3f(0,0.133,0);
    let yaw=fxRotate(0.31*sin(t*1.27));
    let turn=fxRotate(-0.22);
    let offset=vec3f(yaw*rel.xz,rel.y).xzy;
    let view=vec3f(yaw*rd.xz,rd.y).xzy;
    let o=vec3f(offset.x,turn*offset.yz);
    let d=vec3f(view.x,turn*view.yz);
    let u=fract((t+0.61)/5.1);
    let jump=smoothstep(0.27,0.652,u)*(1.0-smoothstep(0.82,1.0,u));
    let impact=smoothstep(0.619,0.726,u)*(1.0-smoothstep(0.844,1.0,u));
    let lift=sin(jump*3.141593)*0.185;
    let knight=vec3f(-0.213+jump*0.234,lift,0.113-0.115*jump);
    let king=vec3f(0.136+0.006*impact,0.060*impact,0);
    var c=fxFloor(ro,rd,vec3f(0.163,0.034,0.208),0.42);
    var depth=4.0;
    for(var i=0;i<25;i++){
        let index=vec2f(f32(i%5),f32(i/5))-2.0;
        let h=abs(index.x)+abs(index.y);
        let shock=exp(-22.0*abs(u-0.634-0.036*h));
        let center=vec3f(index*(0.115+0.012*shock),-0.021+0.035*shock*(h-1.0)-0.026*max(h-2.0,0.0)).xzy;
        let p=o-center;
        let size=vec3f(0.055,0.019,0.055);
        let range=boxRange(p,d,-size,size);
        if range.x<range.y&&range.x<depth{
            depth=range.x;
            let q=p+d*range.x;
            let rim=max(abs(q.x),abs(q.z));
            let mat=select(ivory,royal,(i%2)==0);
            let shadow=exp(-83.0*min(dot(q.xz+center.xz-knight.xz,q.xz+center.xz-knight.xz),dot(q.xz+center.xz-king.xz,q.xz+center.xz-king.xz)));
            c=mat*(0.62-0.34*shadow);
            if q.y<0.0189{c*=0.42;}
            c+=gold*fxGlow(rim-0.048,0.0012)*0.61;
            c+=cyan*fxGlow(q.y,0.0015)*0.49;
            c+=ruby*shock*0.72;
        }
    }
    for(var i=0;i<2;i++){
        let horse=i==0;
        let base=select(king,knight,horse);
        let rot=fxRotate(select(impact*1.13,0.18*sin(jump*3.14159),horse));
        let heading=fxRotate(select(0.0,1.04,horse));
        let off=vec3f(rot*(o-base).xy,o.z-base.z);
        let dir=vec3f(rot*d.xy,d.z);
        let p=vec3f(heading*off.xz,off.y).xzy;
        let ray=vec3f(heading*dir.xz,dir.y).xzy;
        let box=boxRange(p,ray,vec3f(-0.097,-0.004,-0.097),vec3f(0.097,0.293,0.097));
        var s=box.x;
        for(var j=0;j<66;j++){
            if s>min(box.y,depth){break;}
            let q=p+ray*s;
            let hit=chessPiece(q,horse);
            if hit.x<0.0003{
                let e=vec2f(0.00026,0);
                let n=normalize(vec3f(chessPiece(q+e.xyy,horse).x,chessPiece(q+e.yxy,horse).x,chessPiece(q+e.yyx,horse).x)-hit.x);
                let mat=select(royal,ivory,horse);
                let shine=fxBrass(n,ray,mat);
                c=mat*(0.53+0.37*n.y)+shine*0.52;
                if hit.y>0.5{c=fxBrass(n,ray,gold);}
                if hit.y>1.5{c=cyan*1.2;}
                if hit.y>2.5{c=royal*0.23;}
                depth=s;
                break;
            }
            s+=hit.x*0.87;
        }
    }
    for(var i=0;i<23;i++){
        let f=f32(i)/23.0;
        let j=clamp(jump-0.51*f,0.0,1.0);
        let x=vec3f(-0.213+j*0.234,0.031+0.185*sin(3.141593*j),0.113-0.115*j);
        let y=x+vec3f(0.0052,0.0129*cos(3.141593*j),-0.00255);
        let trail=fxTrail(o,d,x,y);
        if trail.z<depth&&j>0.001&&j<0.999{
            c+=cyan*fxGlow(trail.x,0.0047)*(1.0-f)*sin(3.141593*jump)*0.41;
        }
    }
    for(var i=0;i<48;i++){
        let k=f32(i);
        let f=fract(k*0.631+t*0.654);
        let center=select(king,knight,(i%2)==1)+vec3f(fxPolar(k*2.111+t*1.0)*(0.08+0.051*f),0.33*f).xzy;
        let a=center-o;
        if dot(a,d)<depth{c+=select(ruby,cyan,(i%2)==1)*sin(3.141593*f)*fxStar(a,d,0.0037)*0.78;}
    }
    return c;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(chessRay(ro, normalize(rd+offset), time) + chessRay(ro, normalize(rd-offset), time));
}
