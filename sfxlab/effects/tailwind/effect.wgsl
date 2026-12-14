const blue=vec3f(0.023,0.67,0.88);
const yellow=vec3f(1.0,0.69,0.135);
const white=vec3f(0.79,0.98,0.92);

fn course(h:f32,t:f32)->vec3f {
    return vec3f(-0.327+0.604*h,0.123+0.443*(0.56*h*h+0.44*h)+0.043*sin(h*6.71-t*2.21),
        0.084*sin(6.37*h-1.96*t));
}

fn transverse(h:f32,t:f32)->vec3f {
    let tangent=normalize(course(h+0.002,t)-course(h-0.002,t));
    let yaw=normalize(cross(tangent,vec3f(0,1,0)));
    let bank=0.83+0.23*sin(h*6.23-t*2.13);
    return normalize(mix(yaw,cross(tangent,yaw),bank));
}

fn flight(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let turn=fxRotate(0.57*cos(1.17*t-0.84));
    let a=turn*ro.xz;
    let b=turn*rd.xz;
    let o=vec3f(a.x,ro.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    var col=fxFloor(ro,rd,vec3f(0.061,0.18,0.18),0.31);
    for(var j=0;j<8;j++){
        let k=f32(j);
        let h=fract(0.873*t+k/8.0);
        let p=course(h,t);
        let x=normalize(course(h+0.002,t)-course(h-0.002,t));
        let y=transverse(h,t);
        let n=cross(x,y);
        let s=fxPlane(o-p,d,n,0);
        let opacity=smoothstep(0.0,0.146,h)*(1.0-smoothstep(0.87,1.0,h));
        let paint=mix(blue,yellow,0.5+0.5*cos(k*3.14159));
        if s>0 {
            let local=o+d*s-p;
            let u=dot(local,x);
            let v=abs(dot(local,y));
            let width=0.076+0.041*sin(3.14159*h);
            let edge=max(abs(u-0.019+v*0.54)-0.015,v-width);
            let field=1.0-smoothstep(-0.0012,0.0015,edge);
            let sheen=sin(94.0*v+3.13*t);
            let glow=fxGlow(edge,0.0029);
            col+=opacity*(paint*field*(0.73+0.21*sheen)+glow*mix(white,paint,0.54)*0.91);
        }
        let tip=p+x*0.036;
        col+=paint*fxStar(tip-o,d,0.0048)*opacity;
        let end=p-x*0.02;
        for(var i=0;i<2;i++) {
            let side=2.0*f32(i)-1.0;
            let q=end+y*(0.076+0.041*sin(3.14159*h))*side;
            let r=fxTrail(o,d,tip,q);
            col+=paint*fxGlow(r.x,0.008)*opacity*0.26;
        }
    }
    for(var i=0;i<4;i++) {
        let k=f32(i);
        let side=select(-1.0,1.0,i<2);
        let phase=select(0.0,1.0,i%2==0);
        var trail=0.0;
        var prev=vec3f(0);
        for(var j=0;j<=43;j++){
            let h=f32(j)/43.0;
            let r=0.124+0.022*phase+0.014*sin(h*12.1-t*5.1+k);
            let p=course(h,t)+side*r*transverse(h,t);
            if j>0 {
                let hit=fxTrail(o,d,prev,p);
                let u=h+(hit.y-1.0)/43.0;
                let pulse=0.62+0.38*cos(24.0*u-12.51*t+k);
                let line=fxGlow(hit.x,0.0026)*sin(u*3.14159)*pulse;
                trail=max(trail,line);
            }
            prev=p;
        }
        col+=mix(blue,yellow,phase)*trail;
    }
    for(var i=0;i<83;i++){
        let k=f32(i);
        let h=fract(1.31*t+hash21(vec2f(k,0.74)));
        let p=course(h,t);
        let w=transverse(h,t);
        let x=normalize(course(h+0.002,t)-course(h-0.002,t));
        let r=0.061+0.083*hash21(vec2f(0.13,k));
        let angle=k*2.41+t*1.31;
        let q=p+r*(cos(angle)*w+sin(angle)*cross(w,x));
        let s=fxTrail(o,d,q,q-0.066*x);
        col+=mix(blue,white,0.5+0.5*sin(k))*(1.0-s.y)*fxGlow(s.x,0.0016)*sin(h*3.14159);
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let r=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(flight(ro,normalize(rd+r),time)+flight(ro,normalize(rd-r),time));
}
