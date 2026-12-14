fn turn(p: vec2f, angle: f32) -> vec2f {
    let c = cos(angle);
    let s = sin(angle);
    return vec2f(c*p.x - s*p.y, s*p.x + c*p.y);
}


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

fn crystal_space(p:vec3f, t:f32) -> vec3f {
    let a=turn(p.xz,0.547*sin(0.84*t));
    let b=turn(vec2f(p.y,a.y),0.46+0.135*cos(1.43*t));
    return vec3f(turn(vec2f(a.x,b.x),0.344*t),b.y);
}

// Hexagonal branches unfold in the plane of the crystal. The ends
// alternate in front of and behind the plane to catch oblique views.
fn arm(a:f32, length:f32, z:f32) -> vec3f {
    return vec3f(length*cos(a),length*sin(a),z);
}

fn ray_ice(o:vec3f,d:vec3f,a:vec3f,b:vec3f,w:f32) -> vec3f {
    let dist=stroke(o,d,a,b);
    let halfwidth=max(0.006,w*(1.0-0.42*dist.z));
    let gap=dist.x/halfwidth;
    let facet=0.57+0.41*sqrt(max(0.0,1.0-gap*gap));
    let body=1.0-smoothstep(0.72,1.23,gap);
    let bevel=exp(-5.02*abs(gap-0.86));
    return vec3f(0.096,0.502,0.922)*body*facet + vec3f(0.72,0.94,1.0)*(bevel+0.67*exp(-3.1*gap))
        + vec3f(0.036,0.258,0.69)*exp(-dist.x*6.86);
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let t=time;
    let o=crystal_space((ro-vec3f(0,0.30,0))*10.0,t);
    let d=crystal_space(rd,t);
    let age=fract(t*0.46-0.29);
    let size=2.41+0.697*sin(age*3.14159);
    let q=o-d*dot(o,d);
    let core=length(q);
    var col=studio(rd)+vec3f(0.087,0.212,0.58)*exp(-0.317*core*core);
    if(core>5.16){return col;}
    var surface=vec3f(0);
    for(var i=0;i<6;i++) {
        let a=1.04719755*f32(i);
        let root=arm(a,size*0.123,0.195);
        let tip=arm(a,size,0.153);
        let erupt=0.37+1.21*sin(age*3.14159);
        let early=arm(a,0.47,0.132);
        let front=arm(a+0.212,1.39,erupt);
        let back=arm(a-0.212,1.39,-erupt);
        let sideView=0.13+0.67*smoothstep(0.39,0.94,1.0-abs(d.z));
        surface=max(surface,ray_ice(o,d,early,front,0.045)*(0.37+sideView*0.72));
        surface=max(surface,ray_ice(o,d,early,back,0.045)*(0.37+sideView*0.72));
        surface=max(surface,ray_ice(o,d,early,arm(a,0.04,2.31),0.038)*sideView);
        surface=max(surface,ray_ice(o,d,early,arm(a,0.04,-2.31),0.038)*sideView);
        surface=max(surface,ray_ice(o,d,root,tip,0.085));
        surface=max(surface,ray_ice(o,d,root,arm(a+1.047198,size*0.123,0.195),0.07));
        surface=max(surface,ray_ice(o,d,arm(a,size*0.362,0.05),arm(a+0.523599,size*0.631,-0.038),0.049));
        surface=max(surface,ray_ice(o,d,arm(a,size*0.362,0.05),arm(a-0.523599,size*0.631,-0.038),0.049));
        for(var j=0;j<4;j++) {
            let k=f32(j);
            let h=0.454+0.137*k;
            let p=arm(a,size*h,0.121);
            let length=size*(0.306 - 0.061*k);
            for(var side=0;side<2;side++) {
                let b=a+select(-1.0472,1.0472,side==0);
                let q1=p+arm(b,length,(0.147-0.043*k)*select(-1.0,1.0,side==0));
                surface=max(surface,ray_ice(o,d,p,q1,0.066-0.007*k));
                if(j==0) {
                    let f=mix(p,q1,0.76);
                    surface=max(surface,ray_ice(o,d,f,f+arm(a,0.41,0.074),0.032));
                }
            }
        }
    }
    col+=surface+vec3f(0.394,0.798,1.0)*exp(-3.46*core);
    // A suspended, faceted bead gives the cast a focal point at grazing angles.
    let radius=0.336+0.061*sin(t*3.89);
    if(core<radius) {
        let p=q-d*sqrt(radius*radius-core*core);
        let a=atan2(p.x,p.y);
        let crystal=normalize(vec3f(turn(vec2f(0.5,0),-round(a/1.0472)*1.0472+1.57),
            select(-0.72,0.72,p.z>0.0)));
        let spec=pow(abs(dot(reflect(d,crystal),normalize(vec3f(1.0,-0.47,0.29)))),5.0);
        col=vec3f(0.116,0.32,0.78)+vec3f(0.821,0.971,1.0)*(spec+0.267*abs(cos(a*3.0))+0.74*exp(-13.0*core));
    }
    let burst=4.38*sqrt(age);
    if(abs(d.z)>0.0001) {
        let hit=o-d*(o.z/d.z);
        let h=abs(length(hit.xy)-burst);
        let l=1.0-smoothstep(0.65,1.0,age);
        col+=vec3f(0.23,0.681,1.0)*l*(exp(-h*46.0)+0.19*exp(-h*4.0)+0.51*exp(-abs(length(hit.xy)-burst+0.173)*51.0));
    }
    for(var i=0;i<64;i++) {
        let k=f32(i);
        let phase=fract(t*0.455+k*0.618);
        let angle=k*2.39;
        let r=0.813+3.067*sqrt(phase);
        let dir=arm(angle,1.0,0.72*sin(k*14.75));
        let a=dir*r;
        let b=dir*(r+0.074+0.46*hash21(vec2f(k,1.92)));
        let ray=stroke(o,d,a,b);
        if(ray.x<0.192) {
            let edge=0.013+0.044*hash21(vec2f(k,41.8));
            let w=edge*(1.0-0.9*abs(2.0*ray.z-1.0));
            let ice=1.0-smoothstep(w*0.57,w+0.012,ray.x);
            col+=mix(vec3f(0.289,0.45,1.0),vec3f(0.825,1.0,1.0),ray.z)*sin(phase*3.14159)
                *(ice+0.332*exp(-ray.x*21.0));
        }
    }
    return col;
}
