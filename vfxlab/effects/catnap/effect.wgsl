fn kitten(p:vec3f,t:f32)->vec2f{
    let h=sin(2.9*t);
    let a=abs(p.xz);
    let quilt=fxBox(vec3f(p.x*0.77,p.y+0.104,p.z),vec3f(0.179,0.016,0.154))-0.049;
    let piping=abs(fxBox(vec3f(p.x*0.77,0,p.z),vec3f(0.179,0.1,0.154))-0.049)+abs(p.y+0.104);
    var hit=vec2f(quilt,0.0);
    if piping-0.006<quilt{hit=vec2f(piping-0.006,1.0);}
    let tassel=length(vec3f(a.x-0.273,(p.y+0.167)*0.49,a.y-0.178))-0.026;
    if tassel<hit.x{hit=vec2f(tassel,1);}
    let q=p-vec3f(0.065,0.043+0.006*h,-0.017);
    let body=length(q*vec3f(0.72,1.04,0.97))-0.145;
    if body<hit.x{hit=vec2f(body,2);}
    let v=p-vec3f(-0.105,0.065+0.003*h,0.061);
    let u=vec3f(abs(v.x),v.y,v.z);
    let face=length(u*vec3f(0.93,1.02,1.07))-0.115;
    if face<hit.x{hit=vec2f(face,3);}
    let ear=max(abs(u.y-0.1)-0.055,length(vec2f(u.x-0.055-0.31*u.y,u.z))-0.056+0.45*(u.y-0.055));
    if ear<hit.x{hit=vec2f(ear,4);}
    let paw=length((u-vec3f(0.046,-0.076,0.084))*vec3f(1.13,1.21,0.67))-0.035;
    if paw<hit.x{hit=vec2f(paw,5);}
    let arc=vec2f(max(q.x,0.0),q.z);
    let tailY=0.018+0.016*sin(9.0*q.x+3.1*t);
    let tail=length(vec3f(length(arc)-0.165,p.y-tailY,min(0.0,q.x+0.058)))-0.034;
    if tail<hit.x{hit=vec2f(tail,6);}
    return hit;
}
fn napRay(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let gold=vec3f(1.0,0.592,0.158);
    let lilac=vec3f(0.61,0.34,0.86);
    let milk=vec3f(1.0,0.872,0.67);
    let delta=ro-fxCenter+vec3f(0,0.061-0.029*sin(2.2*t),0);
    let heading=fxRotate(0.33*sin(0.862*t));
    let roll=fxRotate(0.105*sin(1.59*t));
    let tmp=vec3f(heading*delta.xz,delta.y).xzy;
    let vel=vec3f(heading*rd.xz,rd.y).xzy;
    let o=vec3f(roll*tmp.xy,tmp.z);
    let d=vec3f(roll*vel.xy,vel.z);
    var c=fxFloor(ro,rd,vec3f(0.184,0.063,0.31),0.39);
    let box=boxRange(o,d,vec3f(-0.34,-0.24,-0.26),vec3f(0.34,0.27,0.26));
    var s=box.x;
    var depth=4.0;
    for(var i=0;i<89;i++){
        if s>box.y{break;}
        let p=o+d*s;
        let m=kitten(p,t);
        if m.x<0.00029{
            depth=s;
            let e=vec2f(0.00024,0);
            let n=normalize(vec3f(kitten(p+e.xyy,t).x,kitten(p+e.yxy,t).x,kitten(p+e.yyx,t).x)-m.x);
            let shade=0.54+0.47*dot(n,normalize(vec3f(-0.5,1,0.52)));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.4);
            let v=p-vec3f(-0.105,0.065+0.003*sin(t*2.9),0.061);
            let u=vec3f(abs(v.x),v.y,v.z);
            let hue=vec3f(0.284,0.133,0.494);
            var coat=hue;
            if m.y<0.5{
                let stitch=abs(cos(62.0*p.x)+cos(58.0*p.z+27.0*p.y));
                coat=mix(vec3f(0.196,0.045,0.329),lilac*0.68,0.21*smoothstep(0.07,0.13,stitch));
                coat+=gold*0.54*fxGlow(stitch,0.069);
            }else if m.y<1.5{
                coat=gold*(0.73+0.35*sin(236.0*p.y));
            }else if m.y<2.5{
                coat=mix(lilac,hue,smoothstep(0.47,0.74,sin(99.0*p.x+p.z*15.0)));
            }else if m.y<3.5{
                coat=mix(lilac,milk,1.0-smoothstep(0.016,0.023,u.y+0.42*u.x));
                let stripe=length(vec2f(1.2*(u.x-0.027),0.25*(u.y-0.093)));
                coat=mix(coat,hue,0.7*(1.0-smoothstep(0.008,0.010,stripe))*smoothstep(0.0,0.046,u.z));
                if u.z>0.048{
                    let lid=length(vec2f(u.x-0.045,u.y-0.015)*vec2f(1.0,0.71));
                    let line=max(max(abs(lid-0.019),u.y-0.011),0.033-u.x);
                    let mouth=max(abs(length(u.xy-vec2f(0.011,-0.017))-0.011),u.y+0.016);
                    coat=mix(vec3f(0.071,0.029,0.13),coat,smoothstep(0.002,0.004,min(line,mouth)));
                    let nose=length(vec2f(u.x,(u.y+0.011)*1.32));
                    coat=mix(vec3f(0.89,0.212,0.448),coat,smoothstep(0.009,0.011,nose));
                    coat+=vec3f(0.92,0.024,0.116)*0.45*fxGlow(length(u.xy-vec2f(0.067,-0.014)),0.012);
                }
            }else if m.y<4.5{
                coat=mix(lilac,vec3f(1.0,0.39,0.56),smoothstep(0.012,0.024,u.z)*smoothstep(0.094,0.102,u.y));
            }else if m.y<5.5 {
                coat=milk;
            }else{
                let stripe=sin(14.0*atan2(p.z+0.017,p.x-0.065));
                coat=mix(milk,mix(lilac,hue,smoothstep(0.27,0.47,stripe)),smoothstep(0.023,0.027,p.x));
            }
            let grain=noise3(p*371.0);
            let cover=smoothstep(0.0,0.025,kitten(p+n*0.036,t).x);
            coat*=0.56+0.44*cover;
            c=coat*(shade+grain*0.171)+milk*rim*0.192;
            break;
        }
        s+=m.x*0.75;
    }
    for(var j=0;j<6;j++){
        let side=select(-1.0,1.0,j>=3);
        let pitch=f32(j%3)-1.0;
        let chin=vec3f(-0.105,0.047+0.003*sin(t*2.9),0.061);
        let a=chin+vec3f(0.054*side,0.008*pitch,0.098);
        let b=chin+vec3f(0.154*side,pitch*0.029+0.004,0.107);
        let w=fxTrail(o,d,a,b);
        if w.z<depth{c=mix(c,milk,0.77*(1.0-smoothstep(0.0005,0.0021,w.x+w.y*0.0006)));}
    }
    for(var i=0;i<3;i++){
        let f=fract((f32(i)+t*0.844)/3.0);
        let r=0.033+0.039*f;
        let center=vec3f(-0.073+f*0.281,0.183+0.237*f,0.036*sin(11.0*f));
        let v=o-center;
        let span=fxBall(v,d,r);
        let alpha=smoothstep(0.0,0.08,f)*(1.0-smoothstep(0.87,1.0,f));
        if span.y>span.x && span.x<depth{
            let n=(v+span.x*d)/r;
            c+=alpha*lilac*(0.217+0.71*pow(1.0-clamp(-dot(n,d),0.0,1.0),1.81));
            let q=fxRotate(0.29)*(n.xy*0.905);
            let moon=max(length(q)-0.647,0.594-length(q-vec2f(0.29,0.1)));
            c+=alpha*gold*(1.0-smoothstep(0.0,0.052,moon));
        }
        c+=lilac*0.23*alpha*fxGlow(fxRay(v,d)-r,0.005);
    }
    for(var i=0;i<33;i++){
        let h=fract(f32(i)*0.617+t*0.139);
        let q=vec3f(fxPolar(f32(i)*2.217+t*0.483)*0.33,h*0.588-0.237).xzy-o;
        if dot(q,d)<depth{c+=gold*fxStar(q,d,0.0036)*sin(h*3.141593);}
    }
    return c;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(napRay(ro, normalize(rd+offset), time) + napRay(ro, normalize(rd-offset), time));
}
