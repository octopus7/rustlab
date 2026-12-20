struct Hide {
    depth:f32,
    color:vec3f
}

const jade=vec3f(0.081,0.63,0.61);
const gold=vec3f(1.0,0.56,0.098);
const deep=vec3f(0.036,0.083,0.131);

fn pearl(beast:ptr<function,Hide>,o:vec3f,d:vec3f,p:vec3f,r:f32,tone:vec3f,gain:f32) {
    let hit=fxBall(o-p,d,r);
    if hit.x>=hit.y || hit.x>(*beast).depth {return;}
    let n=normalize(o+d*hit.x-p);
    let rim=pow(1.0-clamp(-dot(d,n),0.0,1.0),2.61);
    (*beast).color=fxBrass(n,d,tone)*0.62+tone*(0.39+0.23*n.y+gain)+jade*rim*0.51;
    (*beast).depth=hit.x;
}

fn course(h:f32,t:f32)->vec3f {
    let angle=9.13*h+0.63*cos(1.59*t);
    let r=0.182+0.048*sin(12.31*h-3.1*t);
    return vec3f(r*cos(angle),0.487-0.358*h+0.043*sin(12.3*h-2.14*t),r*sin(angle));
}

fn wyrm(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    var beast=Hide(9.0,fxFloor(ro,rd,vec3f(0.051,0.141,0.133),0.33));
    var wake=vec3f(0);
    let head=course(0,t);
    for(var j=0;j<=42;j++){
        let h=f32(j)/42.0;
        let p=course(h,t);
        let r=0.059-0.031*h;
        let wave=pow(0.5+0.5*cos(19.31*h+6.1*t),4.0);
        let dye=select(jade,gold,j%6==0);
        pearl(&beast,ro,rd,p,r,dye,0.29*wave);
        let ridge=p+vec3f(0,0.91*r,0);
        pearl(&beast,ro,rd,ridge,r*0.32,gold,0.22);
        if j%3==0 && dot(ridge-ro,rd)<beast.depth+0.018 {
            wake+=gold*wave*fxStar(ridge-ro,rd,0.0048);
        }
    }
    let aim=normalize(mix(vec3f(0,0,1),normalize(head-course(0.014,t)),0.16));
    let side=normalize(cross(vec3f(0,1,0),aim));
    let up=cross(aim,side);
    pearl(&beast,ro,rd,head,0.081,jade,0.0);
    pearl(&beast,ro,rd,head+0.063*aim-0.023*up,0.053,jade,0.21);
    for(var i=0;i<2;i++){
        let k=f32(i)*2.0-1.0;
        let out=side*k;
        let eye=head+0.047*aim+0.045*out+0.035*up;
        pearl(&beast,ro,rd,eye,0.028,gold,0.23);
        pearl(&beast,ro,rd,eye+0.016*aim,0.019,deep,0.0);
        pearl(&beast,ro,rd,eye+0.031*aim+0.009*up,0.006,vec3f(1),1.0);
        pearl(&beast,ro,rd,head+0.113*aim+0.019*out-0.014*up,0.009,deep,0.0);
        var last=head+0.084*aim-0.021*up+0.031*out;
        var glow=0.0;
        for(var j=0;j<=24;j++){
            let h=f32(j)/24.0;
            let horn=head+out*(0.036+0.032*h)+up*(0.051+0.088*h)-aim*0.071*h*h;
            pearl(&beast,ro,rd,horn,0.016-0.013*h,gold,0.11);
            let q=last;
            let p=head+aim*(0.084+0.094*h)+out*(0.031+0.096*h)
                +up*(-0.021+0.043*sin(h*7.91+t*4.53)*h);
            let s=fxTrail(ro,rd,q,p);
            if s.z<beast.depth {glow=max(glow,fxGlow(s.x,0.0031));}
            last=p;
        }
        wake+=gold*glow;
    }
    let tail=course(1.0,t);
    var last=tail;
    var distance=1.0;
    for(var j=1;j<=57;j++){
        let h=f32(j)/57.0;
        let q=vec3f(f32(j),t*7.41,5.1);
        let shock=vec3f(noise3(q),noise3(q.yzx),noise3(q.zxy))-0.5;
        let p=mix(tail,head+aim*0.084-0.021*up-0.031*side,h)+sin(3.14159*h)*(vec3f(0.012,0,0.144)+0.061*shock);
        let s=fxTrail(ro,rd,last,p);
        if s.z<beast.depth {distance=min(distance,s.x);}
        last=p;
    }
    wake+=jade*fxGlow(distance,0.0071)+vec3f(0.91,1.0,0.89)*fxGlow(distance,0.0021);
    for(var j=0;j<53;j++){
        let k=f32(j);
        let h=fract(t*0.83+hash21(vec2f(0.16,k)));
        let axis=fxPolar(2.41*k+0.61*h);
        let q=course(h,t)+vec3f(axis.x*0.104,0.066*sin(k),axis.y*0.104);
        if dot(q-ro,rd)<beast.depth {
            wake+=mix(gold,jade,h)*fxStar(q-ro,rd,0.00212)*sin(3.14159*h);
        }
    }
    return beast.color+wake;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let r=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(wyrm(ro,normalize(rd+r),time)+wyrm(ro,normalize(rd-r),time));
}
