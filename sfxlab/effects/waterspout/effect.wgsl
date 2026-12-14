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

// Curved axis and flared waterline, in decimetres.
fn water_axis(y: f32,t: f32) -> vec2f {
    return vec2f(0.653*sin(0.966*y-1.12*t),0.477*cos(0.803*y-0.93*t));
}
fn width_at(h: f32) -> f32 {
    return 0.29 + 0.81*h + 1.66*h*h*h*h + 0.547*exp(-16.4*h);
}
fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let t=time;
    let o=10.0*ro+vec3f(0,0.61,0);
    var col=studio(rd);
    let sea=vec3f(0.023,0.249,0.62);
    let surf=vec3f(0.02,0.738,0.892);
    let foam=vec3f(0.571,0.924,1.0);
    var floor_hit=100.0;
    if(rd.y < -0.001) {
        floor_hit=-o.y/rd.y;
        let p=(o+floor_hit*rd).xz-water_axis(0.0,t);
        let grain=fbm(p*4.2+vec2f(0.0,t));
        let r=length(p)+0.204*grain;
        let ripple=pow(clamp(0.5+0.5*cos(12.5*r-7.6*t),0.0,1.0),9.0);
        let ring=exp(-0.32*r*r)*(0.31+grain+0.87*ripple);
        col+=mix(sea,surf,grain)*ring;
        col+=foam*(smoothstep(0.57,0.83,grain)+0.42*ripple)*exp(-0.23*r*r);
    }
    let box=boxRange(o,rd,vec3f(-3.92,0,-3.99),vec3f(3.92,7.26,3.99));
    if(box.x>=box.y) {return col;}
    var mist=vec3f(0.0);
    var visibility=1.0;
    var depth=100.0;
    let count=min(208.0,ceil((box.y-box.x)/0.034));
    let ds=(box.y-box.x)/count;
    for(var i=0;i<i32(count);i++) {
        let jitter=fract(sin(dot(rd.xy,vec2f(581.07,122.28)))*121.70);
        let s=box.x+(f32(i)+0.17+0.66*jitter)*ds;
        let p=o+s*rd;
        let u=p.xz-water_axis(p.y,t);
        let r=length(u);
        let h=p.y/6.35;
        let radius=width_at(min(h,1.028));
        if(r>radius+0.583 || r<radius-0.69) {continue;}
        let angle=atan2(u.y,u.x+1e-8);
        let spin=angle-2.18*p.y+t*3.84;
        let coord=vec3f(2.66*cos(spin),1.47*p.y-2.11*t,2.66*sin(spin));
        let breakup=0.58*fbm3(coord+0.21*p)+0.42*fbm3(p*2.57+vec3f(0.0,-2.12*t,0.0));
        let wave=0.11*sin(3.0*spin)+0.036*sin(7.0*spin + t);
        let surface=radius+wave+0.279*(breakup-0.5);
        let diff=r-surface;
        let fillet=exp(-24.0*abs(diff-0.206-0.084*sin(4.0*spin)));
        let band=0.5 + 0.5*cos(5.0*spin-1.67*breakup);
        let air=smoothstep(0.23,0.9,breakup+0.38*band);
        let shell=1.0-smoothstep(0.018,0.194,abs(diff));
        let crest=1.0-smoothstep(0.888,1.035,h-0.042*sin(2.0*angle+t)-0.139*(breakup-0.5));
        let water=(shell*(0.57+0.43*air)+0.86*fillet*air)*crest;
        if(water<0.007) {continue;}
        let normal=normalize(vec3f(u.x/max(r,0.01),0.18+wave*3.1-0.47*h*h,u.y/max(r,0.01)));
        let facing=abs(dot(normal,rd));
        let edge=pow(max(0.0,1.0-facing),2.41);
        let shine=pow(max(0.0,dot(reflect(rd,normal),normalize(vec3f(-0.74,0.62,0.5)))),20.0);
        let bubble=noise3(coord*3.32+vec3f(0.8*sin(spin),0.1,0.2));
        let white=smoothstep(0.772,1.094,breakup+0.156*band+0.28*h*h+0.22*bubble);
        var tint=mix(sea*vec3f(0.79,0.69,0.91),surf,clamp(0.86*band+0.19*air,0.0,1.0));
        tint*=0.63+0.54*breakup;
        tint+=foam*(shine+edge*0.44+0.81*white+0.40*fillet);
        let alpha=1.0-exp(-water*ds*4.08);
        mist+=visibility*tint*alpha;
        visibility*=1.0-alpha;
        if(visibility<0.63 && depth>90.0) {depth=s;}
        if(visibility<0.005) {break;}
    }
    col=col*visibility+mist;
    // Flecks leave the rim along a tangent and fall under gravity.
    for(var i=0;i<72;i++) {
        let k=f32(i);
        let u=fract(t*(0.75+0.49*hash21(vec2f(k,0.92)))+k*0.618);
        let angle=2.39996*k-3.84*t-1.11*u;
        let h=5.66+0.45*cos(8.1*k)+3.66*u-3.94*u*u;
        let r=1.95+1.68*u;
        let v=vec2f(cos(angle),sin(angle));
        let x=water_axis(h,t)+v*r;
        let p=vec3f(x.x,h,x.y);
        let tangent=vec3f(-v.y,0.43-u,v.x)*(0.031+0.108*hash21(vec2f(k,2.5)));
        let spray=stroke(o,rd,p,p+tangent);
        if (spray.x<0.146 && spray.y<depth) {
            let tap=exp(-spray.x*spray.x*1943.0)+0.19*exp(-spray.x*spray.x*238.0);
            col+=foam*tap*sin(3.14159*u)*(1.07-0.41*spray.z);
        }
    }
    return col;
}
