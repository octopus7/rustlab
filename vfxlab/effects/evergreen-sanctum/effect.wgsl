// The entire island bobs as a rigid body. Each bough is a horizontal
// section of a cone with radial perturbations and a thin layer of snow.
fn alpine(p:vec3f)->vec3f {
    let r=length(p.xz);
    let a=atan2(p.z,p.x);
    let ice=fxFold(p.xz,12.0);
    let rough=0.013*sin(8.0*a)+0.018*cos(5.0*a);
    let mass=max(max(r-0.256+rough,-p.y*0.99+r-0.095),p.y-0.167);
    let snow=length(vec2f(r,(p.y-0.157)*6.2))-0.251-rough*0.31;
    var hit=vec3f(mass*0.56,1,0);
    if snow*0.16<hit.x {hit=vec3f(snow*0.16,2,0);}
    let tip=0.022+0.056*sin(ice.z*2.45);
    let facet=abs(vec2f(ice.x-0.205,ice.y));
    let crystal=max(facet.x,dot(facet,vec2f(0.5,0.866025)))-0.039*clamp((p.y-tip)/(0.15-tip),0.0,1.0);
    let spike=max(crystal,max(tip-p.y,p.y-0.15));
    if spike<hit.x {hit=vec3f(spike,3,ice.z);}
    for(var i=0;i<3;i++){
        let tree=array<vec3f,3>(vec3f(0,1,-0.051),vec3f(-0.145,0.53,0.039),vec3f(0.108,0.44,0.113))[i];
        let k=tree.y;
        let v=(p.xz-tree.xz)/k;
        let base=(p.y-0.189)/k;
        let radius=length(v);
        let u=atan2(v.y,v.x);
        let trunk=max(radius-0.019,abs(base-0.183)-0.207);
        if trunk*k<hit.x {hit=vec3f(trunk*k,4,0);}
        for(var j=0;j<5;j++){
            let f=f32(j);
            let lower=0.067+0.067*f;
            let tier=base-lower;
            let flare=(sin(u*9.0+3.41*f)*0.009+cos(17.0*u+f)*0.005)*smoothstep(0.0,0.10,radius);
            let slope=1.10+0.050*f;
            let cone=radius+(tier-0.149+0.013*f)*slope+flare;
            let lid=max(0.59*cone,-tier-0.55*flare);
            if lid*k<hit.x {hit=vec3f(lid*k,5,tier+0.017*f-1.16*flare);}
        }
    }
    return hit;
}

fn refuge(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let rotation=fxRotate(0.24*t);
    let u=rotation*ro.xz;
    let v=rotation*rd.xz;
    let o=vec3f(u.x,ro.y-0.069-0.017*sin(1.8*t),u.y);
    let d=vec3f(v.x,rd.y,v.y);
    let bounds=boxRange(o,d,vec3f(-0.30,-0.106,-0.32),vec3f(0.32,0.75,0.32));
    let blue=vec3f(0.11,0.55,0.92);
    let frost=vec3f(0.77,0.94,1.0);
    let jade=vec3f(0.03,0.40,0.31);
    var color=fxFloor(ro,rd,blue*0.17,0.378);
    var z=bounds.x;
    var stop=5.0;
    for(var i=0;i<146 && z<bounds.y;i++){
        let p=o+d*z;
        let m=alpine(p);
        if m.x<0.00039 {
            let e=vec2f(0.0006,-0.0006);
            let n=normalize(e.xyy*alpine(p+e.xyy).x+e.yyx*alpine(p+e.yyx).x
                    +e.yxy*alpine(p+e.yxy).x+e.xxx*alpine(p+e.xxx).x);
            let grain=fbm3(p*67.0);
            let light=0.38+0.62*max(0.0,dot(n,normalize(vec3f(-0.48,0.81,0.49))));
            let rim=pow(clamp(1.0+dot(n,d),0.0,1.0),2.5);
            let ao=clamp(alpine(p+n*0.031).x/0.022,0.0,1.0);
            color=mix(vec3f(0.061,0.081,0.16),vec3f(0.38,0.40,0.56),grain)*light;
            if m.y==2.0 {color=frost*light*(0.89+0.21*grain);}
            if m.y==3.0 {color=mix(blue,frost,light)*0.74+0.15*cos(t*2.13+m.z)+blue*fxGlow(p.y-0.037,0.008);}
            if m.y==4.0 {color=vec3f(0.38,0.19,0.086)*light;}
            if m.y==5.0 {
                let snow=smoothstep(0.049,0.069,m.z+0.072*(grain-0.5));
                color=mix(jade*(0.42+grain),frost,snow)*light;
            }
            color*=0.56+0.49*ao;
            color+=blue*rim*0.48;
            stop=z;
            break;
        }
        z+=m.x*0.62;
    }
    for (var j=0;j<2;j++) {
        let f=f32(j);
        var last=vec3f(0.0);
        for(var i=0;i<=71;i++){
            let age=f32(i)/71.0;
            let q=fxPolar(t*1.37-age*9.1+f*3.14)*(0.211+0.136*age);
            let current=vec3f(q.x,0.521-0.43*age+0.053*cos(age*5.18+t*1.15),q.y);
            let r=fxTrail(o,d,last,current);
            last=current;
            if i>0 && r.z<stop {
                color+=blue*sin(3.14159*age)*(0.38*fxGlow(r.x,0.0022)+0.028*fxGlow(r.x,0.019));
            }
        }
    }
    for(var i=0;i<147;i++){
        let f=f32(i);
        let seed=hash21(vec2f(f,9.2));
        let age=fract(f*0.618+t*(0.21+0.15*seed));
        let radius=0.08+0.29*seed;
        let drift=fxPolar(f*2.394+age*3.7)*radius;
        let delta=vec3f(drift.x,0.689-0.68*age,drift.y)-o;
        if dot(delta,d)<stop {color+=frost*fxGlow(fxRay(delta,d),0.0016+0.0023*seed)*sin(3.14159*age);}
    }
    return color;
}

fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let delta=0.23*(dpdx(rd)+dpdy(rd));
    return 0.5*(refuge(ro,normalize(rd+delta),t)+refuge(ro,normalize(rd-delta),t));
}
