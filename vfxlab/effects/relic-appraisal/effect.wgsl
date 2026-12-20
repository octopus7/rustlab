var<private> loupe:vec3f;

fn lensHandle(p:vec3f)->vec3f {
    let q=p-loupe;
    return vec3f(fxRotate(-0.642)*q.xy,q.z);
}

fn appraiseSurface(p:vec3f)->vec2f {
    let q=lensHandle(p);
    let lens=max(abs(length(q.xy)-0.135)-0.007,abs(q.z)-0.013)-0.004;
    let grip=max(length(q.xz)-0.018,abs(q.y+0.227)-0.081)-0.005;
    let collar=length(vec2f(length(q.xz)-0.022,abs(q.y+0.233)-0.062))-0.005;
    let join=length(q-vec3f(0,-0.143,0))-0.029;
    let x=abs(p.x);
    let y=p.y;
    let a=vec3f(x,y,p.z);
    let carapace=length(vec3f((x-0.068)*0.95,(y+0.048)*0.51,p.z))-0.069;
    let wing=length(vec3f((x-0.163)*0.61,(y-0.031)*1.17,p.z+0.027))-0.082;
    let thorax=length(vec3f(p.x*0.64,(y-0.081)*1.28,p.z))-0.065;
    let head=length(vec3f(p.x,y-0.139,p.z))-0.052;
    let eye=length(vec3f(x-0.029,y-0.15,abs(p.z)-0.043))-0.014;
    let body=length(vec3f(p.x,(y+0.04)*0.38,p.z))-0.064;
    let crown=length(p-vec3f(0,0.226,0))-0.039;
    let ring=length(vec2f(length(vec2f(p.x,y-0.214))-0.062,p.z))-0.008;
    let legA=fxRod(a,vec3f(0.061,0.06,0),vec3f(0.153,0.149,0))-0.012;
    let legB=fxRod(a,vec3f(0.092,-0.096,0),vec3f(0.165,-0.16,0))-0.011;
    let legC=fxRod(a,vec3f(0.165,-0.16,0),vec3f(0.134,-0.209,0))-0.008;
    var hit=vec2f(min(min(collar,join),lens),1);
    if grip<hit.x {hit=vec2f(grip,2);}
    if carapace<hit.x {hit=vec2f(carapace,3);}
    if wing<hit.x {hit=vec2f(wing,4);}
    let gold=min(min(thorax,head),min(min(legA,legB),min(legC,min(body,ring))));
    if gold<hit.x {hit=vec2f(gold,5);}
    if min(crown,eye)<hit.x {hit=vec2f(min(crown,eye),6);}
    return hit;
}

fn appraise(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let gold=vec3f(1.0,0.63,0.18);
    let phase=fract(time*0.191);
    let reveal=smoothstep(0.412,0.546,phase)*(1.0-smoothstep(0.722,0.97,phase));
    loupe=vec3f(0.137*sin(time*1.672)-0.029,0.083+0.065*sin(time*2.38),0.179);
    let jade=vec3f(0.017,0.86,0.66);
    let lapis=vec3f(0.055,0.189,0.704);
    let rust=vec3f(0.44,0.34,0.211);
    let turn=fxRotate(0.34*sin(time*1.419));
    let eye=ro-vec3f(0,0.336,0);
    let xo=turn*eye.xz;
    let xd=turn*rd.xz;
    let eyeLocal=vec3f(xo.x,eye.y,xo.y);
    let rayLocal=vec3f(xd.x,rd.y,xd.y);
    let glassT=fxPlane(eyeLocal,rayLocal,vec3f(0,0,1),loupe.z);
    let hitGlass=eyeLocal+rayLocal*glassT;
    let axis=hitGlass-loupe;
    let radius=length(axis.xy);
    let looking=glassT>0.0 && radius<0.124 && rayLocal.z< -0.11;
    let o=select(eyeLocal,hitGlass,looking);
    let d=select(rayLocal,normalize(rayLocal-axis*1.8),looking);
    var col=fxFloor(ro,rd,mix(lapis,jade,reveal)*0.21,0.341);

    let span=boxRange(o,d,vec3f(-0.353,-0.337,-0.12),vec3f(0.362,0.323,0.219));
    var depth=span.x;
    var last=7.0;
    for(var i=0;i<107 && depth<span.y;i++){
        let p=o+d*depth;
        let hit=appraiseSurface(p);
        if hit.x<0.00036 {
            last=depth;
            let e=vec2f(0.00055,-0.00055);
            let n=normalize(e.xyy*appraiseSurface(p+e.xyy).x+e.yyx*appraiseSurface(p+e.yyx).x+
                            e.yxy*appraiseSurface(p+e.yxy).x+e.xxx*appraiseSurface(p+e.xxx).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.67,0.78,0.48))));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let mat=i32(hit.y);
            col=fxBrass(n,d,gold)+gold*(0.14+0.23*light);
            if mat==2 {
                let v=lensHandle(p);
                col=vec3f(0.44,0.14,0.059)*(0.34+0.63*light+0.34*noise3(v*vec3f(121,9,121)));
            }
            if mat>=3 {
                let metal=col;
                if mat==3 {
                    col=fxBrass(n,d,jade)*0.71+jade*(0.24+0.13*light);
                    let seam=abs(fract((p.y+0.046)*26.0)-0.5);
                    col+=gold*(fxGlow(seam,0.059)+fxGlow(abs(p.x)-0.016,0.0017))*0.63;
                }
                if mat==4 {
                    let v=vec2f(abs(p.x)-0.163,p.y-0.031);
                    col=fxBrass(n,d,lapis)*0.96+lapis*0.31;
                    let line=abs(fract(atan2(v.y,0.16+v.x)*8.0)-0.5);
                    col+=gold*fxGlow(line,0.066)*0.68;
                }
                if mat==6 {col=fxBrass(n,d,vec3f(0.99,0.076,0.096))+vec3f(0.37,0.026,0.063);}
                let weather=fbm3(p*77.0);
                let stone=rust*(0.33+0.54*light+0.48*weather);
                let mud=mix(stone,col,0.071+0.087*smoothstep(0.38,0.59,weather));
                let uncovered=select(reveal,1.0,looking);
                col=mix(mud,col,uncovered);
                col+=metal*rim*0.21;
                let crest=abs(reveal-0.5*p.y-0.51);
                col+=gold*fxGlow(crest,0.027)*(1.0-select(0.0,1.0,looking));
            }
            break;
        }
        depth+=hit.x*0.86;
    }
    if looking {
        let reflection=0.028+0.24*pow(radius/0.124,4.0);
        let stripe=abs(axis.x-0.51*axis.y+0.079);
        col+=jade*reflection+vec3f(0.85,0.91,1.0)*fxGlow(stripe,0.009)*0.22;
    }
    let glint=loupe+vec3f(-0.079,0.11,0.011)-eyeLocal;
    if rayLocal.z<0 {col+=gold*fxStar(glint,rayLocal,0.009);}
    for(var j=0;j<37;j++){
        let k=f32(j);
        let seed=hash21(vec2f(k,6.24));
        let age=fract(time*0.53+seed);
        let xz=fxPolar(2.4*k+age)*(0.19+0.166*age);
        let delta=vec3f(xz.x,0.56*age-0.247,xz.y)-o;
        if dot(delta,d)<last {col+=mix(jade,gold,seed)*fxStar(delta,d,0.0039)*sin(age*3.14159)*reveal;}
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(appraise(ro,normalize(rd+footprint),time) + appraise(ro,normalize(rd-footprint),time));
}
