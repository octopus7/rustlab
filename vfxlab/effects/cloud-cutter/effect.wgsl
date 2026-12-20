// Paired silk envelopes and swept outriggers share a central courier cabin.
// Everything below is local to the gently pitching airship.
fn airship(p:vec3f,t:f32)->vec2f {
    let y=p.y-0.093;
    let x=p.x+0.046;
    let lateral=abs(p.z)-.139;
    let polar=length(vec2f(y,lateral));
    let circle=length(vec2f(x*0.294,polar));
    let envelope=0.81*(circle-0.097);
    let angle=atan2(lateral,y);
    let rib=0.8*(circle-0.098+0.0025*abs(sin(angle*6)));
    let belt=min(abs(abs(x)-0.18)-0.009,abs(abs(x)-.273)-.005);
    let hoops=max(envelope-0.002,max(belt,-envelope-0.003));
    let cord=fxRod(vec3f(abs(x),p.y,abs(p.z)),vec3f(0.132,-0.166,0.047),vec3f(0.175,0.068,0.190))-0.004;
    let cap=max(abs(x)-0.346,polar-0.028);
    let base=fxBox(vec3f(x,p.y+0.206,p.z),vec3f(0.153,0.048,0.051))-0.009;
    let rail=fxBox(vec3f(x,p.y+0.157,p.z),vec3f(0.174,0.005,0.065))-0.004;
    let cabin=fxBox(vec3f(x+0.013,p.y+0.125,p.z),vec3f(0.084,0.033,0.04))-0.003;
    let roof=fxBox(vec3f(x+0.013,p.y+0.092,p.z),vec3f(0.098,0.006,0.05))-0.003;
    let slot=clamp(round((x+0.014)/0.049),-1.0,1.0);
    let pane=fxBox(vec3f(x+0.014-slot*0.049,p.y+0.127,p.z),vec3f(0.017,0.014,0.043));
    let dowel=fxRod(p,vec3f(0.136,-0.196,0),vec3f(0.261,-0.196,0))-0.016;
    let rotor=fxRotate(-13.0*t)*vec2f(p.y+0.196,p.z);
    let spokes=fxFold(rotor,5.);
    let fan=fxBox(vec3f(p.x-.242,spokes.xy)-vec3f(0,.066,0),vec3f(.006,.048,.012))-.003;
    let shroud=max(abs(p.x-.245)-.022,abs(length(rotor)-.12)-.007)-.002;
    let turn=length(vec2f(p.x-.27,length(rotor)-.12))-.003;
    let outrigger=abs(p.z);
    let wing=fxBox(vec3f(x-.029-.38*outrigger,p.y+.05-.22*outrigger,outrigger),vec3f(.082-.145*outrigger,.006,.318))-.004;
    let band=fxBox(vec3f(x+.025-.48*outrigger,p.y+.05-.22*outrigger,outrigger),vec3f(.009,.009,.320));
    let bridge=fxBox(vec3f(abs(x)-.129,p.y-.063,p.z),vec3f(.018,.018,.154))-.008;
    let spar=fxRod(vec3f(x,p.y,outrigger),vec3f(.059,-.153,.058),vec3f(.141,.01,.287))-.005;
    let braces=fxRod(vec3f(p.x,p.y,outrigger),vec3f(.115,-.174,.045),vec3f(.239,-.114,.081))-.008;
    let prism=length(vec3f(x-.15,p.y-.021,outrigger-.318))-.012;
    let terminal=length(vec3f(p.x-0.264,p.y+0.196,p.z))-0.023;
    let stabilizer=0.68*fxBox(vec3f(x-0.221-abs(y)*0.29,abs(y)-0.093,lateral),vec3f(0.065-abs(y)*0.118,0.066,0.005))-0.006;
    let window=length(vec3f(x-0.071*clamp(round(x/0.071),-1.0,1.0),p.y+0.206,abs(p.z)-0.057));
    let bevel=window-0.025;
    let lamp=length(vec3f(x-0.071*clamp(round(x/0.071),-1.0,1.0),p.y+0.206,abs(p.z)-0.073))-0.016;
    var obj=vec2f(min(base,min(cabin,min(stabilizer,wing))),1);
    if rib<obj.x {obj=vec2f(rib,2);}
    let metal=min(min(min(hoops,cord),min(cap,rail)),min(min(roof,dowel),min(bevel,fan)));
    let frameMetal=min(min(spar,braces),min(metal,min(min(bridge,band),shroud)));
    if frameMetal<obj.x {obj=vec2f(frameMetal,3);}
    let glass=min(min(prism,turn),min(terminal,min(lamp,pane)));
    if glass<obj.x {obj=vec2f(glass,4);}
    return obj;
}

fn shade(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let turn=fxRotate(0.39*sin(t*1.09));
    let tilt=fxRotate(0.086*cos(t*1.6)-0.078);
    let origin=ro-fxCenter-vec3f(0,0.03*sin(t*1.81),0);
    let v=turn*origin.xz;
    let u=turn*rd.xz;
    let o=vec3f(tilt*vec2f(v.x,origin.y),v.y);
    let d=vec3f(tilt*vec2f(u.x,rd.y),u.y);
    let span=boxRange(o,d,vec3f(-0.42,-0.36,-0.34),vec3f(0.33,0.305,0.34));
    var dist=span.x;
    var limit=8.0;
    let blue=vec3f(0.12,0.78,1.0);
    let gold=vec3f(1.0,0.56,0.20);
    var col=studio(rd)+vec3f(0.018,0.037,0.077);
    for(var i=0;i<148 && dist<span.y;i++){
        let p=o+d*dist;
        let h=airship(p,t);
        if h.x<0.00046 {
            let e=vec2f(0.00062,-0.00062);
            let n=normalize(e.xyy*airship(p+e.xyy,t).x+e.yxy*airship(p+e.yxy,t).x
                      +e.yyx*airship(p+e.yyx,t).x+e.xxx*airship(p+e.xxx,t).x);
            let key=max(dot(n,normalize(vec3f(-0.46,0.72,0.52))),0.0);
            col=fxBrass(n,d,select(vec3f(0.23,0.13,0.11),gold,h.y==3.0));
            if h.y==2 {
                let a=atan2(abs(p.z)-.139,p.y-0.093);
                let weave=0.78+0.32*noise3(p*246.0);
                let seam=abs(sin(a*6));
                let night=vec3f(.033,.095,.25);
                let peacock=vec3f(.032,.48,.46);
                let fold=fract(a*6./fxTau);
                let chevron=smoothstep(.23,.37,fract((p.x+.025*cos(a*6.))*8.));
                col=mix(night,peacock,.21+.58*chevron+.18*sin(a*6.))*(.48+.72*key)*weave;
                let stripe=abs(fract((p.x+.025*cos(a*6.))*8.)-.33);
                col+=gold*.48*fxGlow(stripe,.026)*smoothstep(.08,.33,fold);
                col+=gold*fxGlow(seam,0.09)*0.55;
            }
            if h.y==1 && abs(p.y-0.093)>0.073 && p.y > -0.13 && p.x>0.105 {
                let q=vec2f(p.x-0.175-abs(p.y-0.093)*0.29,abs(p.y-0.093)-0.118);
                let mark=min(abs(abs(q.x)+abs(q.y)-0.032),abs(abs(q.y)-0.043));
                col=vec3f(.015,.31,.34)*(0.48+key)+gold*fxGlow(mark,0.0026);
            }
            if h.y==1 && abs(p.z)>.19 {
                let edge=min(abs(abs(p.z)-.30),abs(abs(p.z)-.263));
                col=fxBrass(n,d,vec3f(1.18,.36,.125))+.08*gold+gold*.77*fxGlow(edge,.004);
            }
            if h.y==1 && abs(p.y+0.206)<0.06 {
                let grain=0.68+0.39*noise3(p*vec3f(37,450,180));
                col=col*grain+gold*fxGlow(abs(p.y+0.206)-0.039,0.0019)*0.69;
            }
            if h.y==4 {col=select(vec3f(1.0,0.77,0.31),blue,p.y< -0.17);}
            limit=dist;
            break;
        }
        dist+=h.x*0.81;
    }
    for(var k=0;k<2;k++){
        let wingtip=vec3f(.104,.021,select(-.318,.318,k==1))-o;
        if dot(wingtip,d)<limit+.015{
            col+=gold*.62*fxStar(wingtip,d,.005)*(.56+.44*cos(4.2*t));
        }
    }
    let engine=vec3f(0.265,-0.196,0)-o;
    if dot(engine,d)<limit+0.025 {col+=blue*fxStar(engine,d,0.016);}
    for(var i=0;i<56;i++){
        let j=f32(i);
        let age=fract(j*0.618+1.93*t);
        let r=0.011+0.063*age*hash21(vec2f(j,7));
        let ring=fxPolar(j*2.3-12*age)*r;
        let vfx=vec3f(0.268+0.194*age,-0.196+ring.x,ring.y)-o;
        if dot(vfx,d)<limit {col+=blue*fxGlow(fxRay(vfx,d),0.006)*(1.0-age)*0.49;}
    }
    let clouds=boxRange(o,d,vec3f(-0.59,-0.44,-0.43),vec3f(0.59,-0.23,0.49));
    let ds=(min(limit,clouds.y)-clouds.x)/22.0;
    if ds>0 {
        var fog=0.0;
        for(var i=0;i<22;i++){
            let p=o+d*(clouds.x+ds*(0.5+f32(i)));
            let vapor=fbm3(p*12-vec3f(t*1.6,0,0));
            let m=length((p-vec3f(0,-0.337,0))*vec3f(1.0,4.1,1.39));
            fog+=ds*(1.0-smoothstep(0.16,0.48,m))*smoothstep(0.42,0.71,vapor);
        }
        col+=vec3f(0.31,0.46,0.64)*fog*3.4;
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
