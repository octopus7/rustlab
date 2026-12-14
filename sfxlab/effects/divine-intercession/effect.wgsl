const pearl=vec3f(0.68,0.82,0.96);
const gold=vec3f(1.0,0.57,0.11);
const violet=vec3f(0.98,0.043,0.14);
const sapphire=vec3f(0.061,0.19,0.41);

fn hand(p:vec3f,grip:f32)->vec2f {
    let q=vec3f(abs(p.x),p.y,p.z);
    let pivot=vec3f(0.17+0.042*(1.0-grip),0.225,0.015);
    let tilt=fxRotate(-0.23+0.46*grip);
    let a=tilt*(q.xy-pivot.xy);
    let angle=fxRotate(-0.92);
    let b=angle*vec2f(a.x,q.z-pivot.z);
    let h=vec3f(b.x,a.y,b.y);
    let palm=(length(vec3f(h.x*0.95,h.y*0.77,h.z*1.69))-0.083)*0.59;
    let heel=length((h+vec3f(0,0.068,0))*vec3f(0.89,0.73,1.38))-0.056;
    let wrist=max(length(h.xz)-0.049,abs(h.y+0.128)-0.052);
    var skin=min(min(palm,heel*0.72),wrist);
    let thumbBase=vec3f(-0.048,-0.023,0.018);
    let thumbMid=vec3f(-0.103,0.012,0.049+0.023*grip);
    let thumbTip=thumbMid+vec3f(-0.011,0.062,0.017+0.015*grip);
    skin=min(skin,fxRod(h,thumbBase,thumbMid)-0.028);
    skin=min(skin,fxRod(h,thumbMid,thumbTip)-0.022);
    var jewelry=1.0;
    for(var j=0;j<4;j++){
        let f=f32(j);
        let len=select(select(0.151,0.164,j==1),0.116,j==3);
        let start=vec3f((f-1.5)*0.038,0.058-0.007*abs(f-1.15),0);
        let spread=(f-1.4)*(1.0-grip*0.63);
        let curl=0.11+0.51*grip+0.043*f;
        let mid=start+vec3f(0.009*spread,0.49*len*cos(curl),0.49*len*sin(curl));
        let bend=mid+vec3f(0.007*spread,0.294*len*cos(1.76*curl),0.294*len*sin(1.76*curl));
        let tip=bend+vec3f(0.003*spread,0.219*len*cos(2.57*curl),0.219*len*sin(2.57*curl));
        let r=select(0.0184,0.0155,j==3);
        skin=min(skin,fxRod(h,start,mid)-r);
        skin=min(skin,fxRod(h,mid,bend)-0.91*r);
        skin=min(skin,fxRod(h,bend,tip)-0.82*r);
        if j==2 {
            let n=normalize(mid-start);
            let v=h-mix(mid,start,0.43);
            jewelry=length(vec2f(length(v-n*dot(n,v))-0.018,dot(n,v)))-0.004;
        }
    }
    let r=length(h.xz);
    let bracelet=length(vec2f(r-0.056,abs(h.y+0.122)-0.017))-0.008;
    let band=max(abs(h.y+0.122)-0.015,r-0.059);
    let bell=max(abs(h.y+0.172)-0.029,r-0.062+0.47*(h.y+0.151));
    let edge=length(vec2f(r-0.082,h.y+0.198))-0.006;
    let metal=min(min(edge,jewelry),bracelet);
    var hit=vec2f(skin,1);
    if metal<hit.x {hit=vec2f(metal,2);}
    if min(band,bell)<hit.x {hit=vec2f(min(band,bell),3);}
    return vec2f(hit.x*0.77,hit.y);
}

fn intercede(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let spin=fxRotate(0.29*sin(1.47*t));
    let a=spin*ro.xz;
    let b=spin*rd.xz;
    let o=vec3f(a.x,ro.y-0.027,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let phase=fract(t/4.89);
    let grip=smoothstep(0.12,0.39,phase)*(1.0-smoothstep(0.57,0.87,phase));
    let lift=smoothstep(0.55,0.94,phase);
    let color=smoothstep(0.33,0.49,phase)*(1.0-smoothstep(0.87,1.0,phase));
    let core=vec3f(0,0.513-0.231*smoothstep(0.04,0.38,phase)+0.231*lift,0.035);
    let tint=mix(violet,gold,color*color);
    var col=fxFloor(ro,rd,tint*0.14,0.31);
    var depth=7.0;
    let zone=boxRange(o,d,vec3f(-0.38,-0.021,-0.204),vec3f(0.38,0.48,0.224));
    var k=zone.x;
    for(var j=0;j<104 && k<zone.y;j++){
        let p=o+d*k;
        let hit=hand(p,grip);
        if hit.x<0.00044 {
            depth=k;
            let e=vec2f(0.00054,-0.00054);
            let n=normalize(e.xyy*hand(p+e.xyy,grip).x+e.yyx*hand(p+e.yyx,grip).x
                           +e.yxy*hand(p+e.yxy,grip).x+e.xxx*hand(p+e.xxx,grip).x);
            let light=normalize(core-p);
            let rim=pow(1.0-abs(dot(n,d)),2.3);
            let fromOrb=0.18+0.82*max(dot(n,light),0.0);
            let sky=max(0.0,dot(n,normalize(vec3f(-0.4,0.8,0.41))));
            col=pearl*(0.19+0.39*sky+0.27*rim)+0.15*fxBrass(n,d,pearl);
            if hit.y>1.5 {col=fxBrass(n,d,gold)+gold*0.081;}
            if hit.y>2.5 {col=fxBrass(n,d,sapphire);}
            col+=tint*fromOrb*exp(-8.1*length(p-core))*2.47;
            break;
        }
        k+=hit.x*0.83;
    }
    let shell=fxBall(o-core,d,0.151);
    var hit=shell.x;
    let spinGem=fxRotate(1.7*t);
    for(var i=0;i<73 && hit<min(depth,shell.y);i++){
        let p=o+d*hit-core;
        let q=spinGem*p.xz;
        let f=fxFold(q,7.0);
        let side=f.x+0.62*abs(p.y)-0.078+0.028*grip;
        let tooth=abs(f.y)+abs(p.y+0.018*cos(f.z*2.692))+0.53*f.x-0.067;
        let dist=min(side,tooth);
        if dist<0.00041 {
            let band=fxGlow(abs(f.y)-0.481*f.x,0.0016);
            let horizontal=fxGlow(p.y,0.0024);
            let facet=0.23+0.19*cos(f.z*1.94+1.26*sign(p.y));
            col=vec3f(0.053,0.013,0.081)+tint*(facet+band+horizontal);
            if tooth<side {col=tint*(0.29+0.75*step(0.0,p.y))*0.59;}
            depth=hit;
            break;
        }
        hit+=0.45*dist;
    }
    if shell.y>shell.x && shell.x<depth {
        let p=o+d*shell.x-core;
        let local=fxFold(fxRotate(t*0.42)*p.xz,10.0);
        let line=abs(abs(p.y)-0.079);
        let seam=abs(local.y);
        let edge=pow(1.0-abs(dot(d,normalize(p))),2.5);
        let crest=abs(abs(p.y)*0.5+seam-0.025);
        let ward=0.62*fxGlow(min(seam,line),0.0015)+0.62*fxGlow(crest,0.0014);
        col+=gold*(ward+edge)*grip;
        col+=sapphire*grip*0.27;
    }
    for(var j=0;j<52;j++){
        let f=f32(j);
        let v=fxPolar(f*2.39+0.7*t);
        let u=fract(f*0.618034+t*0.5);
        let radius=0.084+u*(0.113+0.113*color);
        let p=core+vec3f(v.x*radius,v.y*radius*(0.97-0.53*smoothstep(0.29,0.54,core.y)),0.12*cos(f*0.843)*u);
        let line=fxTrail(o,d,p,mix(p,core,0.124));
        if line.z<depth {
            col+=tint*fxGlow(line.x,0.0027)*sin(u*3.14159)*(1.0-line.y*0.7);
        }
    }
    let shine=exp(-21.0*abs(phase-0.48));
    let spark=core+vec3f(0,0,0.071);
    if dot(spark-o,d)<depth+0.064 {col+=gold*shine*fxStar(spark-o,d,0.017);}
    let disc=fxPlane(o-core,d,vec3f(0,0,1),-0.068);
    if disc>0.0 && disc<depth {
        let q=(o+d*disc-core).xy;
        let f=fxFold(fxRotate(t*0.51)*q,12.0);
        let r=length(q);
        let tick=abs(abs(f.x-0.144)*0.48+abs(f.y)-0.011);
        let mark=min(tick,abs(r-0.114));
        col+=gold*fxGlow(mark,0.0018)*(0.23+0.47*grip);
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let v=(dpdx(rd)-dpdy(rd))*0.24;
    return 0.5*(intercede(ro,normalize(rd+v),time)+intercede(ro,normalize(rd-v),time));
}
