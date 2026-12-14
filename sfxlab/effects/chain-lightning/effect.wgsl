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

fn node(i: i32, t: f32) -> vec3f {
    let anchors = array<vec3f,4>(
        vec3f(-3.31,1.14,-0.99),vec3f(-1.41,4.53,0.37),
        vec3f(1.05,2.24,0.93),vec3f(2.83,5.64,-1.37));
    let k=f32(i);
    return anchors[i]+vec3f(0.13*sin(t+k),0.19*cos(t*1.9+2.9*k),0.34*sin(t*1.3+k));
}

// A travelling impulse launches each filament; several slow ridges
// displace the path while the small offshoots refresh more rapidly.
fn arc(a: vec3f, b: vec3f, s: f32, t: f32, seed: f32) -> vec3f {
    let x = s*3.0+seed;
    let q = vec3f(x,t*3.6,seed);
    let bend = vec3f(noise3(q+4.2),noise3(q.zxy+1.5),noise3(q.yzx-0.6)) - 0.5;
    let fork = vec3f(noise3(3.7*q),noise3(q.zxy*4.1-1.8),noise3(q*4.5+2.1))-0.5;
    let fuzz = vec3f(noise3(q*8.3),noise3(q.zxy*6.4+2.4),noise3(q*7.4-1.7))-0.5;
    return mix(a,b,s) + (1.02*bend+0.59*fork+0.24*fuzz)*sin(3.14159*s);
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let o=10.0*ro;
    var col=studio(rd);
    let t=time;
    var limit=100.0;
    let pulse=fract(t*0.466);
    let idle=vec3f(0.17,0.258,1.0);
    let shock=vec3f(0.185,0.734,1.0);
    for (var i=0;i<4;i++) {
        let k=f32(i);
        let c=node(i,t);
        let m=mote(o,rd,c);
        let charge=exp(-54.0*pow(abs(pulse-(k+0.26)/3.8),2.0));
        let tint=mix(idle,shock,charge);
        let r=0.284+0.128*charge;
        if(m.x<r*r && m.y<limit) {
            limit=m.y-sqrt(r*r-m.x);
            let n=(o+rd*limit-c)/r;
            let sky=reflect(rd,n);
            let bands=fbm3(n*2.4+vec3f(0.31*t,-1.24*t,-0.46*t));
            let flash=exp(-39.0*abs(bands-0.527));
            let edge=pow(clamp(1.0+dot(rd,n),0.0,1.0),1.7);
            let shine=pow(max(0.0,dot(sky,normalize(vec3f(-1.0,1.0,0.6)))),16.0);
            col=vec3f(0.042,0.019,0.16)+tint*(0.42*bands+1.7*flash+1.1*edge+charge*0.39);
            col += vec3f(0.63,0.93,1.0)*(shine+0.69*edge);
        }
        let ray=o+rd*m.y-c;
        let outer=abs(length(ray)-r*1.29);
        let rings=exp(-89.0*outer)*0.66;
        col+=tint*((0.33+0.36*charge)*exp(-m.x*2.12)+rings);
        if (m.x<2.5) {
            let dy=dot(ray,normalize(cross(rd,vec3f(1,0.14,0.1))));
            col+=tint*charge*1.4*exp(-42.0*abs(dy)-m.x*2.74);
            for(var j=0; j<12; j++) {
                let f=f32(j)+k*16.0;
                let fly=fract(1.6*time+f*0.618);
                let aim=normalize(vec3f(sin(2.37*f),cos(5.97*f+0.7),sin(7.9*f)));
                let point=stroke(o,rd,c+aim*(r+fly),c+aim*(r+fly*1.16));
                if(point.y < limit) {
                    col += vec3f(0.48,0.77,1.0)*(0.77+charge)*sin(fly*3.14159)*exp(-point.x*47.0);
                }
            }
        }
    }
    for (var i=0; i<3; i++) {
        let a=node(i,t);
        let b=node(i+1,t);
        let k=f32(i);
        let bounds=boxRange(o,rd,min(a,b)-2.31,max(a,b)+2.31);
        if (bounds.x>min(limit,bounds.y)) { continue; }
        if (stroke(o,rd,a,b).x>2.38) { continue; }
        let seed=13.37*k+0.219;
        let charge=exp(-32.0*pow(abs(pulse-(k+0.76)/3.8),2.0));
        let tint=mix(idle,shock,0.27+0.73*charge);
        var last=a;
        var nearest=4.0;
        var branch=vec3f(0.0);
        for (var j=1; j<=28; j++) {
            let s=f32(j)/28.0;
            let p=arc(a,b,s,t,seed);
            let dist=stroke(o,rd,last,p);
            if (dist.y<limit) {
                nearest=min(nearest,dist.x);
            }
            if ((j%7)==4) {
                let g=seed+f32(j);
                let vec=normalize(vec3f(sin(g*4.8),cos(g*0.5+5.2),sin(g*1.88)));
                let tip=p+vec*(0.68+1.01*noise3(vec3f(g,5.8*t,g*2.3)));
                var q=p;
                var intensity=0.0;
                for (var r=1;r<=7;r++) {
                    let u=f32(r)/7.0;
                    let x=mix(p,tip,u)+vec3f(cos(u*43.0+g),sin(g+u*17.6),cos(g+u*28.0))*0.108*sin(3.14*u);
                    let st=stroke(o,rd,q,x);
                    if (st.y<limit) {
                        intensity=max(intensity,(1.04-u*0.8)*(exp(-st.x*56.0)+0.18*exp(-st.x*12.0)));
                    }
                    q=x;
                }
                branch += intensity*vec3f(0.73,0.43,1.72);
            }
            last=p;
        }
        let bright=0.829+0.28*sin(19.0*t+k*2.1)+0.49*charge;
        let core=exp(-nearest*nearest/(0.00052+charge*0.00051));
        let glow=exp(-nearest*8.2)+0.18*exp(-nearest*2.72);
        col += bright*(branch+glow*tint+vec3f(1.37,1.53,1.84)*core);
    }
    return col;
}
