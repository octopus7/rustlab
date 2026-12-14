var<private> rise:f32;
var<private> rocking:mat2x2f;

fn vessel(p:vec3f)->vec3f {
    let v=p-vec3f(0,0.387+0.079*rise,0);
    return vec3f(rocking*v.xy,v.z);
}

fn guildMark(v:vec2f)->f32 {
    let x=abs(v.x);
    let y=v.y;
    return max(max(x-0.071,y-0.077),max(-0.084-y+0.67*x,x+0.62*y-0.106));
}

fn skyportSurface(p:vec3f)->vec2f {
    let q=vessel(p);
    let y=q.y;
    let r=length(q.xz);
    let panel=fxFold(q.xz,12.0);
    let angle=atan2(panel.y,panel.x);
    let pleat=0.041*r*cos(12.0*angle);
    let skin=length(vec3f(q.x,0.891*y,q.z))-0.183-0.161*y-pleat;
    let envelope=max(skin,-0.164-y);
    var hit=vec2f(envelope*0.73,1);
    let seal=guildMark(vec2f(q.x,q.y-0.027));
    let seam=max(length(vec2f(skin,abs(panel.y)-0.26795*panel.x))-0.003,-seal);
    let crown=max(skin-0.005,0.224-y);
    let neck=length(vec2f(r-0.056,y+0.163))-0.012;
    let belt=max(skin-0.004,abs(y+0.076)-0.007);
    let v=fxFold(fxRotate(0.785398)*q.xz,4.0);
    let rope=fxRod(vec3f(v.x,y,v.y),vec3f(0.051,-0.157,0),vec3f(0.096,-0.298,0))-0.0046;
    let cord=fxRod(vec3f(v.x,y,v.y),vec3f(0.105,-0.106,0),vec3f(0.098,-0.29,0))-0.003;
    let burner=length(vec2f(r-0.034,y+0.232))-0.007;
    let lamp=length(vec3f(q.x,0.61*(y+0.204),q.z))-0.029;
    let box=fxBox(q-vec3f(0,-0.326,0),vec3f(0.066+0.12*(y+0.326),0.041,0.066+0.12*(y+0.326)))-0.008;
    let inside=fxBox(q-vec3f(0,-0.289,0),vec3f(0.06,0.064,0.06));
    let wicker=max(box,-inside);
    let lip=fxBox(q-vec3f(0,-0.284,0),vec3f(0.074,0.004,0.074))-0.006;
    let rim=max(lip,-inside);
    let brass=min(min(seam,crown),min(min(neck,belt),min(burner,rim)));
    if brass<hit.x {hit=vec2f(brass,2);}
    if min(rope,cord)<hit.x {hit=vec2f(min(rope,cord),3);}
    if wicker<hit.x {hit=vec2f(wicker,4);}
    if lamp<hit.x {hit=vec2f(lamp,5);}
    return hit;
}

fn skyport(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let gold=vec3f(1.0,0.63,0.18);
    let phase=fract(time*0.174);
    let launch=smoothstep(0.03,0.394,phase)*(1.0-smoothstep(0.709,0.97,phase));
    rise=launch*(0.879+0.103*sin(time*3.03));
    rocking=fxRotate(-0.091*sin(2.33*time));
    let jade=vec3f(0.024,0.606,0.456);
    let ivory=vec3f(1.0,0.897,0.655);
    let cloud=vec3f(0.78,0.91,1.0);
    let indigo=vec3f(0.05,0.146,0.259);
    let oak=vec3f(0.73,0.352,0.094);
    let turn=fxRotate(0.29*sin(time*1.731));
    let eye=ro-vec3f(0);
    let xo=turn*eye.xz;
    let xd=turn*rd.xz;
    let o=vec3f(xo.x,eye.y,xo.y);
    let d=vec3f(xd.x,rd.y,xd.y);
    var col=fxFloor(ro,rd,mix(indigo,jade,0.31)*0.49,0.341);

    let span=boxRange(o,d,vec3f(-0.239,0,-0.209),vec3f(0.239,0.75,0.209));
    var depth=span.x;
    var last=7.0;
    for(var i=0;i<113 && depth<span.y;i++){
        let p=o+d*depth;
        let hit=skyportSurface(p);
        if hit.x<0.00036 {
            last=depth;
            let e=vec2f(0.00055,-0.00055);
            let n=normalize(e.xyy*skyportSurface(p+e.xyy).x+e.yyx*skyportSurface(p+e.yyx).x+
                            e.yxy*skyportSurface(p+e.yxy).x+e.xxx*skyportSurface(p+e.xxx).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.67,0.78,0.48))));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let mat=i32(hit.y);
            col=fxBrass(n,d,gold)+gold*(0.14+0.23*light);
            let q=vessel(p);
            if mat==1 {
                let panel=fxFold(q.xz,12.0);
                let tint=select(jade,ivory,i32(round(panel.z))%2==1);
                col=tint*(0.57+0.39*light+0.073*noise3(q*208.0))+tint*rim*0.26;
                let xy=vec2f(q.x,q.y-0.027);
                let mark=guildMark(xy);
                if mark<0 {
                    col=indigo*(0.71+0.47*light);
                    let wing=fxFold(xy,8.0);
                    let compass=0.37*wing.x+abs(wing.y)-0.022+0.009*(wing.z%2.0);
                    if compass<0 {col=gold*(0.72+0.33*light+0.39*select(0.0,1.0,wing.y>0.0));}
                }
                col+=gold*fxGlow(mark,0.0027);
                let garland=q.y+0.027+0.043*cos(6.0*atan2(panel.y,panel.x));
                if mark>0.003 {col+=gold*fxGlow(garland,0.0018)*0.69;}
            }
            if mat==3 {col=gold*(0.46+0.47*light);}
            if mat==4 {
                let side=select(q.z,q.x,abs(n.z)>abs(n.x));
                let u=side*76.0;
                let v=q.y*121.0;
                let weave=cos(u*3.14159)*cos(v*3.14159);
                let tilt=abs(fract(v+0.108*cos(u*3.14159))-0.5);
                col=oak*(0.53+0.48*light+0.22*weave)*(0.47+0.61*smoothstep(0.02,0.213,tilt));
                if abs(n.y)<0.41 {
                    col*=0.59+0.41*smoothstep(0.01,0.12,abs(fract(u)-0.5));
                }
                col+=gold*fxGlow(q.y+0.357,0.0027)*0.64;
            }
            if mat==5 {col=gold*(1.09+0.39*launch)+vec3f(0.34,0.37,0.21);}
            break;
        }
        depth+=hit.x*0.82;
    }
    let lamp=vec3f(fxRotate(0.091*sin(2.33*time))*vec2f(0,-0.202),0)+vec3f(0,0.387+0.079*rise,0)-o;
    if dot(lamp,d)<last+0.046 {col+=gold*fxStar(lamp,d,0.021)*(0.46+0.31*launch);}
    for(var j=0;j<18;j++){
        let k=f32(j);
        let seed=hash21(vec2f(k,8.1));
        let age=fract(0.18*time+seed);
        let c=vec3f(0.39-0.78*age,0.074+0.038*cos(k*2.4),0.228*sin(k*4.73));
        let delta=c-o;
        let width=0.038+0.044*seed;
        let t=dot(delta,d);
        let r=fxRay(delta,d)/width;
        if t<last && r<1.37 {
            let h=fbm3((o+d*t-c)*27.0+vec3f(k,time*0.12,0));
            let puff=1.0-smoothstep(0.44,1.14,r+0.38*(h-0.46));
            col=mix(col,cloud*(0.32+0.54*h),puff*launch*sin(3.14159*age)*0.72);
        }
    }
    for(var i=0;i<41;i++){
        let k=f32(i);
        let seed=hash21(vec2f(k,4.01));
        let age=fract(0.48*time+seed);
        let v=fxPolar(k*2.4);
        let a=vec3f(0.374-0.72*age,0.213+0.172*v.x,0.28*v.y);
        let b=a+vec3f(0.062,0,0);
        let line=fxTrail(o,d,b,a);
        if line.z<last {col+=mix(cloud,gold,seed)*fxGlow(line.x,0.0014)*line.y*launch*sin(3.14159*age);}
    }

    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(skyport(ro,normalize(rd+footprint),time) + skyport(ro,normalize(rd-footprint),time));
}
