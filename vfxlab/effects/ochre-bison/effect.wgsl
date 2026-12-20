fn head(p:vec3f,t:f32)->vec3f{
    let n=p-vec3f(0.218,0.295,0);
    let swing=fxRotate(0.37+0.16*sin(6.66*t));
    return vec3f(swing*n.xy,n.z);
}

fn stride(p:vec3f,t:f32)->f32{
    let fore=sign(p.x);
    let side=sign(p.z);
    let root=vec3f(0.154*fore,0.252,0.073*side);
    let u=p-root;
    let step=6.66*t+fore*1.32+side*0.68;
    let knee=vec3f(0.061*sin(step)-0.028*fore,-0.106+0.022*cos(step),0.0);
    let foot=vec3f(0.082*sin(step+0.83),-0.216+0.061*max(0.0,-cos(step)),0.0);
    let bone=fxRod(u,vec3f(0),knee)-0.051-0.18*u.y;
    let shin=fxRod(u,knee,foot)-0.023;
    let hoof=fxBox(u-foot,vec3f(0.027,0.022,0.026))-0.006;
    return min(min(bone,shin),hoof);
}

fn bison(p:vec3f,t:f32)->vec2f{
    let q=p-vec3f(-0.078,0.294,0);
    let flank=length(q*vec3f(0.66,1.0,1.08))-0.133;
    let u=p-vec3f(0.091,0.349,0);
    let mane=length(u*vec3f(0.89,0.89,1.0))-0.166;
    let fur=0.009*sin(76.0*u.x+34.0*u.y+2.4*sin(61.0*u.z));
    let limb=stride(p,t);
    var hit=vec2f(min(flank,limb),0);
    if mane+fur<hit.x {hit=vec2f(mane+fur,1);}
    let tuft=vec3f(-0.344,0.286+0.072*sin(6.66*t),0.056*cos(3.33*t));
    let tail=min(fxRod(p,vec3f(-0.241,0.32,0),tuft)-0.011,length((p-tuft)*vec3f(0.78,1,1))-0.023);
    if tail<hit.x {hit=vec2f(tail,0);}
    let local=head(p,t);
    let a=vec3f(local.xy,abs(local.z));
    let skull=length(a*vec3f(0.91,1.03,1))-0.125;
    let snout=length((a-vec3f(0.107,-0.041,0))*vec3f(1.28,1.54,1))-0.101;
    if skull<hit.x {hit=vec2f(skull,2);}
    if snout<hit.x {hit=vec2f(snout,3);}
    let nostril=length(a-vec3f(0.179,-0.026,0.042))-0.014;
    if nostril<hit.x {hit=vec2f(nostril,4);}
    let eye=length(a-vec3f(0.081,0.023,0.094))-0.015;
    if eye<hit.x {hit=vec2f(eye,5);}
    let horn0=fxRod(a,vec3f(-0.001,0.074,0.074),vec3f(0.031,0.102,0.173))-0.032;
    let horn1=fxRod(a,vec3f(0.031,0.102,0.173),vec3f(0.09,0.144,0.219))-0.029+0.11*(a.x-0.031);
    let horn2=fxRod(a,vec3f(0.09,0.144,0.219),vec3f(0.127,0.228,0.193))-0.022+0.23*(a.y-0.144);
    let ivory=min(horn0,min(horn1,horn2));
    if ivory<hit.x {hit=vec2f(ivory,6);}
    return hit;
}

fn pigment(p:vec3f,n:vec3f,rd:vec3f,id:f32,t:f32)->vec3f{
    let sun=normalize(vec3f(-0.43,0.81,0.57));
    let ochre=vec3f(0.76,0.32,0.11);
    let charcoal=vec3f(0.16,0.094,0.093);
    let gold=vec3f(1.0,0.61,0.17);
    let turquoise=vec3f(0.11,0.86,0.87);
    let grain=fbm3(p*vec3f(62.0,35.0,28.0));
    let dust=0.62+0.51*grain+0.17*noise3(p*174.0);
    let diffuse=0.39+0.69*max(0.0,dot(n,sun));
    let rim=0.23*pow(1.0-abs(dot(n,rd)),2.7);
    var base=ochre;
    var ink=vec3f(0);
    if id==0.0 {
        let leg=1.0-smoothstep(0.059,0.103,p.y);
        base=mix(ochre,charcoal,leg);
        ink+=gold*fxGlow(p.y-0.103,0.003);
    }
    if id==1.0 {
        base=mix(charcoal,ochre,0.28);
        let y=p.y-0.35;
        let r=length(vec2f(p.x-0.073,y));
        let mark=abs(abs(p.x-0.073)-0.56*abs(y));
        let glyph=fxGlow(r-0.059,0.004)+fxGlow(mark,0.0044)*(1.0-smoothstep(0.046,0.053,r));
        let wave=fxGlow(r-0.104+0.009*cos(13.0*atan2(y,p.x-0.073)),0.0029);
        ink=turquoise*glyph+gold*wave*(0.53+0.44*sin(3.3*t));
    }
    if id==2.0 {
        let q=head(p,t);
        base=mix(ochre,charcoal,0.67);
        ink=gold*fxGlow(abs(q.z)-0.032,0.0036);
    }
    if id==3.0 {base=charcoal;}
    if id==4.0 {base=vec3f(0.029,0.013,0.019);}
    if id==5.0 {base=gold;ink=gold*fxGlow(length(n.xy)-0.79,0.19);}
    if id==6.0 {base=vec3f(1.0,0.83,0.54);}
    return base*diffuse*dust+gold*rim+ink;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let turn=fxRotate(-0.31+0.19*cos(time*1.33));
    let shift=vec3f(-0.032,0.022+0.018*cos(13.32*time),0);
    let offset=(ro-shift)/0.95;
    let o=vec3f(turn*offset.xz,offset.y).xzy;
    let d=vec3f(turn*rd.xz,rd.y).xzy;
    let box=boxRange(o,d,vec3f(-0.419,-0.04,-0.287),vec3f(0.47,0.598,0.287));
    var z=box.x;
    var depth=6.0;
    let gold=vec3f(1.0,0.53,0.19);
    var col=fxFloor(ro,rd,gold*0.11,0.39);
    for(var i=0;i<145 && z<box.y;i++){
        let p=o+z*d;
        let hit=bison(p,time);
        if hit.x<0.00034 {
            let e=vec2f(0.00072,-0.00072);
            let n=normalize(e.xyy*bison(p+e.xyy,time).x+e.yyx*bison(p+e.yyx,time).x
                +e.yxy*bison(p+e.yxy,time).x+e.xxx*bison(p+e.xxx,time).x);
            col=pigment(p,n,d,hit.y,time);
            depth=z;
            break;
        }
        z+=hit.x*0.53;
    }
    for(var j=0;j<115;j++){
        let k=f32(j);
        let seed=hash21(vec2f(29,k));
        let f=fract(1.07*time+hash21(vec2f(k,88)));
        let p=vec3f(0.092-0.62*f,0.023+0.92*f*(1.0-f)*seed,(hash21(vec2f(k,7))-0.5)*0.387);
        let hit=fxTrail(o,d,p+vec3f(0.032,0.021-0.042*f,0),p);
        if hit.z<depth {
            let heat=sin(3.14159*f)*(0.32+0.68*seed);
            col+=gold*fxGlow(hit.x,0.0024)*heat*(0.12+hit.y);
            col+=gold*0.053*exp(-hit.x*39.0)*heat;
        }
    }
    return col;
}
