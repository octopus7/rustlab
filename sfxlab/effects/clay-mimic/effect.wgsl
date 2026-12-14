fn snap(t:f32)->f32{
    return 0.13+0.65*smoothstep(-0.92,0.65,sin(3.69*t+0.58*sin(t*1.6)));
}
fn lidFrame(p:vec3f,t:f32)->vec3f{
    let hinge=vec3f(0,0.315,-0.177);
    let rel=p-hinge;
    let flip=fxRotate(snap(t));
    return vec3f(rel.x,flip*rel.yz)-vec3f(0,0.016,0.177);
}
fn tooth(p:vec3f)->f32{
    let q=fxFold(p.xz,17.0);
    let lengthY=0.046+0.012*sin(q.z*2.95);
    let cone=length(vec2f(q.x-0.174,q.y))-0.019*(1.0-p.y/lengthY);
    return max(max(cone,-p.y),p.y-lengthY);
}

fn mimic(p:vec3f,t:f32)->vec2f{
    let r=length(p.xz);
    let bowl=length(vec2f(r,p.y-0.18))-0.203;
    let crust=max(max(abs(bowl)-0.009,0.021-p.y),p.y-0.291);
    let toe=max(r-0.119,abs(p.y-0.021)-0.015)-0.005;
    let lip=length(vec2f(r-0.189,p.y-0.281))-0.024;
    let ear=length(vec2f(length(vec2f(abs(p.x)-0.218,p.y-0.183))-0.066,p.z))-0.023;
    var hit=vec2f(min(min(crust,toe),min(ear,lip)),0.0);
    let q=lidFrame(p,t);
    let dome=max(length(q*vec3f(1,1.27,1))-0.208,-q.y);
    let rim=length(vec2f(length(q.xz)-0.189,q.y))-0.023;
    let finial=length(q-vec3f(0,0.165,0))-0.039;
    let pivot=length(vec2f(p.y-0.303,p.z+0.172))-0.036;
    let joint=max(pivot,abs(p.x)-0.072);
    let shell=min(min(dome,rim),min(joint,finial));
    if shell<hit.x {hit=vec2f(shell,1);}
    let nib=tooth(vec3f(fxRotate(0.1848)*p.xz,p.y-0.273).xzy);
    let teeth=min(nib,tooth(vec3f(q.x,-q.y,q.z)));
    if teeth<hit.x {hit=vec2f(teeth,2);}
    let throat=max(r-0.179,abs(p.y-0.252)-0.032);
    if throat<hit.x {hit=vec2f(throat,3);}
    let gaze=vec3f(abs(q.x)-0.078,q.y-0.061,q.z-0.143);
    let eyeball=length(gaze*vec3f(1,1.1,1.24))-0.057;
    let brow=fxRod(gaze,vec3f(-0.04,0.024,0.034),vec3f(0.057,0.056,0.006))-0.014;
    if eyeball<hit.x {hit=vec2f(eyeball,4);}
    if brow<hit.x {hit=vec2f(brow,1);}
    let amount=snap(t);
    let tip=0.067+0.329*amount;
    let bend=clamp(p.z/tip,0.0,1.0);
    let tx=p.x-0.049*bend*bend*sin(t*7.1+3.1*bend);
    let ty=p.y-0.289-amount*0.118*sin(3.8*bend)+0.029*bend;
    let cap=max(0.0,abs(p.z-0.5*tip)-(0.5*tip-0.037));
    let groove=0.008*exp(-tx*tx/0.000085)*smoothstep(0.15,0.26,p.z);
    let tongue=min(length(vec3f(tx,1.98*(ty+groove),cap))-0.047,length(p-vec3f(0,0.291,0.029))-0.057);
    if tongue<hit.x {hit=vec2f(tongue,5);}
    return hit;
}

fn enamel(p:vec3f,n:vec3f,d:vec3f,id:f32,t:f32)->vec3f{
    let q=lidFrame(p,t);
    let local=select(p,q,id==1.0 || id==4.0);
    let key=normalize(vec3f(-0.47,0.75,0.52));
    let shade=0.43+0.61*max(0.0,dot(n,key));
    let glint=pow(max(0.0,dot(reflect(d,n),key)),18.0);
    let rim=pow(1.0-abs(dot(n,d)),3.0);
    let grain=fbm3(local*83.0);
    let scarlet=vec3f(0.74,0.26,0.124);
    let amber=vec3f(1.0,0.64,0.18);
    let ink=vec3f(0.081,0.034,0.061);
    var col=scarlet*(0.71+0.52*grain);
    if id==0.0 || id==1.0 {
        let sector=fxFold(local.xz,18.0);
        let y=select(local.y-0.146,local.y-0.049,id==1.0);
        let wave=abs(sector.y)*1.3;
        let border=abs(y)-0.054;
        let chevron=abs(y-wave+0.018);
        let line=min(abs(border),abs(border+0.009));
        let band=smoothstep(0.174,0.196,length(local.xz));
        col=mix(col,ink,band*(1.0-smoothstep(0.0,0.006,border)));
        col+=amber*(fxGlow(line,0.0026)+fxGlow(chevron,0.0034))*band;
        let plane=select(local.y-0.281,local.y,id==1.0);
        if abs(plane)<0.025 && length(local.xz)>0.165 {
            col=vec3f(0.22,0.061,0.048)+amber*fxGlow(plane,0.006);
        }
    }
    if id==1.0 && q.y<0.004 && length(q.xz)<0.167 {col=ink;}
    if id==2.0 {col=vec3f(1.0,0.89,0.61);}
    if id==3.0 {col=ink*0.5;}
    if id==4.0 {
        let eye=vec2f(abs(q.x)-0.078,q.y-0.061);
        let pupil=length(eye*vec2f(2.46,1));
        let halo=1.0-smoothstep(0.032,0.054,length(eye));
        col=mix(ink,vec3f(0.26,1.32,0.79),halo*smoothstep(0.027,0.036,pupil))/shade;
    }
    if id==5.0 {col=vec3f(0.96,0.133,0.26)*(0.62+0.56*grain);}
    return col*shade+vec3f(1,0.89,0.77)*(0.33*glint+0.16*rim);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let t=time;
    let hop=pow(0.5+0.5*sin(t*3.72+0.22),3.0);
    let turn=fxRotate(0.37*sin(1.86*t));
    let lean=fxRotate(0.11*sin(3.71*t));
    let rel=ro-vec3f(0,0.073*hop,-0.026);
    let u=vec3f(turn*rel.xz,rel.y).xzy;
    let v=vec3f(turn*rd.xz,rd.y).xzy;
    let o=vec3f(lean*u.xy,u.z);
    let d=vec3f(lean*v.xy,v.z);
    let bound=boxRange(o,d,vec3f(-0.33,-0.02,-0.33),vec3f(0.33,0.73,0.43));
    var z=bound.x;
    var col=fxFloor(ro,rd,vec3f(0.22,0.096,0.044),0.36);
    var depth=6.0;
    for(var i=0;i<157 && z<bound.y;i++){
        let p=o+z*d;
        let hit=mimic(p,t);
        if hit.x<0.00039 {
            let e=vec2f(0.00075,-0.00075);
            let n=normalize(e.xyy*mimic(p+e.xyy,t).x+e.yyx*mimic(p+e.yyx,t).x
                +e.yxy*mimic(p+e.yxy,t).x+e.xxx*mimic(p+e.xxx,t).x);
            depth=z;
            col=enamel(p,n,d,hit.y,t);
            break;
        }
        z+=max(0.00022,hit.x*0.49);
    }
    for(var j=0;j<19;j++){
        let k=f32(j);
        let life=fract(time*0.6+hash21(vec2f(k,4)));
        let arc=fxPolar(k*2.39996+life*1.23);
        let q=arc*(0.228+0.179*life);
        let point=vec3f(q.x,0.069+1.92*life*(1.0-life),q.y);
        let axis=normalize(vec3f(cos(t*7.0+k),0.52,sin(t*7.0+k)));
        let hit=fxPlane(ro-point,rd,axis,0.0);
        if hit>0.0 && hit<depth {
            let r=length(ro+rd*hit-point);
            let f=sin(3.14159*life);
            let radius=0.025*f;
            let gold=vec3f(1.0,0.61,0.19);
            if r<radius {
                depth=hit;
                let normal=axis*sign(-dot(axis,rd));
                col=fxBrass(normal,rd,gold)+gold*(0.18+0.65*fxGlow(r-0.72*radius,0.0017));
            }
            col+=gold*0.44*fxStar(point-ro,rd,0.0021)*f;
        }
    }
    return col;
}
