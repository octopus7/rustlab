// Look through an oblique aperture into a sky with its own parallax.
// The sky is sampled in the outgoing direction, never in screen space.
fn constellations(direction:vec3f,time:f32)->vec3f{
    let q=direction.xy/max(0.34,abs(direction.z));
    let seed=vec3f(q*3.74+vec2f(3.8,9.2),time*0.069);
    let cloud=fbm3(seed);
    let ink=fbm3(seed*1.81+vec3f(cloud*2.5));
    let stream=abs(q.y+0.82*q.x+0.06+0.25*(ink-0.5));
    let veil=exp(-10.0*stream);
    let night=mix(vec3f(0.027,0.013,0.08),vec3f(0.11,0.023,0.23),cloud);
    var col=night+vec3f(0.24,0.19,0.58)*ink*ink+vec3f(0.16,0.48,0.81)*veil*ink;
    for(var layer=0;layer<3;layer++){
        let size=13.0+11.0*f32(layer);
        let v=q*size+vec2f(0.042*time,5.48*f32(layer));
        let cell=floor(v);
        let f=fract(v)-vec2f(0.2)-0.6*vec2f(hash21(cell),hash21(cell+vec2f(26.2,0)));
        let light=hash21(cell+vec2f(6.3,4.1));
        let twinkle=0.72+0.32*cos(11.7*light+2.9*time);
        let pin=exp(-dot(f,f)*237.0)+0.19*exp(-dot(f,f)*40.0);
        col+=vec3f(0.94,1.12,1.33)*pin*twinkle*smoothstep(0.45,0.96,light);
    }
    // A few hot guide stars give the eye a route through the portal.
    for(var k=0;k<6;k++){
        let s=f32(k);
        let a=(s-2.5)*0.172+0.018*sin(time+s*3.8);
        let star=abs(q-vec2f(a,-a*0.79+0.076*cos(s*2.4)));
        let pin=length(star);
        let beams=exp(-min(star.x,star.y)*407.0-max(star.x,star.y)*26.0);
        col+=mix(vec3f(0.3,0.9,1.5),vec3f(1.6,0.68,1.0),0.5+0.5*sin(s))
            *(0.39+0.54*pow(0.5+0.5*cos(time*2.0+s*7.2),2.0))*(beams+fxGlow(pin,0.009));
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let yaw=0.266+0.165*sin(0.92*time);
    let axis=vec3f(sin(yaw),0,cos(yaw));
    let basis=mat3x3f(vec3f(axis.z,0,-axis.x),vec3f(0,1,0),axis);
    let origin=vec3f(0,0.325+0.008*cos(time*1.86),0);
    let a=(ro-origin)*basis;
    let d=rd*basis;
    let purple=vec3f(0.61,0.124,1.31);
    let ice=vec3f(0.26,0.72,1.31);
    let floorT=select(12.0,-ro.y/min(-0.00001,rd.y),rd.y<0.0);
    let g=a+floorT*d;
    let floorDist=length(g.xz*vec2f(1,2.4));
    let reflection=exp(-12.0*floorDist*floorDist)*fbm3(g*vec3f(31,7,170));
    var col=studio(rd)+purple*reflection*0.38;
    var depth=floorT;
    // From a steep angle the gateway becomes a sliver between the swirls.
    let t= -a.z/select(d.z,0.00001,abs(d.z)<0.00001);
    if(t>0.0&&t<depth){
        let p=a+t*d;
        let q=p.xy/vec2f(0.237,0.301);
        let angle=atan2(q.y,q.x);
        let radius=length(q)+0.017*sin(angle*7.0-3.6*time);
        if(radius<1.0){
            let distort=q*(0.45+0.42*radius*radius)+0.20*d.xy;
            let stars=constellations(normalize(vec3f(distort,-1)),time);
            col=stars*(1.0-0.55*radius*radius)+purple*pow(max(0.0,radius),7.0)*0.47;
            depth=t;
        }
    }
    let span=boxRange(a,d,vec3f(-0.39,-0.41,-0.16),vec3f(0.39,0.44,0.16));
    let extent=min(depth,span.y)-span.x;
    if(extent>0.0){
        let steps=min(106.0,ceil(extent*207.0));
        let ds=extent/steps;
        for(var i=0;i<i32(steps);i++){
            let p=a+(span.x+(f32(i)+0.5)*ds)*d;
            let q=p.xy*vec2f(1.0,0.787);
            let radius=length(q);
            let base=length(vec2f(radius-0.237,p.z));
            if(base>0.157){continue;}
            let angle=atan2(q.y,q.x);
            let phase=angle*5.0-time*3.78;
            let wind=vec3f(radius*19.0-time*0.4,7.3*sin(angle-time),7.3*cos(angle-time)+p.z*12.0);
            let noise=fbm3(wind)+0.21*(noise3(p*vec3f(91,84,73)-vec3f(time*3.5))-0.5);
            let edge=abs(radius-0.237+0.004*sin(angle*7.0-time*3.6));
            let center=exp(-23800.0*(edge*edge+p.z*p.z));
            let flow=length(vec2f(radius-0.246-0.027*sin(phase),p.z-0.038*cos(phase)));
            let wire=flow+0.027*(noise-0.5);
            let flame=exp(-98.0*abs(base+0.115*(noise-0.54)));
            let wisp=exp(-3580.0*wire*wire);
            col+=ds*(vec3f(0.91,0.68,1.32)*center*118.0+ice*wisp*14.0
                +purple*(flame*21.0+exp(-28.0*base)*4.4));
        }
    }
    // Braids roll past the aperture at different depths and break into stars.
    for(var k=0;k<3;k++){
        var prev=vec3f(0);
        for(var m=0;m<=22;m++){
            let u=f32(m)/22.0;
            let b=f32(k)*fxTau/3.0+1.27*time+u*1.91;
            let radius=0.28+0.029*sin(b*3.0-time*2.7);
            let point=vec3f(fxPolar(b)*vec2f(radius,radius*1.19),0.096*cos(3.0*b-time*2.7));
            if m>0 {
                let arc=fxTrail(a,d,prev,point);
                if arc.z<depth && arc.x<0.034 {
                    col+=mix(purple,ice,u)*u*u*0.43*fxGlow(arc.x,0.0014);
                }
            }
            if m==22 && dot(point-a,d)<depth {
                col+=ice*fxStar(point-a,d,0.0042);
            }
            prev=point;
        }
    }
    // Pebbles of obsidian orbit in front of, or behind, the gateway.
    for(var j=0;j<39;j++){
        let seed=f32(j);
        let b=hash21(vec2f(5.71,seed));
        let phase=seed*2.39996+time*(0.5+0.63*b);
        let perp=vec2f(cos(phase),sin(phase));
        let dist=0.262+0.082*b;
        let piece=vec3f(perp*vec2f(dist,dist*1.16),0.108*sin(2.9*seed+time*2.3));
        let offset=piece-a;
        let z=dot(offset,d);
        let delta=offset-d*z;
        if(z>depth||dot(delta,delta)>0.002){continue;}
        let u=dot(delta.xy,perp);
        let v=dot(delta.xy,vec2f(-perp.y,perp.x));
        let side=abs(u)+0.39*abs(v)+abs(delta.z)*0.59;
        let scale=0.003+0.008*b;
        let mask=smoothstep(0.29,0.87,0.5+0.5*sin(phase*4.0+seed));
        let solid=mix(vec3f(0.05,0.019,0.114),ice*(0.3+0.64*mask),smoothstep(-0.002,0.002,u));
        col=mix(col,solid,1.0-smoothstep(scale*0.81,scale,side));
        col+=purple*(0.28+0.42*mask)*exp(-210.0*abs(side-scale));
    }
    return col;
}
