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

fn tumble(v:vec3f, spin:f32)->vec3f{
    let a=turn(v.xy,spin);
    return vec3f(a.x,turn(vec2f(a.y,v.z),spin*0.736));
}

// Truncate the six tips of an octahedron. Search only rays already close
// to the bounding sphere to keep the number of face tests small.
fn hail(o:vec3f,d:vec3f,spin:f32,r:f32)->vec4f{
    let p=tumble(o,spin)/r;
    let v=tumble(d,spin);
    var near=0.0;
    var far=9999.0;
    var n=vec3f(0.0);
    for(var i=0;i<7;i++) {
        let planes=array<vec3f,7>(vec3f(1,0,0),vec3f(0,1,0),vec3f(0,0,1),vec3f(1,1,1),
            vec3f(-1,1,1),vec3f(1,-1,1),vec3f(1,1,-1));
        let normal=planes[i];
        let h=select(1.54,0.93,i<3);
        let w=dot(v,normal);
        let denom=select(w,1e-7,abs(w)<1e-7);
        let a=(-h-dot(p,normal))/denom;
        let b=(h-dot(p,normal))/denom;
        if(min(a,b)>near){near=min(a,b); n=-normalize(normal)*sign(denom);}
        far=min(far,max(a,b));
    }
    if(near>far) {return vec4f(0,0,0,999.0);}
    let crease=pow(max(0.0,1.0+dot(v,n)),2.2);
    let glow=exp(-1.33*(far-near));
    let key=max(dot(n,normalize(tumble(vec3f(-0.65,0.63,0.5),spin))),0.0);
    let glint=pow(max(dot(reflect(v,n),normalize(tumble(vec3f(0.59,0.65,-0.42),spin))),0.0),13.0);
    let edge=pow(max(0.0,1.0-0.42*(far-near)),5.0);
    let core=p+v*near;
    let fissure=exp(-53.0*abs(fbm3(core*2.3)-0.62));
    let facet=0.31+0.71*key+0.26*abs(n.y);
    let ice=vec3f(0.064,0.39,0.81)*facet
        +vec3f(0.56,0.914,1.0)*(0.91*crease+glint+0.53*glow+0.19*key+0.36*fissure+0.64*edge);
    return vec4f(ice,r*near);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let o=10.0*ro+vec3f(0,0.28,0);
    var col=studio(rd);
    var end=100.0;
    var carpet=vec2f(50.0);
    if(rd.y < -0.0001){
        end=-o.y/rd.y;
        carpet=(o+end*rd).xz;
        let grain=fbm(carpet*3.7);
        col+=vec3f(0.081,0.146,0.29)*smoothstep(0.28,0.69,grain)*exp(-dot(carpet,carpet)*0.097);
    }
    var spray=vec3f(0.0);
    for(var i=0;i<17;i++){
        let k=f32(i);
        let speed=0.582+0.36*hash21(vec2f(k,0.61));
        let cycle=time*speed+k*0.618;
        let u=fract(cycle);
        let id=vec2f(k,floor(cycle));
        let tide=0.666;
        let age=clamp(u/tide,0.0,1.0);
        let impact=max(0.0,(u-tide)/(1.0-tide));
        let seed=hash21(id+0.48);
        let size=0.119+0.389*seed;
        let theta=6.28318*hash21(id+3.17);
        let base=vec3f(-0.465,0,0)+vec3f(cos(theta),0.0,sin(theta))*(0.46+2.38*hash21(id+7.12));
        let height=6.74*(1.0-0.247*age-0.753*age*age);
        let wind=vec3f(2.1,0,0.611)*(1.0-age);
        let p=base+wind+vec3f(0,height+size*0.58,0);
        let s=stroke(o,rd,p,p+vec3f(0.53,1.91,0.15));
        let opacity=smoothstep(0.0,0.164,age);
        if(impact<=0.0 && s.x<size*2.7) {
            let radial=length((p-o)-rd*dot(rd,p-o));
            if(radial<1.26*size) {
                let ice=hail(o-p,rd,k*6.53+age*5.63,size);
                if(ice.w<end) {
                    col=mix(col,ice.xyz,opacity);
                    end=ice.w;
                }
            }
            if(s.y<end+size*1.6) {
                let trace=s.x/size;
                let halo=exp(-1.23*trace*trace);
                let jet=exp(-6.51*trace*trace);
                let falloff=(1.0-s.z)*(1.0-s.z);
                spray+=vec3f(0.093,0.446,0.885)*opacity*falloff*(0.312*halo+0.516*jet);
            }
        }
        if (impact>0.0) {
            let q=carpet-base.xz;
            let r=length(q);
            let wave=(1.87+seed)*sqrt(impact)*0.58;
            let split=pow(abs(cos(5.0*atan2(q.x,q.y+1e-7)+1.16*noise2(q*5.0))),14.0);
            let wavefront=exp(-26.0*abs(r-wave));
            let scatter=exp(-r*r*1.7)*(split+0.4)+wavefront+0.58*exp(-10.0*r*r);
            if(end>80.0 || abs((o+end*rd).y)<0.018) {
                col+=vec3f(0.328,0.678,1.0)*(1.0-impact)*scatter;
            }
            for(var j=0;j<9;j++) {
                let a=f32(j)*2.39996+k;
                let launch=vec3f(cos(a),0,sin(a));
                let altitude=3.8*impact*(1.0-impact)*(0.34+0.41*cos(11.31*a)+seed);
                let x=base+launch*wave+vec3f(0,altitude+0.097,0);
                let m=stroke(o,rd,x,x+launch*0.123+vec3f(0,0.27*(1.0-2.0*impact),0));
                if(m.y<end && m.x<0.25 && altitude>=0.0) {
                    spray+=vec3f(0.715,0.869,1.0)*exp(-m.x*m.x*749.0)*(1.0-impact)*1.71;
                }
            }
        }
    }
    // Wind shears the flakes into short parallel streaks around the heavier stones.
    for(var j=0;j<126;j++) {
        let k=f32(j);
        let u=fract(0.618034*k+time*(0.73+0.84*hash21(vec2f(3,k))));
        let w=vec3f(2.33,7.41,0.68);
        let p=vec3f(-1.2+6.1*(hash21(vec2f(k,45))-0.5),0,5.31*(hash21(vec2f(16,k))-0.5))+w*(1.0-u);
        let m=fxTrail(o,rd,p,p+w*(0.018+0.071*hash21(vec2f(k,81))));
        if(m.x<0.16 && m.z<end) {
            spray+=vec3f(0.33,0.66,1.0)*sin(u*3.14159)*fxGlow(m.x,0.013)*(1.0-m.y)*0.72;
        }
    }
    return col+spray;
}
