fn fungalBase(i:i32)->vec3f {
    return array<vec3f,3>(vec3f(-0.079,0,-0.077),vec3f(0.187,0,0.014),vec3f(-0.192,0,0.169))[i];
}

fn capAt(p:vec3f,t:f32,i:i32)->vec4f {
    let k=f32(i);
    let size=1.0-0.198*k;
    let q=(p-fungalBase(i))/size;
    let u=clamp(q.y/0.391,0.0,1.0);
    let a=sin(1.75*t+k*2.08);
    let bend=vec2f(0.052*(sin(4.9*u+2.1*k)-sin(2.1*k)*(1.0-u)),0.065*u*cos(k*3.1))+vec2f(0.036*u*a,0);
    let base=q.xz-bend;
    let stalk=length(base)-0.039-0.038*exp(-q.y*18.0)+0.017*sin(3.14*u);
    let offset=vec3f(base.x,q.y-0.412-0.021*a,base.y);
    let axis=fxRotate(0.261*cos(2.6*k+0.7*t))*offset.xy;
    let xz=vec2f(axis.x,offset.z);
    let r=length(xz);
    let angle=atan2(xz.y,xz.x);
    let fold=0.012*sin(7.0*angle+2.51*t)*smoothstep(0.04,0.19,r);
    let h=axis.y+fold;
    let outer=length(vec2f(r,h*1.46))-0.179-0.014*a;
    let shell=max(outer*0.66,-h-0.014);
    let stem=max(stalk,abs(q.y-0.214)-0.212);
    var hit=vec4f(stem*0.54,1,atan2(base.y,base.x),u);
    if shell<hit.x {hit=vec4f(shell,2.0,angle,h);}
    let skirt=max(length(vec2f(r,(h-0.015)*2.27))-0.17,-h-0.048);
    if skirt*0.42<hit.x {hit=vec4f(skirt*0.42,3.0,angle,h);}
    return vec4f(hit.x*size,hit.y+4.0*k,hit.zw);
}

fn mushroom(p:vec3f,t:f32)->vec4f {
    var hit=capAt(p,t,0);
    for (var i=1;i<3;i++) {
        let probe=capAt(p,t,i);
        if probe.x<hit.x {hit=probe;}
    }
    return hit;
}

fn spores(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let blue=vec3f(0.04,0.84,1.0);
    let rose=vec3f(0.59,0.25,1.0);
    var col=fxFloor(ro,rd,vec3f(0.017,0.087,0.116),0.351);
    let bounds=boxRange(ro,rd,vec3f(-0.459,0,-0.332),vec3f(0.425,0.662,0.366));
    var z=bounds.x;
    var stop=5.0;
    for(var i=0;i<117 && z<bounds.y;i++){
        let p=ro+z*rd;
        let m=mushroom(p,t);
        if m.x<0.00045 {
            stop=z;
            let e=vec2f(0.00058,-0.00058);
            let n=normalize(e.xyy*mushroom(p+e.xyy,t).x + e.yyx*mushroom(p+e.yyx,t).x
                +e.yxy*mushroom(p+e.yxy,t).x +e.xxx*mushroom(p+e.xxx,t).x);
            let slot=floor(m.y/4.0);
            let mat=m.y-slot*4.0;
            let rim=pow(clamp(1.0+dot(n,rd),0.0,1.0),2.4);
            let light=0.25+0.75*max(0.0,dot(n,normalize(vec3f(0.64,0.84,0.34))));
            let pulse=0.5+0.5*sin(t*3.6-2.10*slot-9.0*p.y);
            let tint=mix(blue,rose,slot*0.42);
            let gill=pow(0.51+0.49*cos(29.0*m.z),4.0);
            col=(0.30+0.62*pulse)*tint*(0.63+0.34*light)+vec3f(0.43,0.77,0.91)*(0.07+0.081*cos(12.0*m.z+0.87*m.w));
            if mat==2.0 {
                let cells=noise3(p*68.0);
                let spots=smoothstep(0.75,0.89,cells);
                let veins=pow(0.51+0.49*cos(18.0*m.z+fbm3(p*30.0)*2.6),6.0)*(1.0-smoothstep(0.08,0.125,m.w));
                let crown=mix(tint,vec3f(0.036,0.079,0.36),smoothstep(0.014,0.13,m.w));
                col=crown*(0.74+0.48*light)+vec3f(0.27,0.91,1.0)*(spots+veins*0.29)*(0.67+0.81*pulse);
                col+=tint*fxGlow(m.w-0.009,0.006)*0.61;
            }
            if mat==3.0 {
                col=vec3f(0.45,0.76,1.0)*(0.41+gill*0.84+0.31*pulse);
            }
            col+=vec3f(0.46,0.94,1.0)*rim*0.39;
            break;
        }
        z+=m.x*0.79;
    }
    // All three fungi share a root network. A travelling pulse splits into
    // smaller paths at each node and gathers below the next mushroom.
    for (var j=0;j<3;j++){
        let k=f32(j);
        let c=fungalBase(j);
        let next=fungalBase((j+1)%3);
        let reach=fxRay(c-ro,rd);
        col+=mix(blue,rose,k*0.44)*exp(-92.0*reach*reach)*(0.19+0.089*sin(t*3.6-k*2.10));
        for (var twig=0;twig<5;twig++){
            let f=f32(twig);
            var start=c;
            for (var s=1;s<=11;s++){
                let age=f32(s)/11.0;
                let bend=fxPolar(2.46*f+k+age*3.8)*sin(age*3.14159)*(0.046+0.029*f);
                let dest=mix(c,next,age)+vec3f(bend.x,0.005,bend.y);
                let wire=fxTrail(ro,rd,start,dest);
                start=dest;
                if wire.z>stop || wire.x>0.05 {continue;}
                let wave=max(0.0,cos(3.61*t-2.094*(k+age)));
                col+=mix(blue,rose,age)*fxGlow(wire.x,0.0016)*(0.28+0.85*pow(wave,5.0));
            }
        }
    }
    for(var i=0;i<97;i++){
        let f=f32(i);
        let age=fract(t*0.32+0.618*f);
        let pos=fungalBase(i%3);
        let ring=fxPolar(f*2.31+age*1.9)*(0.115+0.070*hash21(vec2f(f,2.3)));
        let delta=pos+vec3f(ring.x,0.084+0.594*age,ring.y)-ro;
        if dot(delta,rd)<stop {
            col+=vec3f(0.37,0.84,1.0)*fxGlow(fxRay(delta,rd),0.0023)*sin(3.14*age);
        }
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let dc=0.26*(dpdx(rd)+dpdy(rd));
    return 0.5*(spores(ro,normalize(rd+dc),time)+spores(ro,normalize(rd-dc),time));
}
