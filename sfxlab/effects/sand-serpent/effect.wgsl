// Cross-sections along the swaying spine. The hood and head follow the
// neck, while the lower end stays rooted in the sand.
fn spine(y: f32,time: f32) -> vec2f {
    let weight=smoothstep(0.11,0.56,y);
    return vec2f(0.085*sin(2.07*time-4.6*y)*weight,0.057*sin(8.2*y+1.7*time)*weight);
}

fn rising(p: vec3f,time: f32,crest: f32) -> vec3f {
    let u=p.xz-spine(min(p.y,crest),time);
    let q=fxRotate(0.29*sin(2.07*time))*u;
    return vec3f(q.x,p.y-crest,q.y);
}

fn asp(p: vec3f,t: f32,crest: f32) -> vec2f {
    let q=rising(p,t,crest);
    let s=vec3f(abs(q.x),q.y,q.z);
    let h=clamp(-q.y/0.42,0.0,1.0);
    let spread=smoothstep(-0.32,-0.10,q.y)*(1.0-smoothstep(-0.097,0.037,q.y));
    let width=0.047+0.019*h+0.122*spread;
    let hood=length(vec2f(q.x/width,(q.z+0.88*q.x*q.x)/(0.047+0.020*h)))-1.0;
    var dist=vec2f(max(hood*0.045,max(q.y+0.009,0.065-p.y)),1.0);
    let snout=s-vec3f(0.0,0.023,0.068);
    let upper=length(snout*vec3f(0.65,1.1,0.47))-0.055;
    let jaw=length((s-vec3f(0,-0.021,0.095))*vec3f(0.38,1,0.28))-0.024;
    let mouth=max(upper,-0.011+0.11*snout.z-q.y);
    let head=min(mouth,max(jaw,q.y+0.013));
    if head<dist.x {dist=vec2f(head,2.0);}
    let eye=length((s-vec3f(0.055,0.038,0.136))*vec3f(0.88,1.15,0.83))-0.0178;
    if eye<dist.x {dist=vec2f(eye,3.0);}
    let jewel=dot(abs(s-vec3f(0,0.059,0.148)),vec3f(0.86,0.94,0.64))-0.020;
    let arch=fxRod(s,vec3f(0.034,0.049,0.152),vec3f(0.075,0.063,0.111))-0.005;
    
    let collar=length(vec2f(length(q.xz)-0.068,abs(q.y+0.315)-0.015))-0.007;
    let rim=min(min(collar,jewel),arch);
    if rim<dist.x {dist=vec2f(rim,4.0);}
    let tongue=fxRod(s,vec3f(0.0,-0.007,0.155),vec3f(0.0,-0.022,0.238))-0.0045;
    let tip=fxRod(s,vec3f(0,-0.022,0.238),vec3f(0.022,-0.025+0.010*sin(t*20.0),0.275))-0.0020;
    if min(tongue,tip)<dist.x {dist=vec2f(min(tongue,tip),5);}
    let a=atan2(p.z,p.x);
    let r=length(p.xz);
    let inner=length(vec2f(r-0.119-0.035*cos(a+0.2*t),p.y-0.096-0.024*sin(a+0.2*t)))-0.062;
    let outer=length(vec2f(r-0.228-0.036*sin(a*2.0+0.2*t),p.y-0.048-0.010*cos(3.0*a)))-0.052;
    if min(inner,outer)<dist.x {dist=vec2f(min(inner,outer),6);}
    return dist;
}

fn dunes(o: vec3f,d: vec3f,t: f32) -> vec3f {
    let hit=fxPlane(o,d,vec3f(0,1,0),0.0);
    if hit<0.0 {return studio(d);}
    let p=(o+d*hit).xz;
    let r=length(p);
    let a=atan2(p.y,p.x);
    let n=noise3(vec3f(p*20.0,t*0.28));
    let grit=noise3(vec3f(p*402.0,7.1));
    let ripple=0.5+0.5*sin(189.0*r+4.0*a+6.0*n-4.2*t);
    let sand=vec3f(0.92,0.54,0.19)*(0.33+0.28*grit+0.24*ripple);
    return mix(studio(d),sand*(0.17+0.83*smoothstep(0.16,0.38,r)),1.0-smoothstep(0.29,0.57,r));
}

fn cobra(o: vec3f,d: vec3f,t: f32) -> vec3f {
    let crest=0.528+0.045*sin(2.38*t);
    let bound=boxRange(o,d,vec3f(-0.36,0,-0.36),vec3f(0.36,0.68,0.36));
    var c=dunes(o,d,t);
    var depth=100.0;
    var l=bound.x;
    let gold=vec3f(1.0,0.66,0.20);
    let jade=vec3f(0.05,0.94,0.87);
    for(var i=0;i<136 && l<bound.y;i++){
        let p=o+d*l;
        let sd=asp(p,t,crest);
        if sd.x<0.00046 {
            depth=l;
            let e=vec2f(0.00068,-0.00068);
            let n=normalize(e.xyy*asp(p+e.xyy,t,crest).x+e.yyx*asp(p+e.yyx,t,crest).x
                + e.yxy*asp(p+e.yxy,t,crest).x + e.xxx*asp(p+e.xxx,t,crest).x);
            let q=rising(p,t,crest);
            let sun=max(0.0,dot(n,normalize(vec3f(-0.55,0.71,0.41))));
            let edge=pow(max(0.0,1.0-abs(dot(n,d))),2.1);
            let grain=noise3(p*316.0);
            let stone=vec3f(0.86,0.49,0.18);
            let stripe=fxGlow(fract((q.y+0.43*abs(q.x))*19.0)-0.5,0.11);
            var hue=stone;
            let y=q.y*109.0;
            var scales=vec2f(atan2(q.z,q.x)*5.09,y*0.77);
            if sd.y==6.0 {scales=vec2f(atan2(p.z,p.x)*15.915,p.y*80.0);}
            if sd.y==2.0 {scales=vec2f(q.x*65.0,55.0*q.y+q.z*20.0);}
            let uv=abs(fract(scales+vec2f(floor(scales.y)*0.5,0.0))-0.5);
            let groove=smoothstep(0.43,0.52,length(vec2f(uv.x,uv.y*0.93)));
            if sd.y==1.0 {
                let sunburst=length((abs(q.xy-vec2f(0,-0.107))-vec2f(0.094,0.0))*vec2f(1.35,0.73));
                let stripeZone=smoothstep(0.037,0.063,abs(q.x));
                hue=mix(stone+vec3f(0.099,0.088,0.045)*sin(259.0*q.y),
                    vec3f(0.07,0.18,0.21)+stripe*gold*0.51,stripeZone);
                hue=mix(hue,jade*0.62,1.0-smoothstep(0.021,0.029,sunburst));
                hue+=gold*fxGlow(sunburst-0.039,0.0035);
                hue+=vec3f(0.94,0.57,0.08)*(0.66+0.34*sin(43.0*q.y+t*4.8))*fxGlow(sunburst-0.051,0.002);
            }
            if sd.y==6.0 {hue=mix(stone*0.72,vec3f(0.12,0.11,0.084),smoothstep(0.31,0.69,0.5+0.5*cos(14.0*atan2(p.z,p.x)+38.0*abs(p.y-0.085))));}
            c=hue*(0.33+0.78*sun+0.12*grain)*(1.0-0.36*groove)+vec3f(0.32,0.18,0.061)*edge;
            c*=0.62+0.38*smoothstep(0.0,0.12,p.y);
            if sd.y==3.0 {
                let iris=abs(abs(q.x)-0.062);
                c=jade*(0.7+0.33*sun)+fxBrass(n,d,jade)*0.44;
                c*=0.046+0.954*smoothstep(0.002,0.004,iris);
                c+=vec3f(1)*fxGlow(length(vec2f(abs(q.x)-0.057,q.y-0.044)),0.0027);
            }
            if sd.y==4.0 {
                c=fxBrass(n,d,gold)+0.18*gold;
                if q.z>0.15 && abs(q.x)+abs(q.y-0.059)<0.012 {c=jade+0.16*gold;}
            }
            if sd.y==5.0 {c=vec3f(0.96,0.11,0.18);}
            break;
        }
        l+=sd.x*0.67;
    }
    // Dust peels off the outer coil as it wakes.
    for(var j=0;j<91;j++){
        let k=f32(j);
        let age=fract(0.49*t+0.618*k);
        let pos=fxPolar(k*2.142+age*3.7)*(0.25+age*0.13);
        let delta=vec3f(pos.x,0.04+age*(0.13+0.26*hash21(vec2f(k,4.0))),pos.y)-o;
        if dot(delta,d)>depth {continue;}
        let r=fxRay(delta,d);
        c+=gold*sin(3.14159*age)*fxGlow(r,0.0012+0.0024*hash21(vec2f(k,2.9)));
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let d=0.221*(dpdx(rd)+dpdy(rd));
    return 0.5*(cobra(ro,normalize(rd+d),time)+cobra(ro,normalize(rd-d),time));
}
