var<private> lever:vec2f;

fn wheelIndex(x:f32)->f32 {
    return clamp(round(x/0.154),-1.0,1.0);
}

fn jackpotSurface(p:vec3f)->vec2f {
    let x=abs(p.x);
    let plinth=fxBox(p-vec3f(0,0.067,0),vec3f(0.271,0.039,0.149))-0.017;
    let trim=fxBox(p-vec3f(0,0.117,0),vec3f(0.273,0.006,0.153))-0.009;
    let back=fxBox(p-vec3f(0,0.289,-0.057),vec3f(0.246,0.145,0.079))-0.022;
    let pillar=fxBox(vec3f(x-0.247,p.y-0.291,p.z),vec3f(0.016,0.149,0.124))-0.013;
    let cornice=fxBox(p-vec3f(0,0.455,0),vec3f(0.268,0.009,0.147))-0.011;
    let cap=max(length(vec2f(p.x*0.71,p.y-0.389))-0.191,abs(p.z)-0.106)-0.008;
    let crown=max(abs(length(vec2f(p.x*0.71,p.y-0.389))-0.18)-0.007,abs(p.z)-0.116);
    let knob=vec3f(0.355,lever);
    let pivot=vec3f(0.355,0.223,0.0);
    let axle=fxRod(p,vec3f(0.249,0.223,0),pivot)-0.024;
    let bar=fxRod(p,pivot,knob)-0.011;
    let ball=length(p-knob)-0.038;
    let bulb=round(p.y/0.052)*0.052;
    let row=length(vec3f(x-0.246,p.y-clamp(bulb,0.156,0.416),p.z-0.134))-0.014;
    let j=wheelIndex(p.x);
    let reel=p.x-j*0.154;
    let r=length(p.yz-vec2f(0.289,0.019));
    let drum=max(abs(reel)-0.065,r-0.144)-0.005;
    let rail=max(abs(abs(reel)-0.07)-0.005,r-0.153);
    var hit=vec2f(min(min(plinth,back),min(pillar,cap)),1);
    let gold=min(min(cornice,trim),min(min(crown,rail),min(axle,bar)));
    if gold<hit.x {hit=vec2f(gold,2);}
    if drum<hit.x {hit=vec2f(drum,3);}
    if ball<hit.x {hit=vec2f(ball,4);}
    if row<hit.x {hit=vec2f(row,5);}
    return hit;
}

fn jackpot(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let gold=vec3f(1.0,0.63,0.18);
    let phase=fract(time*0.241);
    let pull=smoothstep(0.0,0.081,phase)*(1.0-smoothstep(0.083,0.162,phase));
    lever=vec2f(0.223,0.0)+0.181*fxPolar(0.17+1.38*pull);
    let win=smoothstep(0.381,0.412,phase)*(1.0-smoothstep(0.826,0.97,phase));
    let crimson=vec3f(0.93,0.075,0.084);
    let teal=vec3f(0.018,0.217,0.235);
    let turn=fxRotate(0.31*sin(1.43*time));
    let eye=ro-vec3f(0);
    let xo=turn*eye.xz;
    let xd=turn*rd.xz;
    let o=vec3f(xo.x,eye.y,xo.y);
    let d=vec3f(xd.x,rd.y,xd.y);
    var col=fxFloor(ro,rd,mix(teal,gold,0.53*win)*0.34,0.341);
    let floorT=fxPlane(o,d,vec3f(0,1,0),0.0);
    if floorT>0.0 {
        let q=abs((o+d*floorT).xz)-vec2f(0.283,0.153);
        col*=0.22+0.78*smoothstep(-0.01,0.058,max(q.x,q.y));
    }
    let span=boxRange(o,d,vec3f(-0.31,0,-0.178),vec3f(0.404,0.616,0.232));
    var depth=span.x;
    var last=7.0;
    for(var i=0;i<91 && depth<span.y;i++){
        let p=o+d*depth;
        let hit=jackpotSurface(p);
        if hit.x<0.00036 {
            last=depth;
            let e=vec2f(0.00055,-0.00055);
            let n=normalize(e.xyy*jackpotSurface(p+e.xyy).x+e.yyx*jackpotSurface(p+e.yyx).x+
                            e.yxy*jackpotSurface(p+e.yxy).x+e.xxx*jackpotSurface(p+e.xxx).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.67,0.78,0.48))));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let mat=i32(hit.y);
            col=fxBrass(n,d,gold)+gold*(0.14+0.23*light);
            if mat==1 {
                col=fxBrass(n,d,teal)+teal*0.36;
                if p.y>0.467 && abs(p.z)>0.108 {
                    let k=round(p.x/0.074);
                    let q=vec2f(p.x-k*0.074,p.y-0.52+0.022*abs(k));
                    let point=fxFold(fxRotate(-0.314159)*q,5.0);
                    let star=0.48*point.x+abs(point.y)-0.022+abs(k)*0.004;
                    if star<0 && abs(k)<2 && abs(p.z)>0.111 {col=mix(col,gold,0.75)+gold*win;}
                    col+=gold*fxGlow(star,0.0015)*0.51;
                }
                if p.y<0.119 {
                    col+=gold*fxGlow(abs(p.y-0.066)-0.028,0.002)*0.59;
                    if p.z>0.157 {
                        let slot=length(vec2f(max(abs(p.x)-0.125,0.0),p.y-0.066))-0.014;
                        if slot<0 {col*=0.18;}
                        col+=gold*fxGlow(slot,0.002);
                    }
                }
                if p.y>0.131 && p.y<0.439 && (p.z < -0.138 || abs(p.x)>0.269) {
                    let q=vec2f(select(p.z,p.x,p.z < -0.138),p.y-0.283);
                    let clover=length(fxFold(q,4.0).xy-vec2f(0.035,0.0))-0.034;
                    let ring=abs(length(q)-0.087)-0.005;
                    let gem=abs(q.x)+abs(q.y)-0.142;
                    col+=gold*(0.54*fxGlow(clover,0.002)+0.63*fxGlow(ring,0.0014)+0.39*fxGlow(gem,0.0016));
                    if clover<0.0 {col+=vec3f(0.008,0.32,0.094);}
                }
            }
            if mat==3 {
                let j=wheelIndex(p.x);
                let progress=smoothstep(0.061,0.331+j*0.065,phase);
                let rot=(3.0+j)*fxTau*(1.0-progress);
                let facing=fxFold(fxRotate(rot)*vec2f(p.z-0.019,p.y-0.289),8.0);
                let tile=i32(round(facing.z))%4;
                let q=vec2f(p.x-j*0.154,facing.y);
                let star=fxFold(fxRotate(-0.314159)*q,5.0);
                let sun=0.49*star.x+abs(star.y)-0.024;
                let gem=abs(q.x)+abs(q.y)*0.8-0.033;
                let coin=length(q)-0.033;
                let clover=length(fxFold(q,4.0).xy-vec2f(0.019,0.0))-0.019;
                let symbol=select(select(sun,gem,tile==1),select(coin,clover,tile==3),tile>1);
                let ink=select(select(crimson,vec3f(0.056,0.34,0.98),tile==1),select(gold,vec3f(0.0,0.65,0.22),tile==3),tile>1);
                col=vec3f(0.98,0.86,0.67)*(0.71+light*0.39)*(0.43+0.57*max(0.0,n.z));
                col=mix(col,teal*0.44,1.0-smoothstep(0.002,0.004,symbol));
                if symbol<0.0 {col=ink*(0.61+light*0.24+0.7*win)+ink*fxGlow(symbol,0.0016);}
                col*=1.0-0.61*smoothstep(0.054,0.057,abs(q.y));
            }
            if mat==4 {col=fxBrass(n,d,crimson)+crimson*0.24;}
            if mat==5 {col=gold*(0.56+win+0.26*sin(18.0*time+34.0*p.y))+vec3f(0.29*rim);}
            break;
        }
        depth+=hit.x*0.85;
    }
    for(var i=0;i<42;i++){
        let k=f32(i);
        let seed=hash21(vec2f(1.18,k));
        let a=fract(time*0.82+seed);
        let v=fxPolar(k*2.3999);
        let q=v*(0.143+0.29*a);
        let delta=vec3f(q.x,0.53+0.64*a-1.14*a*a,q.y)-o;
        if dot(delta,d)<last {col+=gold*fxStar(delta,d,0.002+0.005*seed)*win*sin(a*3.14159);}
    }
    for(var i=0;i<12;i++){
        let x=select(-0.246,0.246,i>5);
        let y=0.156+0.052*f32(i%6);
        let q=vec3f(x,y,0.134)-o;
        if dot(q,d)<last+0.018 {col+=gold*fxStar(q,d,0.009)*win*max(0.0,sin(18.0*time+34.0*y));}
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(jackpot(ro,normalize(rd+footprint),time) + jackpot(ro,normalize(rd-footprint),time));
}
