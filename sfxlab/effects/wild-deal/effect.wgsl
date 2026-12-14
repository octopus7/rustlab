fn cardSuit(p: vec2f, id: i32) -> f32 {
    let q = vec2f(abs(p.x),p.y);
    let diamond = 0.64*(q.x*1.33+abs(q.y)-0.96);
    if id==0 { return diamond; }
    let heart = vec2f(q.x, select(q.y,-q.y,id==1));
    let top = length(heart-vec2f(0.359,0.254))-0.437;
    let bottom = max(0.707*(heart.x-heart.y-0.723),heart.y+0.04);
    let hearts = min(top,bottom);
    if id==4 { return hearts; }
    let stalk = max(abs(q.y+0.61)-0.28, q.x-0.013+q.y*0.325);
    if id==1 {return min(hearts,stalk);}
    if id==3 {
        let upper=length(q-vec2f(0,0.41))-0.389;
        let lower=length(q-vec2f(0.391,-0.119))-0.396;
        return min(min(min(upper,lower),stalk),length(q)-0.23);
    }
    let fold=fxFold(fxRotate(-1.570796)*p,5.0);
    return max(0.565*(fold.x-0.96)+0.825*abs(fold.y),-fold.x);
}

fn cardInk(p: vec2f, front: bool, id: i32, time: f32) -> vec3f {
    let paper=vec3f(0.89,0.815,0.65);
    let brass=vec3f(1.0,0.68,0.26);
    let dark=vec3f(0.029,0.063,0.164);
    let red=vec3f(0.82,0.072,0.168);
    let gold=select(brass,vec3f(0.9,0.49,0.06),front);
    let delta=abs(p)-vec2f(0.729,1.198);
    let r=length(max(delta,vec2f(0.0)))+min(max(delta.x,delta.y),0.0)-0.11;
    let edge=abs(abs(r+0.043)-0.034);
    let style=select(dark,red,id==0 || id==4);
    let ink=select(style,vec3f(0.30,0.11,0.47),id==2);
    var c=select(dark,paper,front);
    if front {
        let mark=cardSuit(p*1.76,id);
        c=mix(ink,c,smoothstep(-0.022,0.022,mark));
        c=mix(c,gold,1.0-smoothstep(0.009,0.038,abs(mark-0.082)));
        c+=gold*fxGlow(length(p)-0.68,0.008)*(0.23+0.18*cos(atan2(p.y,p.x)*16.0));
        let q=select(-p,p,p.y>0.0);
        let corner=cardSuit((q-vec2f(-0.568,1.01))*6.9,id);
        c=mix(ink,c,smoothstep(-0.090,0.09,corner));
        let peak=abs(q.x-0.48)+0.57*abs(q.y-0.997);
        c=mix(c,gold,1.0-smoothstep(0.065,0.098,peak));
        if id==2 {
            c += vec3f(0.24,0.06,0.3)*fxGlow(mark,0.091);
            c += vec3f(1,0.61,0.26)*fxStar(vec3f(p,0),vec3f(0,0,1),0.059);
        }
    } else {
        let tile=fract((p.xy+p.yx*vec2f(1,-1))*2.92);
        let line=min(abs(tile.x-0.5),abs(tile.y-0.5));
        c+=vec3f(0.06,0.18,0.48)*(1.0-smoothstep(0.015,0.08,line));
        let medallion=abs(length(p)-0.49);
        c+=gold*fxGlow(medallion,0.012);
        c+=vec3f(0.22,0.75,1.0)*fxGlow(cardSuit(p*2.6,2),0.045);
    }
    let shimmer=exp(-42.0*pow(abs(p.y+p.x*0.516-1.57*sin(time*1.4+0.34*f32(id))),2.0));
    return mix(c,gold,1.0-smoothstep(0.0,0.023,edge))+0.169*shimmer;
}

fn deal(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let o = ro-fxCenter;
    let spread = 0.12+0.88*smoothstep(-0.97,0.28,-cos(time*1.31));
    var color=fxFloor(ro,rd,vec3f(0.23,0.07,0.053),0.37);
    var depth=12.0;
    for(var i=0;i<5;i++) {
        let n=f32(i)-2.0;
        let turn=0.388*n*spread + 0.12*sin(time*2.1);
        let arc=fxRotate(-turn)*vec2f(0.0,0.404);
        let center=vec3f(arc.x,arc.y-0.33+0.019*sin(time*3.2+n),0.034*n+0.037*sin(n*0.96+time*1.7));
        let tilt=fxRotate(0.29+0.08*sin(n+time*1.9));
        let flip=fxRotate(-0.15*n + 3.14159*(1.0-spread) + 0.12*cos(n*0.7+time));
        let c=vec3f((o-center).x,tilt*(o-center).yz);
        let d=vec3f(rd.x,tilt*rd.yz);
        let a=fxRotate(turn)*c.xy;
        let b=fxRotate(turn)*d.xy;
        let u=flip*vec2f(a.x,c.z);
        let v=flip*vec2f(b.x,d.z);
        let co=vec3f(u.x,a.y,u.y);
        let cd=vec3f(v.x,b.y,v.y);
        let bounds=boxRange(co,cd,vec3f(-0.079,-0.123,-0.0017),vec3f(0.079,0.123,0.0017));
        if bounds.y>bounds.x && bounds.x<depth {
            let p=co+cd*bounds.x;
            let corner=length(max(abs(p.xy)-vec2f(0.068,0.112),vec2f(0)));
            if corner<0.0109 {
                depth=bounds.x;
                let paper=cardInk(p.xy/0.094,p.z>0.0,i,time);
                let rim=vec3f(1.0,0.58,0.18);
                color=select(rim,paper,abs(p.z)>0.00169)*(0.70+0.31*abs(cd.z));
            }
        }
    }
    // A filament follows the fan. Its repeated luminous lozenges turn
    // with the curve in space instead of being drawn on the cards.
    var prev=vec3f(0);
    for(var k=0;k<=49;k++) {
        let age=f32(k)/49.0;
        let angle=(age-0.5)*2.38+0.24*sin(time*1.8);
        let radius=0.292+0.076*spread;
        let pos=vec3f(radius*sin(angle),radius*cos(angle)-0.278,0.125*sin(angle*4.0+time*2.9));
        if k>0 {
            let s=fxTrail(o,rd,prev,pos);
            let flare=0.55+0.45*sin(31.0*age-5.0*time);
            if s.z<depth {
                color+=vec3f(0.91,0.22,0.10)*sin(3.14159*age)*flare*fxGlow(s.x,0.0022);
            }
        }
        prev=pos;
    }
    for(var j=0;j<59;j++) {
        let f=f32(j);
        let age=fract(0.57*time+f*0.618034);
        let angle=2.66*f+age;
        let r=0.108+0.229*hash21(vec2f(f,0.3));
        let delta=vec3f(r*cos(angle),age*0.583-0.279,r*sin(angle))-o;
        if dot(delta,rd)<depth {
            let fade=sin(3.14159*age);
            if j%5==0 {
                color+=vec3f(1,0.62,0.24)*fade*fxStar(delta,rd,0.0047);
            } else {
                color+=vec3f(0.84,0.34,0.19)*fade*fxGlow(fxRay(delta,rd),0.0026);
            }
        }
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(deal(ro, normalize(rd+offset), time) + deal(ro, normalize(rd-offset), time));
}
