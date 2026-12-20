// Project a finite world-space segment onto the plane normal to the ray.
// Returns perpendicular distance, depth, and the closest point along the segment.
fn stroke(o: vec3f, d: vec3f, a: vec3f, b: vec3f) -> vec3f {
    let r = a-o;
    let u = b-a;
    let v = u-d*dot(d,u);
    let h = clamp(-dot(v,r-d*dot(d,r))/max(dot(v,v),1e-9),0.0,1.0);
    let p = r+h*u;
    let t = dot(d,p);
    return vec3f(length(p-d*t),t,h);
}


// Distance to a moving point from a unit camera ray and its depth along it.
fn mote(o: vec3f, d: vec3f, center: vec3f) -> vec2f {
    let v = center-o;
    let s = dot(v,d);
    let off = v-d*s;
    return vec2f(dot(off,off),s);
}

// Six petals open, fold and trail into the pool as a single orbit.
// Neighbouring arcs use opposite handedness for a woven fountain.
fn jet(u:f32,t:f32,pair:f32,side:f32) -> vec3f {
    let phase=pair*1.04719755;
    let twist=side*(0.67*sin(3.14159*u)-0.246);
    let petal=phase + twist + 0.72*t;
    let r=0.361+2.89*u+0.332*sin(phase-1.46*t)*sin(3.14159*u);
    let h=0.13+sin(u*3.14159)*(2.348+0.489*sin(phase*2.0-2.06*t)+0.194*side);
    return vec3f(cos(petal)*r,h,sin(petal)*r);
}

// A round base blends into an oscillating, concave tip.
fn drop_field(p:vec3f,t:f32) -> f32 {
    let z=max(0.0,p.y);
    let curve=p.xz-vec2f(sin(3.27*t-1.86*z),cos(2.41*t-1.36*z))*0.044*z*z;
    let stream=vec3f(curve.x,p.y+0.88*t,curve.y);
    let c=length(vec3f(curve.x,min(0.0,p.y),curve.y))-1.161;
    let r=1.161*pow(max(0.0,1.0-z*z*0.133),1.61);
    let h=max(mix(c,length(curve)-r,smoothstep(-0.23,0.23,p.y)),p.y-2.74);
    let n=noise3(stream*2.34)-0.5;
    return (h+0.095*n*smoothstep(0.0,0.4,r))*0.521;
}

fn interior(p:vec3f,d:vec3f,t:f32)->vec3f {
    let e=vec2f(0.009,-0.009);
    let n=normalize(e.xyy*drop_field(p+e.xyy,t)+e.yxy*drop_field(p+e.yxy,t)
        +e.yyx*drop_field(p+e.yyx,t)+e.xxx*drop_field(p+e.xxx,t));
    let edge=pow(clamp(1.0+dot(n,d),0.0,1.0),1.68);
    let beam=reflect(d,n);
    let bend=refract(d,n,0.75);
    let caustic=fbm3((p+1.11*bend)*vec3f(3.7,1.43,3.7)+vec3f(0.0,1.22*t,0.0));
    let sheen=pow(max(0.0,dot(beam,normalize(vec3f(-0.68,0.61,0.553)))),22.0);
    let glint=pow(max(0.0,dot(beam,normalize(vec3f(0.75,0.32,0.55)))),45.0);
    let horizon=exp(-11.0*abs(beam.y+0.19));
    let ribbon=exp(-24.0*abs(caustic-0.636));
    let ocean=mix(vec3f(0.097,0.088,0.437),vec3f(0.047,0.678,0.754),caustic);
    return ocean*(0.53+0.32*abs(n.y))+vec3f(0.572,0.93,1.0)*(1.1*edge+0.409*horizon+0.651*ribbon)
        +vec3f(1.0,0.975,0.86)*(1.58*sheen+0.86*glint)+vec3f(0.049,0.114,0.31)*beam.y;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let o=ro*10.0+vec3f(0,0.44,0);
    let t=time;
    var col=studio(rd);
    var depth=100.0;
    let center=vec3f(0,3.657+0.248*cos(t*2.37),0);
    var floor_p=vec2f(100.0);
    if(rd.y < -0.0001) {
        depth=-o.y/rd.y;
        floor_p=(o+depth*rd).xz;
        let rad=length(floor_p);
        let grain=fbm(floor_p*3.56+vec2f(t*0.16,0.0));
        let a=atan2(floor_p.x,floor_p.y+1e-7);
        let petal=abs(cos(3.0*(a+0.72*t)));
        let lily=exp(-7.6*abs(rad-0.62-1.44*petal));
        let rings=pow(0.5+0.5*cos(rad*15.714-6.12*t+grain*1.49),4.0);
        col+=vec3f(0.076,0.437,0.722)*exp(-0.133*rad*rad)*(grain+0.73*rings);
        col+=vec3f(0.769,0.631,0.239)*lily*0.71;
    }
    let box=boxRange(o-center,rd,vec3f(-1.27),vec3f(1.27,2.82,1.27));
    var s=box.x;
    for (var i=0;i<85 && s<box.y;i++) {
        let p=o+rd*s-center;
        let dist=drop_field(p,t);
        if(dist<0.0017) {
            col=interior(p,rd,t);
            depth=s;
            break;
        }
        s+=dist;
    }
    let glow=mote(o,rd,center);
    col+=vec3f(0.033,0.248,0.588)*0.315*exp(-0.49*glow.x);
    let apex=center+vec3f(0.303*sin(3.27*t-4.86),2.623,0.303*cos(2.41*t-3.56));
    col+=vec3f(0.7,0.98,1.0)*fxStar(apex-o,rd,0.044)*(0.53+0.29*cos(4.71*t));
    for(var j=0;j<12;j++) {
        let k=f32(j/2);
        let side=select(-1.0,1.0,j%2==0);
        let tip=jet(1.0,t,k,side);
        let impact=length(floor_p-tip.xz);
        let ring=fract(1.72*t+k*0.618);
        if(impact<0.78 && depth>0.0 && abs((o+rd*depth).y)<0.01) {
            col+=vec3f(0.29,0.83,0.95)*(1.0-ring)*exp(-33.0*abs(impact-0.68*ring));
        }
        for (var w=0;w<5;w++) {
            let age=fract(t*0.96+0.37*k+0.201*f32(w));
            let spot=jet(age,t,k,side);
            let radial=vec3f(spot.x,0.0,spot.z);
            let drop=spot+vec3f(0,age*(1.05-1.62*age),0)+cross(radial,vec3f(0,0.14*side,0))*age;
            let m=mote(o,rd,drop);
            if(m.y<depth && m.x<0.08 && drop.y>0.0){
                col+=vec3f(0.43,0.876,1.0)*sin(age*3.14159)*fxGlow(sqrt(m.x),0.027);
            }
        }
        let span=boxRange(o,rd,vec3f(-3.76,0,-3.76),vec3f(3.76,3.43,3.76));
        if (span.x>=min(depth,span.y)) {continue;}
        var last=jet(0.0,t,k,side);
        var nearest=vec2f(10.0,0.0);
        for(var l=1;l<=19;l++){
            let u=f32(l)/19.0;
            let b=jet(u,t,k,side);
            let m=stroke(o,rd,last,b);
            if(m.x<nearest.x && m.y<depth){nearest=vec2f(m.x,u+(m.z-1.0)/19.0);}
            last=b;
        }
        if(nearest.x<0.313) {
            let u=nearest.y;
            let running=pow(0.5+0.5*sin(39.4*u-21.14*t+k),4.0);
            let density=0.78-0.48*u+0.88*running;
            let width=0.053+0.024*running-0.029*u;
            let core=exp(-nearest.x*nearest.x/(width*width));
            let spec=exp(-85.0*abs(nearest.x-0.786*width));
            let glimmer=mix(vec3f(0.121,0.854,0.936),vec3f(0.536,0.452,1.0),side*0.5+0.5);
            col+=glimmer*density*(core+0.219*exp(-12.0*nearest.x))+vec3f(0.72,0.987,1.0)*0.25*spec;
        }
    }
    for(var i=0;i<44;i++) {
        let k=f32(i);
        let age=fract(0.423*t+0.618*k);
        let angle=2.391*k+1.31*t;
        let r=1.51+0.52*cos(age*3.14159)+0.44*sin(k*24.3);
        let p=vec3f(r*cos(angle),1.37+4.42*age,r*sin(angle));
        let m=mote(o,rd,p);
        if(m.y<depth && m.x<0.27){
            col+=vec3f(1.0,0.787,0.341)*sin(age*3.14159)*(1.39*exp(-m.x*863.0)+0.18*exp(-m.x*52.0));
        }
    }
    return col;
}
